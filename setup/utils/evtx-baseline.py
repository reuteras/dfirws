"""Version and compare known-good EVTX captures using local DFIR tools."""

import argparse
from collections import Counter
import contextlib
import csv
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import uuid


SCHEMA = """
CREATE TABLE IF NOT EXISTS event_cache (id TEXT PRIMARY KEY, summary TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS scan_cache (id TEXT PRIMARY KEY, findings TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS captures (id TEXT PRIMARY KEY, metadata TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS comparisons (
    baseline TEXT NOT NULL, candidate TEXT NOT NULL, PRIMARY KEY (baseline, candidate)
);
CREATE TABLE IF NOT EXISTS promotions (sequence INTEGER PRIMARY KEY, capture TEXT NOT NULL, time TEXT NOT NULL);
"""
FINDING_FIELDS = (
    "Timestamp", "RuleID", "RuleTitle", "Level", "Computer",
    "Channel", "EventID", "RecordID", "Details", "SourceSHA256",
)
HAYABUSA_OPTIONS = ("dfir-timeline", "-w", "-a", "-Q", "-p", "verbose", "--iso-8601")


def now():
    return datetime.now(timezone.utc).isoformat()


def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def fingerprint(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True).encode()).hexdigest()


def tree_digest(root):
    if not root.is_dir():
        raise ValueError(f"Required directory does not exist: {root}")
    return fingerprint([
        (path.relative_to(root).as_posix(), sha256(path))
        for path in sorted(root.rglob("*")) if path.is_file()
    ])


def run_tool(command, directory, stdout=None):
    result = subprocess.run(
        [str(arg) for arg in command], cwd=directory, stdin=subprocess.DEVNULL,
        stdout=stdout if stdout is not None else subprocess.PIPE,
        stderr=subprocess.PIPE, check=False,
    )
    if result.returncode:
        diagnostic = (result.stderr or result.stdout or b"").decode("utf-8", errors="replace")
        raise ValueError(f"{Path(command[0]).name} exited with {result.returncode}: {diagnostic.strip()}")


def utc(value):
    date = datetime.fromisoformat(value.replace("Z", "+00:00"))
    if date.tzinfo is None:
        raise ValueError(f"Expected an event timestamp with a UTC offset: {value}")
    return date.astimezone(timezone.utc).isoformat()


def event_summary(parser, source, work):
    output = work / "events.jsonl"
    with output.open("wb") as stream:
        run_tool([parser, "-o", "jsonl", "--stop-after-one-error", source], parser.parent, stream)
    groups = {}
    with output.open(encoding="utf-8-sig") as stream:
        for line in stream:
            system = json.loads(line)["Event"]["System"]
            provider = system["Provider"]["#attributes"]["Name"]
            identifier = system["EventID"]
            if isinstance(identifier, dict):
                identifier = identifier["#text"]
            key = (system["Channel"] or "(unknown)", provider or "(unknown)", str(identifier))
            time = utc(system["TimeCreated"]["#attributes"]["SystemTime"])
            count, first, last = groups.get(key, (0, time, time))
            groups[key] = (count + 1, min(first, time), max(last, time))
    return [[*key, *summary] for key, summary in sorted(groups.items())]


def scan_findings(scanner, rules, sources, work):
    staged = work / "inputs"
    staged.mkdir()
    for digest, source in sources.items():
        target = staged / f"{digest}.evtx"
        # Scan a stable copy and confirm the source did not change during staging.
        shutil.copyfile(source, target)
        if sha256(target) != digest:
            raise ValueError(f"EVTX changed while being copied: {source}")
    output = work / "hayabusa.csv"
    command = [
        scanner, *HAYABUSA_OPTIONS, "-d", staged, "-r", rules, "-o", output,
    ]
    run_tool(command, scanner.parent)
    if not output.is_file():
        raise ValueError("Hayabusa did not produce its CSV. Review the rules and capture coverage.")
    if output.stat().st_size == 0:
        return []
    findings = []
    with output.open(encoding="utf-8-sig", newline="") as stream:
        rows = csv.DictReader(stream)
        if not {"RuleID", "EvtxFile", "Channel", "EventID"}.issubset(rows.fieldnames or []):
            raise ValueError("Hayabusa CSV is missing columns from its verbose profile.")
        for row in rows:
            digest = Path(row["EvtxFile"].replace("\\", "/")).stem
            findings.append({**{key: row.get(key, "") for key in FINDING_FIELDS}, "SourceSHA256": digest})
    return findings


