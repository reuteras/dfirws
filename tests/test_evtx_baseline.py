"""Regression coverage for EVTX baseline caching, differences and promotion."""

import contextlib
import csv
import importlib.util
import io
import json
import tempfile
import unittest
from pathlib import Path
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
                entry = {"Count": 1, "First": when, "Last": when, "RecordID": 1, "Computer": "host01"}
                return {"Events": [["Application" if is_new else "System", "Fixture", "7", entry]], "Values": []}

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
                with contextlib.closing(baseline.sqlite3.connect(root / "test.sqlite3")) as database:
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
                with contextlib.closing(baseline.sqlite3.connect(published)) as database:
                    captures = database.execute("SELECT id, metadata FROM captures").fetchall()
                self.assertEqual(len(captures), 1)
                self.assertEqual(json.loads(captures[0][1])["PublishedFrom"], comparison["Candidate"])
                self.assertEqual(set(json.loads(captures[0][1])["Sources"].values()), {""})


WHEN = "2026-01-02T03:04:05.1234567Z"
SECURITY = ("Security", "Microsoft-Windows-Security-Auditing")
SYSMON = ("Microsoft-Windows-Sysmon/Operational", "Microsoft-Windows-Sysmon")


def event(log, identifier, data, record=1, computer="host01.example.test"):
    return {"Event": {"System": {
        "Provider": {"#attributes": {"Name": log[1]}}, "EventID": identifier, "Channel": log[0],
        "TimeCreated": {"#attributes": {"SystemTime": WHEN}}, "EventRecordID": record, "Computer": computer,
    }, "EventData": data}}


def program(path, record=1):
    return event(SYSMON, 1, {"Image": path, "User": "user", "CommandLine": f"{path} -x"}, record)


def logon(name, domain="EXAMPLE", computer="host01.example.test"):
    return event(SECURITY, 4624, {"TargetUserName": name, "TargetDomainName": domain, "LogonType": 3}, 1, computer)


def finding(title, level="high", details="", timestamp="2026-01-02 03:04:05"):
    row = dict.fromkeys(baseline.FINDING_FIELDS, "")
    row.update(RuleID=title, RuleTitle=title, Level=level, Channel="Sysmon", EventID="1", Computer="host01",
               RecordID="1", Details=details, Timestamp=timestamp)
    return row


