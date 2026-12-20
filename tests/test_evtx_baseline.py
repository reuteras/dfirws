"""Regression coverage for EVTX baseline caching, differences and promotion."""

import contextlib
import csv
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).resolve().parents[1] / "setup/utils/evtx-baseline.py"
SPEC = importlib.util.spec_from_file_location("evtx_baseline", SCRIPT)
assert SPEC is not None and SPEC.loader is not None
baseline = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(baseline)


class BaselineTest(unittest.TestCase):
    def test_compare_reimport_and_promote(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            first, second = root / "first", root / "second"
            first.mkdir()
            second.mkdir()
            (first / "system.evtx").write_bytes(b"old")
            (second / "system.evtx").write_bytes(b"old")
            (second / "application.evtx").write_bytes(b"new")
            for name in ("config", "rules/config"):
                (root / name).mkdir(parents=True)
            parser, scanner = root / "evtx_dump", root / "hayabusa"
            parser.write_bytes(b"parser")
            scanner.write_bytes(b"scanner")

            def command(*args):
                output = io.StringIO()
                argv = [str(SCRIPT), "--db", str(root / "test.sqlite3"), *map(str, args)]
                with patch("sys.argv", argv), contextlib.redirect_stdout(output):
                    baseline.main()
                return dict(line.split(": ", 1) for line in output.getvalue().splitlines() if ": " in line)

            def events(_parser, source, _work):
                is_new = source.read_bytes() == b"new"
                when = "2026-01-02T03:04:05+00:00"
                return [["Application" if is_new else "System", "Fixture", "7", 1, when, when]]

            def findings(_scanner, _rules, sources, _work):
                rows = []
                for digest, path in sources.items():
                    row = dict.fromkeys(baseline.FINDING_FIELDS, "")
                    row.update(RuleID="rule-a", Channel="System", EventID="7", SourceSHA256=digest)
                    if path.read_bytes() == b"new":
                        row.update(RuleID="rule-b", Channel="Application")
                    rows.append(row)
                return rows

            options = ["--evtx-dump", parser, "--hayabusa", scanner]
            with (
                patch.object(baseline, "event_summary", side_effect=events) as parser_mock,
                patch.object(baseline, "scan_findings", side_effect=findings) as scanner_mock,
            ):
                old = command("create", first, *options)["Baseline"]
                comparison = command("compare", second, *options, "--output-root", root)
                repeated = command("compare", second, *options, "--output-root", root)
                self.assertEqual(comparison["Candidate"], repeated["Candidate"])
                self.assertEqual(parser_mock.call_count, 2)
                self.assertEqual(scanner_mock.call_count, 2)
                report = Path(comparison["Comparison"])
                with (report / "event-diff.csv").open(encoding="utf-8-sig") as stream:
                    rows = {row["Channel"]: row for row in csv.DictReader(stream)}
                self.assertEqual(rows["Application"]["Change"], "New")
                with (report / "findings.csv").open(encoding="utf-8-sig") as stream:
                    matches = {row["RuleID"]: row["BaselineCount"] for row in csv.DictReader(stream)}
                self.assertEqual(matches, {"rule-a": "1", "rule-b": "0"})
                promoted = command("promote", comparison["Candidate"], "--against", old)
                self.assertEqual(promoted["Baseline"], comparison["Candidate"])
                with self.assertRaisesRegex(ValueError, "active baseline changed"):
                    command("promote", comparison["Candidate"], "--against", old)
                with baseline.sqlite3.connect(root / "test.sqlite3") as database:
                    history = database.execute("SELECT capture FROM promotions ORDER BY sequence").fetchall()
                self.assertEqual(history, [(old,), (comparison["Candidate"],)])

                (root / "rules" / "updated.yml").write_text("new settings", encoding="utf-8")
                changed = command("compare", second, *options, "--output-root", root)
                self.assertEqual(parser_mock.call_count, 2)
                self.assertEqual(scanner_mock.call_count, 3)
                with (Path(changed["Comparison"]) / "run.json").open(encoding="utf-8") as stream:
                    self.assertFalse(json.load(stream)["SameHayabusaConfiguration"])
                published = root / "published.sqlite3"
                command("publish", published)
                with baseline.sqlite3.connect(published) as database:
                    captures = database.execute("SELECT id, metadata FROM captures").fetchall()
                self.assertEqual(len(captures), 1)
                self.assertEqual(captures[0][0], comparison["Candidate"])
                self.assertEqual(set(json.loads(captures[0][1])["Sources"].values()),
                                 {"system.evtx", "application.evtx"})


if __name__ == "__main__":
    unittest.main()