def capture_inputs(db, args):
    source_dir = args.input.resolve(strict=True)
    if not source_dir.is_dir():
        raise ValueError("Input must be a directory containing a complete snapshot of EVTX exports.")
    sources = {}
    for path in sorted(source_dir.rglob("*")):
        if path.is_file() and path.suffix.lower() == ".evtx":
            sources.setdefault(sha256(path), path)
    if not sources:
        raise ValueError("No EVTX files found in the capture directory.")
    parser = args.evtx_dump.resolve(strict=True)
    scanner = args.hayabusa.resolve(strict=True)
    rules = (args.rules or scanner.parent / "rules").resolve(strict=True)
    parser_sha = sha256(parser)
    parser_id = fingerprint(["evtx_dump", 1, parser_sha])
    scanner_id = {
        "HayabusaSHA256": sha256(scanner),
        "RulesSHA256": tree_digest(rules),
        "ConfigSHA256": tree_digest(scanner.parent / "config"),
        "RulesConfigSHA256": tree_digest(scanner.parent / "rules" / "config"),
        "Options": " ".join(HAYABUSA_OPTIONS),
    }
    scan_id = fingerprint([1, scanner_id, sorted(sources)])
    capture_id = fingerprint([parser_id, scan_id])
    existing = db.execute("SELECT metadata FROM captures WHERE id = ?", (capture_id,)).fetchone()
    if existing:
        capture = json.loads(existing[0])
        capture["InputPath"] = str(source_dir)
        capture["Sources"] = {key: str(path) for key, path in sources.items()}
        return capture_id, capture

    event_ids = []
    with tempfile.TemporaryDirectory(prefix="dfirws-baseline-") as directory:
        work = Path(directory)
        for digest, path in sources.items():
            cache_id = fingerprint([parser_id, digest])
            event_ids.append(cache_id)
            cached = db.execute("SELECT 1 FROM event_cache WHERE id = ?", (cache_id,)).fetchone()
            if not cached:
                rows = event_summary(parser, path, work)
                if sha256(path) != digest:
                    raise ValueError(f"EVTX changed while being parsed: {path}")
                db.execute("INSERT INTO event_cache VALUES (?, ?)", (cache_id, json.dumps(rows)))
        if not db.execute("SELECT 1 FROM scan_cache WHERE id = ?", (scan_id,)).fetchone():
            findings = scan_findings(scanner, rules, sources, work)
            db.execute("INSERT INTO scan_cache VALUES (?, ?)", (scan_id, json.dumps(findings)))

    capture = {
        "CreatedUtc": now(), "InputPath": str(source_dir),
        "Sources": {key: str(path) for key, path in sources.items()},
        "EventCache": event_ids, "ScanCache": scan_id,
        "EvtxDumpSHA256": parser_sha, "Hayabusa": scanner_id,
    }
    db.execute("INSERT INTO captures VALUES (?, ?)", (capture_id, json.dumps(capture)))
    return capture_id, capture


def load_capture(db, identifier):
    return json.loads(db.execute("SELECT metadata FROM captures WHERE id = ?", (identifier,)).fetchone()[0])