class SummaryTest(unittest.TestCase):
    """Each capture file has JSON lines: events for the parser and findings for the scanner."""

    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        for name in ("config", "rules/config"):
            (self.root / name).mkdir(parents=True)
        (self.root / "rules/config/channel_eid_info.txt").write_text(
            "Channel,EventID,EventTitle\nSystem,7045,New service\nSecurity,4720,User account created\n",
            encoding="utf-8")
        for name in ("evtx_dump", "hayabusa"):
            (self.root / name).write_bytes(name.encode())

        def run_tool(command, _directory, stdout=None):
            lines = Path(command[-1]).read_text(encoding="utf-8").splitlines()
            stdout.write("\n".join(line for line in lines if '"Event"' in line).encode())

        def scan(_scanner, _rules, sources, _work):
            return [
                {**json.loads(line), "SourceSHA256": digest} for digest, path in sources.items()
                for line in path.read_text(encoding="utf-8").splitlines() if '"RuleID"' in line
            ]

        for name, replacement in (("run_tool", run_tool), ("scan_findings", scan)):
            patcher = patch.object(baseline, name, side_effect=replacement)
            patcher.start()
            self.addCleanup(patcher.stop)

    def capture(self, name, *rows):
        (self.root / name).mkdir()
        (self.root / name / "log.evtx").write_text("\n".join(map(json.dumps, rows)), encoding="utf-8")
        return self.root / name

    def command(self, action, *args, database="test.sqlite3"):
        options = {
            "create": ["--evtx-dump", self.root / "evtx_dump", "--hayabusa", self.root / "hayabusa"],
        }
        options["compare"] = [*options["create"], "--output-root", self.root]
        argv = ["x", "--db", self.root / database, action, *args, *options.get(action, [])]
        output = io.StringIO()
        with patch("sys.argv", list(map(str, argv))), contextlib.redirect_stdout(output):
            baseline.main()
        return dict(line.split(": ", 1) for line in output.getvalue().splitlines() if ": " in line)

    def compare(self, candidate, **options):
        result = self.command("compare", candidate, **options)
        report = Path(result["Comparison"])
        with (report / "new-values.csv").open(encoding="utf-8-sig", newline="") as stream:
            result["Values"] = [(row["Type"], row["Value"]) for row in csv.DictReader(stream)]
        result["Summary"] = (report / "summary.html").read_text(encoding="utf-8")
        return result

    def test_summary_shows_only_what_is_new(self):
        first = self.capture("a", program("C:\\old.exe"), finding("Known rule"))
        second = self.capture(
            "b", program("C:\\old.exe"), finding("Known rule"), finding("Low rule", "low"),
            finding("Medium rule", "med"), finding("Critical rule", "crit", "<script>alert(1)</script>"),
            finding("Critical rule", "crit", "later", "2026-01-02 04:00:00"))
        self.command("create", first)
        result = self.compare(second)
        self.assertEqual(result["New findings, medium or higher"], "2 rules")
        page = result["Summary"]
        self.assertLess(page.index("Critical rule"), page.index("Medium rule"))
        self.assertIn("&lt;script&gt;alert(1)&lt;/script&gt;", page)
        for text in ("<script", "Known rule", "Low rule", "later"):
            self.assertNotIn(text, page)
        self.assertIn("1 findings of level medium or higher are not shown", page)
        self.assertIn("1 new findings of level low", page)
        with (Path(result["Comparison"]) / "run.json").open(encoding="utf-8") as stream:
            self.assertEqual(json.load(stream)["Outputs"][0], "summary.html")

    def test_summary_describes_event_types_and_gaps(self):
        system, application = ("System", "Service Control Manager"), ("Application", "App")
        first = self.capture("a", event(system, 1, {}), event(application, 1, {}))
        second = self.capture("b", event(system, 1, {}), event(system, 7045, {"ServiceName": "svc"}, 42), logon("bob"))
        self.command("create", first)
        result = self.compare(second)
        self.assertEqual(result["New event types"], "1")
        self.assertIn("<td>7045</td><td>Possibly: New service</td>", result["Summary"])
        self.assertIn("<td>42</td>", result["Summary"])
        self.assertIn("Application: in the baseline, but no events", result["Summary"])
        self.assertIn("Security: not in the baseline. Its 1 event types", result["Summary"])

    def test_new_program_with_known_event_id(self):
        first = self.capture("a", program(r"C:\Users\anna\App\1.2.3.4\app.exe"))
        second = self.capture(
            "b", program(r"C:\Users\bob\App\1.2.4.0\app.exe"), program(r"C:\Users\Public\app.exe", 9))
        self.command("create", first)
        result = self.compare(second)
        self.assertEqual(result["New event types"], "0")
        self.assertEqual(result["Values"], [("Program", r"C:\Users\Public\app.exe")])

    def test_accounts_ignore_the_name_of_the_computer(self):
        first = self.capture("a", logon("HOST01$"), logon("admin", "HOST01"), logon("DWM-1", "Window Manager"))
        second = self.capture(
            "b", *(logon(*names, "host02.example.test") for names in (
                ("HOST02$", "EXAMPLE"), ("admin", "HOST02"), ("DWM-3", "Window Manager"), ("admin", "EXAMPLE"))))
        self.command("create", first)
        self.assertEqual(self.compare(second)["Values"], [("Account", "EXAMPLE\\admin")])

    def test_task_with_known_name_and_new_command(self):
        def task(command):
            content = f"<Task><Exec><Command>{command}</Command><Arguments>a &amp; b</Arguments></Exec></Task>"
            return event(SECURITY, 4698, {"TaskName": "\\Update", "TaskContent": content})

        self.command("create", self.capture("a", logon("bob"), task("good.exe")))
        result = self.compare(self.capture("b", logon("bob"), task("good.exe"), task("bad.exe")))
        self.assertEqual(result["Values"], [("Scheduled task", "\\Update | bad.exe | a & b")])

    def test_task_with_another_class_id(self):
        def task(number):
            content = f"<Task><ClassId>{{{number * 8}-1111-2222-3333-444455556666}}</ClassId></Task>"
            return event(SECURITY, 4698, {"TaskName": "\\Update", "TaskContent": content})

        self.command("create", self.capture("a", task("1")))
        self.assertEqual(len(self.compare(self.capture("b", task("1"), task("2")))["Values"]), 1)

    def test_programs_are_not_compared_without_a_source(self):
        first = self.capture("a", logon("bob"))
        second = self.capture("b", logon("bob"), event(SECURITY, 4688, {"NewProcessName": "x.exe"}))
        self.command("create", first)
        result = self.compare(second)
        self.assertEqual(result["Values"], [])
        self.assertIn("Programs were not compared: no Sysmon 1 or Security 4688 events in the baseline",
                      result["Summary"])

    def test_baseline_from_several_captures(self):
        captures = [self.capture(name, program(f"C:\\{name}.exe"), finding(name)) for name in "abc"]
        last = self.capture("d", *(program(f"C:\\{name}.exe") for name in "abcd"), *map(finding, "abcd"))
        both = self.command("create", *captures[:2])["Baseline"]
        self.assertEqual([value for _, value in self.compare(last)["Values"]], ["C:\\c.exe", "C:\\d.exe"])
        candidate = self.compare(captures[2])["Candidate"]
        added = self.command("add", candidate, "--against", both)["Baseline"]
        self.assertNotEqual(added, both)
        result = self.compare(last)
        self.assertEqual(result["Values"], [("Program", "C:\\d.exe")])
        self.assertEqual(result["New findings, medium or higher"], "1 rules")
        with (Path(result["Comparison"]) / "event-diff.csv").open(encoding="utf-8-sig") as stream:
            self.assertEqual(next(csv.DictReader(stream))["BaselineCount"], "1")
        self.command("publish", self.root / "published.sqlite3")
        shared = self.compare(last, database="published.sqlite3")
        self.assertEqual(shared["Values"], result["Values"])
        self.assertEqual(shared["New findings, medium or higher"], "1 rules")
        with self.assertRaisesRegex(ValueError, "active baseline changed"):
            self.command("add", candidate, "--against", both)

    def test_new_analysis_replaces_the_earlier_one(self):
        captures = [self.capture(name, program(f"C:\\{name}.exe")) for name in "ab"]
        active = self.command("create", *captures)["Baseline"]
        (self.root / "rules" / "updated.yml").write_text("new", encoding="utf-8")
        result = self.compare(captures[0])
        self.assertIn("Hayabusa or its rules are not the same", result["Summary"])
        for capture in captures:
            active = self.command("add", self.compare(capture)["Candidate"], "--against", active)["Baseline"]
        self.assertNotIn("Hayabusa or its rules are not the same", self.compare(captures[0])["Summary"])
        with contextlib.closing(baseline.sqlite3.connect(self.root / "test.sqlite3")) as database, database:
            self.assertEqual(len(baseline.load_members(database, active)), 2)

    def test_baseline_from_an_earlier_version(self):
        first = self.capture("a", program("C:\\old.exe"))
        self.command("create", first)
        with contextlib.closing(baseline.sqlite3.connect(self.root / "test.sqlite3")) as database, database:
            old = [[*SYSMON, "1", 1, WHEN, WHEN]]
            database.execute("UPDATE event_cache SET summary = ?", (json.dumps(old),))
        result = self.compare(self.capture("b", program("C:\\new.exe")))
        self.assertEqual(result["Values"], [])
        self.assertIn("baseline is from an earlier version", result["Summary"])

    def add_system(self, capture, windows, model):
        (capture / "collection.json").write_text(
            json.dumps({"Host": capture.name, "System": {"Windows": windows, "Build": "1.2", "Model": model}}),
            encoding="utf-8-sig")

    def test_other_windows_and_hardware_are_noted(self):
        first, second = (self.capture(name, program(f"C:\\{name}.exe")) for name in "ab")
        self.add_system(first, "Windows 11 24H2", "Maker A")
        self.add_system(second, "Windows 11 24H2", "Maker B")
        self.command("create", first)
        page = self.compare(second)["Summary"]
        self.assertIn("b: the hardware model Maker B is not in the baseline", page)
        self.assertNotIn("Windows version", page)
        # The files are the same, so this must also be noticed in a stored capture.
        self.add_system(second, "Windows 11 25H2", "Maker A")
        page = self.compare(second)["Summary"]
        self.assertIn("b: the Windows version Windows 11 25H2 is not in the baseline", page)
        self.assertNotIn("hardware model", page)

    def test_missing_system_information_is_noted(self):
        first, second = (self.capture(name, program(f"C:\\{name}.exe")) for name in "ab")
        (first / "collection.json").write_text("not json", encoding="utf-8")
        self.add_system(second, "Windows 11 24H2", "Maker A")
        self.command("create", first)
        self.assertIn("The hardware model was not compared, because the baseline does not have it.",
                      self.compare(second)["Summary"])

    def test_list_published_baselines(self):
        captures = [self.capture(name, program(f"C:\\{name}.exe")) for name in "ab"]
        self.add_system(captures[0], "Windows 11 24H2", "Maker A")
        self.add_system(captures[1], "Windows 11 24H2", "Maker B")
        self.command("create", *captures)
        golden = self.root / "golden images"
        for name in ("office", "broken"):
            (golden / name).mkdir(parents=True)
        self.command("publish", golden / "office/evtx-baseline.sqlite3", "--description=Office computers")
        (golden / "broken/evtx-baseline.sqlite3").write_text("not a database", encoding="utf-8")
        before = (golden / "office/evtx-baseline.sqlite3").read_bytes()
        output = io.StringIO()
        with patch("sys.argv", ["x", "list", str(golden)]), contextlib.redirect_stdout(output):
            baseline.main()
        for text in ("office\n  Description: Office computers", "Captures:    2", "Windows:     Windows 11 24H2\n",
                     "Models:      Maker A, Maker B", "broken\n  Could not be read"):
            self.assertIn(text, output.getvalue())
        self.assertEqual((golden / "office/evtx-baseline.sqlite3").read_bytes(), before)
        self.assertEqual(len(list((golden / "office").iterdir())), 1)

    def test_published_file_has_no_details(self):
        service = ("System", "Service Control Manager")

        def rows(user, admin, command="run.exe --key Secret1"):
            return (
                logon(user, "EXAMPLE", "secrethost.example.test"), logon(admin, "EXAMPLE", "secrethost.example.test"),
                logon("svc_backup"), program("C:\\tool.exe"),
                event(SYSMON, 1, {"Image": "C:\\tool.exe", "CommandLine": "tool.exe --password Secret1"}),
                event(service, 7045, {"ServiceName": f"Sync {user}", "ImagePath": f"{command} {user}"}),
                finding("Rule", "high", "Secret1"),
            )

        first = self.capture("secretfolder", *rows("u1234567", "a1234567"), logon("U2345678"))
        self.add_system(first, "Windows 11", "Maker A")
        self.command("create", first)
        self.command("publish", self.root / "published.sqlite3")
        data = (self.root / "published.sqlite3").read_bytes().lower()
        for text in ("1234567", "2345678", "secret", "run.exe", "host01"):
            self.assertNotIn(text.encode(), data)
        for text in ("u0000001", "a0000001", "u0000002", "svc_backup", "tool.exe", "maker a"):
            self.assertIn(text.encode(), data)
        # The working database still has everything.
        self.assertIn(b"Secret1", (self.root / "test.sqlite3").read_bytes())

        other = self.capture("b", *rows("u7654321", "a7654321"))
        for database in ("test.sqlite3", "published.sqlite3"):
            result = self.compare(other, database=database)
            self.assertEqual(result["Values"], [])
            self.assertIn("EXAMPLE\\a7654321, EXAMPLE\\u7654321", result["Summary"])
        changed = self.capture("c", *rows("u7654321", "x7654321", "evil.exe"))
        self.assertEqual(self.compare(changed, database="published.sqlite3")["Values"], [
            ("Account", "EXAMPLE\\x7654321"), ("Service", "Sync u7654321 | evil.exe u7654321")])
        # The same files as in the baseline still get a full analysis.
        self.assertIn("EXAMPLE\\u1234567", self.compare(first, database="published.sqlite3")["Summary"])

    def test_computer_names_longer_than_15_characters(self):
        host = "very-long-computer-name.example.test"
        short = "VERY-LONG-COMPU"
        task = event(SECURITY, 4698, {"TaskName": f"\\\\Sync-{short}"}, 1, host)
        first = self.capture("a", logon("admin", short, host), logon(f"{short}$", "EXAMPLE", host), task)
        self.command("create", first)
        self.command("publish", self.root / "published.sqlite3")
        self.assertNotIn(b"very-long", (self.root / "published.sqlite3").read_bytes().lower())
        second = self.capture("b", logon("admin", "HOST01"), logon("HOST01$"))
        self.assertEqual(self.compare(second, database="published.sqlite3")["Values"], [])

    def test_people_are_numbered_in_order(self):
        people = baseline.Pseudonyms()
        for name, expected in (
            ("u1234567", "u0000001"), ("u2345678", "u0000002"), ("a1234567", "a0000001"),
            (r"example\U2345678", r"example\U0000002"), ("kb5001234", "kb5001234"), ("u12345671", "u12345671"),
        ):
            self.assertEqual(people.replace(name), expected)

    def test_volatile_parts_are_ignored(self):
        for first, second in (
            (r"C:\{A3F1B2C4-1111-2222-3333-444455556666}\x.exe", r"C:\{B3F1B2C4-1111-2222-3333-444455556667}\x.exe"),
            (r"\Task-S-1-5-21-1-2-3-1001", r"\Task-S-1-5-21-4-5-6-1002"),
            (r"C:\Temp\is-AB12C.tmp\setup.exe", r"C:\Temp\is-ZZ99Q.tmp\setup.exe"),
        ):
            self.assertEqual(baseline.normalize(first), baseline.normalize(second))
        for first, second in ((r"C:\a\svchost.exe", r"C:\b\svchost.exe"), ("deadbeef", "facade00f")):
            self.assertNotEqual(baseline.normalize(first), baseline.normalize(second))


if __name__ == "__main__":
    unittest.main()