def publish(db, active, destination):
    """Write a fresh database containing only the approved active capture."""
    destination = destination.resolve()
    if destination.exists():
        raise ValueError(f"Destination already exists: {destination}")
    candidate = load_capture(db, active)
    candidate["InputPath"] = "Published golden image"
    candidate["Sources"] = {key: Path(value).name for key, value in candidate["Sources"].items()}
    # Stage beside the target so a failed publication leaves no incomplete seed.
    with tempfile.TemporaryDirectory(dir=destination.parent) as directory:
        staged = Path(directory) / "baseline.sqlite3"
        with contextlib.closing(sqlite3.connect(staged)) as shared, shared:
            shared.executescript(SCHEMA)
            for identifier in candidate["EventCache"]:
                row = db.execute("SELECT * FROM event_cache WHERE id = ?", (identifier,)).fetchone()
                shared.execute("INSERT INTO event_cache VALUES (?, ?)", row)
            row = db.execute("SELECT * FROM scan_cache WHERE id = ?", (candidate["ScanCache"],)).fetchone()
            shared.execute("INSERT INTO scan_cache VALUES (?, ?)", row)
            shared.execute("INSERT INTO captures VALUES (?, ?)", (active, json.dumps(candidate)))
            shared.execute("INSERT INTO promotions (capture, time) VALUES (?, ?)", (active, now()))
        # Exclusive destination creation avoids replacing another publisher's file.
        target = destination.open("xb")
        try:
            with target, staged.open("rb") as source:
                shutil.copyfileobj(source, target)
        except OSError:
            destination.unlink()
            raise


def event_counts(db, capture):
    result = {}
    for cache_id in capture["EventCache"]:
        value = db.execute("SELECT summary FROM event_cache WHERE id = ?", (cache_id,)).fetchone()[0]
        for channel, provider, event_id, count, first, last in json.loads(value):
            key = (channel, provider, event_id)
            old_count, old_first, old_last = result.get(key, (0, first, last))
            result[key] = (old_count + count, min(old_first, first), max(old_last, last))
    return result


def finding_key(row):
    return row["RuleID"], row["Channel"], row["EventID"]


def load_findings(db, capture):
    value = db.execute("SELECT findings FROM scan_cache WHERE id = ?", (capture["ScanCache"],)).fetchone()[0]
    return json.loads(value)


def change(before, after):
    if before == after:
        return "Unchanged"
    if not before:
        return "New"
    if not after:
        return "Not observed"
    return "Increased" if after > before else "Decreased"


def write_csv(path, header, rows):
    # Event text may start with a spreadsheet formula marker.
    def safe(value):
        if isinstance(value, str) and value.lstrip().startswith(("=", "+", "-", "@")):
            return "'" + value
        return value

    with path.open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(header)
        writer.writerows([safe(value) for value in row] for row in rows)


def write_json(path, value):
    path.write_text(json.dumps(value, indent=2) + "\n", encoding="utf-8")


def compare(db, base_id, base, candidate_id, candidate, root):
    before, after = event_counts(db, base), event_counts(db, candidate)
    base_channels = {key[0] for key in before}
    candidate_channels = {key[0] for key in after}
    base_findings, candidate_findings = load_findings(db, base), load_findings(db, candidate)
    before_rules = Counter(map(finding_key, base_findings))
    after_rules = Counter(map(finding_key, candidate_findings))
    same_rules = base["Hayabusa"] == candidate["Hayabusa"]
    run = root.resolve(strict=True) / f"evtx-comparison-{uuid.uuid4().hex}"
    run.mkdir()
    files = ("event-diff.csv", "rule-diff.csv", "findings.csv", "coverage.json")
    manifest = {
        "Action": "EVTX baseline comparison", "InputPath": candidate["InputPath"],
        "StartedUtc": now(), "Status": "Partial", "Outputs": files,
        "Baseline": base_id, "Candidate": candidate_id, "SameHayabusaConfiguration": same_rules,
    }
    write_json(run / "run.json", manifest)
    event_rows = []
    for key in sorted(before.keys() | after.keys()):
        old, old_first, old_last = before.get(key, (0, "", ""))
        new, first, last = after.get(key, (0, "", ""))
        state = "Channel not observed" if key[0] not in candidate_channels else change(old, new)
        event_rows.append((*key, old, new, old_first, old_last, first, last, state))
    write_csv(run / files[0], (
        "Channel", "Provider", "EventId", "BaselineCount", "CandidateCount",
        "BaselineFirstUtc", "BaselineLastUtc",
        "CandidateFirstUtc", "CandidateLastUtc", "Change",
    ), event_rows)
    write_csv(run / files[1], ("RuleID", "Channel", "EventID", "BaselineCount", "CandidateCount", "Change"), (
        (*key, before_rules[key], after_rules[key],
         change(before_rules[key], after_rules[key]) if same_rules else "Scanner or rules changed")
        for key in sorted(before_rules.keys() | after_rules.keys())
    ))
    write_csv(run / files[2], (*FINDING_FIELDS, "SourcePath", "BaselineCount"), (
        (*[row[field] for field in FINDING_FIELDS],
         candidate["Sources"].get(row["SourceSHA256"], ""),
         before_rules[finding_key(row)] if same_rules else "")
        for row in candidate_findings
    ))
    write_json(run / files[3], {
        "BaselineChannels": sorted(base_channels), "CandidateChannels": sorted(candidate_channels),
        "BaselineChannelsNotObserved": sorted(base_channels - candidate_channels),
        "BaselineSources": base["Sources"], "CandidateSources": candidate["Sources"],
        "BaselineEvtxDumpSHA256": base["EvtxDumpSHA256"],
        "CandidateEvtxDumpSHA256": candidate["EvtxDumpSHA256"],
        "BaselineHayabusa": base["Hayabusa"], "CandidateHayabusa": candidate["Hayabusa"],
    })
    manifest["Status"] = "Completed"
    write_json(run / "run.json", manifest)
    return run


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", required=True, type=Path)
    commands = parser.add_subparsers(dest="action", required=True)
    for name in ("create", "compare"):
        command = commands.add_parser(name)
        command.add_argument("input", type=Path)
        command.add_argument("--evtx-dump", type=Path, default=Path(r"C:\Tools\bin\evtx_dump.exe"))
        command.add_argument("--hayabusa", type=Path, default=Path(r"C:\Tools\hayabusa\hayabusa.exe"))
        command.add_argument("--rules", type=Path)
        if name == "compare":
            command.add_argument("--output-root", type=Path, default=Path.cwd())
    promote = commands.add_parser("promote")
    promote.add_argument("candidate")
    promote.add_argument("--against", required=True)
    commands.add_parser("history")
    publication = commands.add_parser("publish")
    publication.add_argument("destination", type=Path)
    args = parser.parse_args()
    with sqlite3.connect(args.db, timeout=30) as db:
        db.executescript(SCHEMA)
        db.execute("BEGIN IMMEDIATE")
        row = db.execute("SELECT capture FROM promotions ORDER BY sequence DESC LIMIT 1").fetchone()
        active = row[0] if row else None
        if args.action == "history":
            for identifier, time in db.execute("SELECT capture, time FROM promotions ORDER BY sequence DESC"):
                print(f"{identifier}  {time}")
        elif args.action == "create":
            if active:
                raise ValueError("This database already has a baseline. Use compare and promote to update it.")
            identifier, _ = capture_inputs(db, args)
            db.execute("INSERT INTO promotions (capture, time) VALUES (?, ?)", (identifier, now()))
            print(f"Baseline: {identifier}")
        elif not active:
            raise ValueError("Create a baseline first.")
        elif args.action == "publish":
            publish(db, active, args.destination)
            print(f"Published: {args.destination}")
        elif args.action == "promote":
            if args.against != active:
                raise ValueError(f"The active baseline changed. Compare again against {active}.")
            if args.candidate != active:
                reviewed = db.execute(
                    "SELECT 1 FROM comparisons WHERE baseline = ? AND candidate = ?",
                    (active, args.candidate),
                ).fetchone()
                if not reviewed:
                    raise ValueError("Compare this candidate against the active baseline before promoting it.")
                db.execute("INSERT INTO promotions (capture, time) VALUES (?, ?)", (args.candidate, now()))
            print(f"Baseline: {args.candidate}")
        else:
            identifier, capture = capture_inputs(db, args)
            base = load_capture(db, active)
            path = compare(db, active, base, identifier, capture, args.output_root)
            db.execute("INSERT OR IGNORE INTO comparisons VALUES (?, ?)", (active, identifier))
            print(f"Baseline: {active}\nCandidate: {identifier}\nComparison: {path}")


if __name__ == "__main__":
    try:
        main()
    except (OSError, sqlite3.Error, ValueError, KeyError) as error:
        print(f"EVTX baseline: {error}", file=sys.stderr)
        sys.exit(1)
