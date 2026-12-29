"""Version and compare known-good EVTX captures using local DFIR tools."""

import argparse
import contextlib
import csv
import hashlib
import html
import io
import json
import re
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import uuid
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

SCHEMA = """
CREATE TABLE IF NOT EXISTS event_cache (id TEXT PRIMARY KEY, summary TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS scan_cache (id TEXT PRIMARY KEY, findings TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS captures (id TEXT PRIMARY KEY, metadata TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS comparisons (
    baseline TEXT NOT NULL, candidate TEXT NOT NULL, PRIMARY KEY (baseline, candidate)
);
CREATE TABLE IF NOT EXISTS info (name TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS promotions (sequence INTEGER PRIMARY KEY, capture TEXT NOT NULL, time TEXT NOT NULL);
"""
FINDING_FIELDS = (
    "Timestamp", "RuleID", "RuleTitle", "Level", "Computer",
    "Channel", "EventID", "RecordID", "Details", "SourceSHA256",
)
LEVELS = ("emer", "crit", "high", "med", "low", "info")
SHOWN_LEVELS = 4
TABLE_ROWS = 200
# Parts of a value that differ between hosts or versions, without being a new program or task.
VOLATILE = [(re.compile(pattern), text) for pattern, text in (
    (r"\{?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}?", "<guid>"),
    (r"s-1-5-21-\d+-\d+-\d+-\d+", "<sid>"),
    (r"\\users\\(?!public\\)[^\\]+", r"\\users\\<user>"),
    (r"\\is-[a-z0-9]{5}\.tmp", r"\\is-<random>.tmp"),
    (r"\d+(?:\.\d+){2,}(?:-\d+)?", "<version>"),
    (r"(?<![0-9a-z])(?=[a-f]*[0-9])[0-9a-f]{8,}(?![0-9a-z])", "<hex>"),
)]
# Personal accounts: a letter for the type of account, and the number of the person.
PERSON = re.compile(r"(?<![a-z0-9])([a-z])([0-9]{7})(?![a-z0-9])", re.IGNORECASE)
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


def normalize(value):
    value = value.strip().lower()
    for pattern, text in VOLATILE:
        value = pattern.sub(text, value)
    return value


def comparable(kind, normalized):
    """Return the text to compare: personal accounts by type, and what services and tasks run as a hash."""
    text = PERSON.sub(r"\1<person>", normalized)
    name, separator, command = text.partition(" | ")
    if kind not in ("Service", "Scheduled task") or not separator or re.fullmatch(r"sha256:[0-9a-f]{64}", command):
        return text
    return f"{name} | sha256:{hashlib.sha256(command.encode()).hexdigest()}"


def computer_names(computer):
    """Return the name without its domain, also as the 15 characters that Windows uses in account names."""
    name = computer.split(".")[0].lower()
    return {name, name[:15]} - {""}


def account(data, computer):
    """Return the account as it was logged, and without the name of its own computer."""
    name, domain = str(data.get("TargetUserName") or ""), str(data.get("TargetDomainName") or "")
    if name in ("", "-"):
        return None
    hosts = computer_names(computer)
    known_name = re.sub(r"^(dwm|umfd)-\d+$", r"\1-<n>", name.lower())
    if known_name.endswith("$") and known_name[:-1] in hosts:
        known_name = "<computer>$"
    known_domain = "<computer>" if domain.lower() in hosts else domain.lower()
    return f"{domain}\\{name}", f"{known_domain}\\{known_name}"


def event_value(channel, provider, identifier, data, computer):
    """Return kind, value, normalized value and details for events that name something worth comparing."""
    def text(name):
        return str(data.get(name) or "").strip()

    user = text("User") or text("SubjectUserName")
    if (provider, identifier) in (("Microsoft-Windows-Sysmon", "1"), ("Microsoft-Windows-Security-Auditing", "4688")):
        value = text("Image") or text("NewProcessName")
        details = f"User: {user} | Command line: {text('CommandLine')}"
        return ("Program", value, normalize(value), details) if value else None
    if (provider, identifier) in (
        ("Service Control Manager", "7045"), ("Microsoft-Windows-Security-Auditing", "4697"),
    ):
        path = text("ImagePath") or text("ServiceFileName")
        # Windows adds a random number to the services it creates for each user.
        name = re.sub(r"_[0-9a-f]{4,8}$", "_<random>", text("ServiceName").lower())
        details = f"Account: {text('AccountName') or text('ServiceAccount')}"
        return "Service", f"{text('ServiceName')} | {path}", f"{normalize(name)} | {normalize(path)}", details
    if (provider, identifier) in (
        ("Microsoft-Windows-Security-Auditing", "4698"), ("Microsoft-Windows-Security-Auditing", "4702"),
        ("Microsoft-Windows-TaskScheduler", "106"), ("Microsoft-Windows-TaskScheduler", "140"),
    ):
        content = text("TaskContent") or text("TaskContentNew")
        names, classes = (
            [html.unescape(found).strip() for found in re.findall(rf"<(?:{tags})>(.*?)</", content, re.DOTALL)]
            for tags in ("Command|Arguments", "ClassId")
        )
        # A class ID says what the task runs, so it is compared as it is.
        normalized = [*map(normalize, [text("TaskName"), *names]), *map(str.lower, classes)]
        details = f"User: {user or text('UserContext') or text('UserName')}"
        return "Scheduled task", " | ".join([text("TaskName"), *names, *classes]), " | ".join(normalized), details
    if channel == "Security" and identifier in ("4624", "4720"):
        found = account(data, computer)
        if found:
            logon = f"Logon type: {text('LogonType')} | From: {text('IpAddress')}"
            return "Account", *found, "Account created" if identifier == "4720" else logon
    return None


def event_summary(parser, source, work):
    """Count event types and collect the programs, services, tasks and accounts in one EVTX file."""
    output = work / "events.jsonl"
    with output.open("wb") as stream:
        run_tool([parser, "-o", "jsonl", "--stop-after-one-error", source], parser.parent, stream)
    groups, values = {}, {}

    def add(target, key, time, first_seen):
        entry = target.setdefault(key, {"Count": 0, "First": time, "Last": time, **first_seen})
        entry["Count"] += 1
        if time < entry["First"]:
            entry.update(first_seen, First=time)
        entry["Last"] = max(entry["Last"], time)

    with output.open(encoding="utf-8-sig") as stream:
        for line in stream:
            event = json.loads(line)["Event"]
            system = event["System"]
            provider = system["Provider"]["#attributes"]["Name"] or "(unknown)"
            identifier = system["EventID"]
            if isinstance(identifier, dict):
                identifier = identifier["#text"]
            channel, identifier = system["Channel"] or "(unknown)", str(identifier)
            time = utc(system["TimeCreated"]["#attributes"]["SystemTime"])
            seen = {"RecordID": system.get("EventRecordID", ""), "Computer": system.get("Computer") or ""}
            add(groups, (channel, provider, identifier), time, seen)
            data = event.get("EventData")
            if not isinstance(data, dict):
                continue
            found = event_value(channel, provider, identifier, data, seen["Computer"])
            if found:
                kind, value, normalized, details = found
                add(values, (kind, normalized), time, {
                    **seen, "Value": value, "Details": details[:1000], "Channel": channel, "EventID": identifier,
                })
    return {
        "Events": [[*key, entry] for key, entry in sorted(groups.items())],
        "Values": [[*key, entry] for key, entry in sorted(values.items())],
    }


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


def read_hosts(directory):
    """Read Windows version and hardware model from the collection.json files of Export-HostEvtx.ps1."""
    hosts = []
    for path in sorted(directory.rglob("collection.json")):
        try:
            collection = json.loads(path.read_text(encoding="utf-8-sig"))
            system = collection.get("System") or {}
            hosts.append({
                "Host": str(collection.get("Host") or path.parent.name),
                **{name: str(system.get(name) or "") for name in ("Windows", "Build", "Model")},
            })
        except (AttributeError, ValueError):
            hosts.append({"Host": path.parent.name, "Windows": "", "Build": "", "Model": ""})
    return hosts


def capture_inputs(db, args, directory):
    source_dir = directory.resolve(strict=True)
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
    parser_id = fingerprint(["evtx_dump", 3, parser_sha])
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
        if (hosts := read_hosts(source_dir)) and hosts != capture.get("Hosts"):
            capture["Hosts"] = hosts
            db.execute("UPDATE captures SET metadata = ? WHERE id = ?", (json.dumps(capture), capture_id))
        capture["InputPath"] = str(source_dir)
        capture["Sources"] = {key: str(path) for key, path in sources.items()}
        return capture_id, capture

    event_ids = []
    with tempfile.TemporaryDirectory(prefix="dfirws-baseline-") as temporary:
        work = Path(temporary)
        for digest, path in sources.items():
            cache_id = fingerprint([parser_id, digest])
            event_ids.append(cache_id)
            cached = db.execute("SELECT 1 FROM event_cache WHERE id = ?", (cache_id,)).fetchone()
            if not cached:
                summary = {"Source": digest, **event_summary(parser, path, work)}
                if sha256(path) != digest:
                    raise ValueError(f"EVTX changed while being parsed: {path}")
                db.execute("INSERT INTO event_cache VALUES (?, ?)", (cache_id, json.dumps(summary)))
        if not db.execute("SELECT 1 FROM scan_cache WHERE id = ?", (scan_id,)).fetchone():
            findings = scan_findings(scanner, rules, sources, work)
            db.execute("INSERT INTO scan_cache VALUES (?, ?)", (scan_id, json.dumps(findings)))

    capture = {
        "CreatedUtc": now(), "InputPath": str(source_dir), "Hosts": read_hosts(source_dir),
        "Sources": {key: str(path) for key, path in sources.items()},
        "EventCache": event_ids, "ScanCache": scan_id,
        "EvtxDumpSHA256": parser_sha, "Hayabusa": scanner_id,
    }
    db.execute("INSERT INTO captures VALUES (?, ?)", (capture_id, json.dumps(capture)))
    return capture_id, capture


def load_capture(db, identifier):
    return json.loads(db.execute("SELECT metadata FROM captures WHERE id = ?", (identifier,)).fetchone()[0])


def load_members(db, identifier):
    """Return the captures of a baseline. A baseline from one capture is that capture."""
    capture = load_capture(db, identifier)
    return {member: load_capture(db, member) for member in capture["Members"]} if "Members" in capture else {
        identifier: capture,
    }


def combine(db, members):
    """Store a baseline that consists of several captures."""
    if len(members) == 1:
        return next(iter(members))
    identifier = fingerprint(["baseline", sorted(members)])
    db.execute("INSERT OR IGNORE INTO captures VALUES (?, ?)", (identifier, json.dumps({
        "CreatedUtc": now(), "InputPath": f"{len(members)} captures", "Members": sorted(members),
    })))
    return identifier


def add_capture(db, active, candidate):
    """Return a baseline with one more capture. A new analysis of the same files replaces the earlier one."""
    added = load_capture(db, candidate)
    members = {
        key: value for key, value in load_members(db, active).items()
        if value["Sources"].keys() != added["Sources"].keys()
    }
    return combine(db, {**members, candidate: added})


class Pseudonyms:
    """Number the people in the order they are found. All accounts of one person get the same number."""

    def __init__(self):
        self.numbers = {}

    def replace(self, text):
        return PERSON.sub(
            lambda match: f"{match[1]}{self.numbers.setdefault(match[2], len(self.numbers) + 1):07d}", text)


def public_summary(summary, people):
    """Keep only what a comparison needs from one EVTX file."""
    if isinstance(summary, list):
        return summary
    counts = ("Count", "First", "Last")
    entries = [row[-1] for row in summary["Events"] + summary["Values"]]
    hosts = set().union(*(computer_names(entry.get("Computer", "")) for entry in entries))
    names = "|".join(re.escape(name) for name in sorted(hosts, key=len, reverse=True))
    host_name = re.compile(rf"(?<![a-z0-9])(?:{names})(?![a-z0-9])") if names else None
    values = []
    for kind, normalized, entry in summary["Values"]:
        name, separator, _ = normalized.partition(" | ")
        text = normalized
        if kind in ("Service", "Scheduled task") and separator:
            text = f"{name} | {comparable(kind, normalized).rpartition(' | ')[2]}"
        if host_name:
            text = host_name.sub("<computer>", text)
        values.append([kind, people.replace(text), {field: entry[field] for field in counts}])
    return {
        "Source": "",
        "Events": [[*key, {field: entry[field] for field in counts}] for *key, entry in summary["Events"]],
        "Values": values,
    }


def publish(db, active, destination, description):
    """Write a fresh database with only what is needed to compare with the active baseline.

    The shortened data gets other IDs, or it would be used instead of a full analysis of the same files.
    """
    destination = destination.resolve()
    if destination.exists():
        raise ValueError(f"Destination already exists: {destination}")
    members = load_members(db, active)
    # Stage beside the target so a failed publication leaves no incomplete seed.
    with tempfile.TemporaryDirectory(dir=destination.parent) as directory:
        staged = Path(directory) / "baseline.sqlite3"
        with contextlib.closing(sqlite3.connect(staged)) as shared, shared:
            shared.executescript(SCHEMA)
            people = Pseudonyms()
            published = {}
            for member, capture in members.items():
                caches = []
                for identifier in capture["EventCache"]:
                    summary = db.execute("SELECT summary FROM event_cache WHERE id = ?", (identifier,)).fetchone()[0]
                    caches.append(fingerprint(["published", identifier]))
                    shared.execute("INSERT OR IGNORE INTO event_cache VALUES (?, ?)", (
                        caches[-1], json.dumps(public_summary(json.loads(summary), people))))
                kept = ("RuleID", "RuleTitle", "Level", "Channel", "EventID")
                findings = [
                    {**dict.fromkeys(FINDING_FIELDS, ""), **{field: row[field] for field in kept}}
                    for row in load_findings(db, capture)
                ]
                scan = fingerprint(["published", capture["ScanCache"]])
                shared.execute("INSERT OR IGNORE INTO scan_cache VALUES (?, ?)", (scan, json.dumps(findings)))
                capture.update(
                    InputPath="Published golden image", PublishedFrom=member, EventCache=caches, ScanCache=scan,
                    Sources=dict.fromkeys(capture["Sources"], ""),
                    Hosts=[{**host, "Host": ""} for host in capture.get("Hosts", [])],
                )
                published[fingerprint(["published", member])] = capture
            for member, capture in published.items():
                shared.execute("INSERT INTO captures VALUES (?, ?)", (member, json.dumps(capture)))
            baseline = combine(shared, published)
            shared.execute("INSERT INTO info VALUES ('Description', ?)", (description,))
            shared.execute("INSERT INTO promotions (capture, time) VALUES (?, ?)", (baseline, now()))
        # Exclusive destination creation avoids replacing another publisher's file.
        target = destination.open("xb")
        try:
            with target, staged.open("rb") as source:
                shutil.copyfileobj(source, target)
        except OSError:
            destination.unlink()
            raise


def known_systems(captures, name):
    """Return the different Windows versions or hardware models in some captures."""
    return sorted({host[name] for capture in captures for host in capture.get("Hosts", []) if host[name]})


def list_baselines(root):
    """Print the published baselines, without changing them."""
    found = sorted(root.glob("*/evtx-baseline.sqlite3")) if root.is_dir() else []
    if not found:
        print(f"No baselines in {root}")
    for path in found:
        print(path.parent.name)
        try:
            # The folder is read-only, so SQLite must not try to make a lock file.
            with contextlib.closing(sqlite3.connect(f"{path.resolve().as_uri()}?immutable=1", uri=True)) as db:
                active, published = db.execute(
                    "SELECT capture, time FROM promotions ORDER BY sequence DESC LIMIT 1").fetchone()
                members = load_members(db, active).values()
                has_info = db.execute("SELECT 1 FROM sqlite_master WHERE name = 'info'").fetchone()
                row = has_info and db.execute("SELECT value FROM info WHERE name = 'Description'").fetchone()
        except (sqlite3.Error, TypeError, ValueError, KeyError) as error:
            print(f"  Could not be read: {error}")
            continue
        for title, value in (
            ("Description", row[0] if row else ""), ("Published", published[:10]), ("Captures", len(members)),
            ("Windows", ", ".join(known_systems(members, "Windows"))),
            ("Models", ", ".join(known_systems(members, "Model"))),
        ):
            print(f"  {title + ':':<13}{value or 'not recorded'}")


def merge(target, key, entry):
    old = target.get(key)
    if old is None:
        target[key] = dict(entry)
        return
    merged = dict(entry if entry["First"] < old["First"] else old)
    merged.update(Count=old["Count"] + entry["Count"], Last=max(old["Last"], entry["Last"]))
    target[key] = merged


def load_events(db, capture):
    """Return event types and values of a capture. Values are None in captures from earlier versions."""
    events, values = {}, {}
    for cache_id in capture["EventCache"]:
        summary = json.loads(db.execute("SELECT summary FROM event_cache WHERE id = ?", (cache_id,)).fetchone()[0])
        if isinstance(summary, list):
            values = None
            for channel, provider, event_id, count, first, last in summary:
                merge(events, (channel, provider, event_id), {"Count": count, "First": first, "Last": last})
            continue
        for *key, entry in summary["Events"]:
            merge(events, tuple(key), {**entry, "Source": summary["Source"]})
        if values is not None:
            for *key, entry in summary["Values"]:
                merge(values, tuple(key), {**entry, "Source": summary["Source"]})
    return events, values


def load_baseline(db, members):
    """Combine captures. Counts are the highest in one capture, so that more captures do not raise them."""
    events, rules, values = {}, Counter(), set()
    for capture in members.values():
        capture_events, capture_values = load_events(db, capture)
        for key, entry in capture_events.items():
            old = events.get(key, entry)
            events[key] = {
                "Count": max(old["Count"], entry["Count"]),
                "First": min(old["First"], entry["First"]), "Last": max(old["Last"], entry["Last"]),
            }
        rules |= Counter(map(finding_key, load_findings(db, capture)))
        if values is None or capture_values is None:
            values = None
        else:
            values |= {(kind, comparable(kind, normalized)) for kind, normalized in capture_values}
    return events, rules, values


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


def level_rank(level):
    return next((rank for rank, name in enumerate(LEVELS) if level.lower().startswith(name)), len(LEVELS))


def event_titles(scanner):
    """Read the event descriptions that come with Hayabusa."""
    path = scanner.parent / "rules" / "config" / "channel_eid_info.txt"
    if not path.is_file():
        return {}
    with path.open(encoding="utf-8-sig", newline="") as stream:
        return {(row["Channel"].lower(), row["EventID"]): row["EventTitle"] for row in csv.DictReader(stream)}


def group_findings(findings, before_rules):
    """Group findings the baseline does not have by rule, the most severe first."""
    groups = {}
    for row in findings:
        if before_rules[finding_key(row)] or level_rank(row["Level"]) >= SHOWN_LEVELS:
            continue
        group = groups.setdefault((level_rank(row["Level"]), row["RuleTitle"], row["RuleID"]), {
            "Rows": 0, "Hosts": set(), "First": row, "Last": row["Timestamp"],
        })
        group["Rows"] += 1
        group["Hosts"].add(row["Computer"])
        group["Last"] = max(group["Last"], row["Timestamp"])
        if row["Timestamp"] < group["First"]["Timestamp"]:
            group["First"] = row
    return [groups[key] for key in sorted(groups)]


def html_table(header, rows, file):
    if not rows:
        return "<p>None.</p>"
    cells = "".join(f"<th>{html.escape(name)}</th>" for name in header)
    body = "\n".join(
        "<tr>" + "".join(f"<td>{html.escape(str(value))}</td>" for value in row) + "</tr>"
        for row in rows[:TABLE_ROWS]
    )
    more = f"<p>{len(rows) - TABLE_ROWS} more are in {file}.</p>" if len(rows) > TABLE_ROWS else ""
    return f"<table><thead><tr>{cells}</tr></thead><tbody>{body}</tbody></table>{more}"


def write_summary(path, info, notes, findings, events, values):
    """Write the page that shows what the baseline does not have."""
    note_html = "".join(f"<li>{html.escape(note)}</li>" for note in notes)
    path.write_text(f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>EVTX comparison</title>
<style>
body {{ font: 1rem system-ui, sans-serif; margin: 2rem; }}
table {{ border-collapse: collapse; width: 100%; }}
th, td {{ padding: .4rem .6rem; text-align: left; vertical-align: top; border-bottom: 1px solid #888;
  overflow-wrap: anywhere; }}
summary {{ font-size: 1.5rem; font-weight: bold; margin: 1rem 0; cursor: pointer; }}
</style>
</head>
<body>
<h1>EVTX comparison</h1>
<p>{html.escape(info)}</p>
<p>This page shows what the baseline does not have. An empty page does not prove that a host is clean.</p>
<h2>Gaps and limits</h2>
{f"<ul>{note_html}</ul>" if notes else "<p>All logs in the baseline are also in the new capture.</p>"}
<h2>New findings ({len(findings)} rules)</h2>
{html_table(("Level", "Rule", "Count", "Hosts", "First", "Last", "First event", "File", "Record"),
            findings, "findings.csv")}
<h2>New event types ({len(events)})</h2>
{html_table(("Log", "Provider", "Event ID", "Description", "Count", "First", "Last", "Host", "File", "Record"),
            events, "event-diff.csv")}
<details>
<summary>New programs, services, tasks and accounts ({len(values)})</summary>
<p>User names, versions, GUIDs and random parts are ignored in the comparison. Expect normal software here too.</p>
{html_table(("Type", "Value", "Count", "First", "Last", "Host", "Details", "File", "Record"), values, "new-values.csv")}
</details>
<h2>Look at an event</h2>
<p>Open the file in FullEventLogView, or use the file and record number in PowerShell:</p>
<pre>Get-WinEvent -Path '&lt;file&gt;' -FilterXPath '*[System[EventRecordID=&lt;record&gt;]]' | Format-List *</pre>
</body>
</html>
""", encoding="utf-8")


def coverage_notes(before, after, before_values, after_values):
    """Return what the comparison could not see, and the logs that only the new capture has."""
    base_channels, channels = {key[0] for key in before}, {key[0] for key in after}
    notes = [
        f"{channel}: in the baseline, but no events in the new capture. Nothing is known about this log."
        for channel in sorted(base_channels - channels)
    ]
    extra = channels - base_channels
    for channel in sorted(extra):
        types = sum(1 for key in after if key[0] == channel)
        notes.append(f"{channel}: not in the baseline. Its {types} event types are only in event-diff.csv.")
    skipped = set()
    if before_values is None:
        notes.append(
            "Programs, services, tasks and accounts were not compared, because the baseline is from an earlier "
            "version. Compare its own capture again and promote it.")
        return notes, extra, {"Program", "Service", "Scheduled task", "Account"}
    for kind, source in (("Program", "Sysmon 1 or Security 4688"), ("Account", "Security 4624")):
        missing = [name for name, values in (("baseline", before_values), ("new capture", after_values))
                   if not any(key[0] == kind for key in values)]
        if missing:
            skipped.add(kind)
            notes.append(f"{kind}s were not compared: no {source} events in the {' or the '.join(missing)}.")
    return notes, extra, skipped


def system_notes(members, candidate):
    """Return differences in Windows version and hardware model, which explain new drivers and services."""
    notes = []
    for name, title, effect in (
        ("Windows", "Windows version", "Programs, services and tasks can be new because of that."),
        ("Model", "hardware model", "Drivers and their services can be new because of that."),
    ):
        known = known_systems(members, name)
        hosts = candidate.get("Hosts", [])
        if not known or not any(host[name] for host in hosts):
            where = "new capture" if known else "baseline"
            notes.append(f"The {title} was not compared, because the {where} does not have it.")
            continue
        for host in hosts:
            if not host[name]:
                notes.append(f"{host['Host']}: the {title} is unknown.")
            elif host[name] not in known:
                notes.append(f"{host['Host']}: the {title} {host[name]} is not in the baseline. {effect}")
    return notes


def compare(db, base_id, candidate_id, candidate, root, scanner):
    members = load_members(db, base_id)
    before, before_rules, before_values = load_baseline(db, members)
    after, after_values = load_events(db, candidate)
    candidate_findings = load_findings(db, candidate)
    after_rules = Counter(map(finding_key, candidate_findings))
    same_rules = all(member["Hayabusa"] == candidate["Hayabusa"] for member in members.values())
    base_channels, candidate_channels = {key[0] for key in before}, {key[0] for key in after}
    sources = candidate["Sources"]
    run = root.resolve(strict=True) / f"evtx-comparison-{uuid.uuid4().hex}"
    run.mkdir()
    files = ("summary.html", "event-diff.csv", "rule-diff.csv", "findings.csv", "new-values.csv", "coverage.json")
    manifest = {
        "Action": "EVTX baseline comparison", "InputPath": candidate["InputPath"],
        "StartedUtc": now(), "Status": "Partial", "Outputs": files,
        "Baseline": base_id, "BaselineCaptures": len(members), "Candidate": candidate_id,
        "SameHayabusaConfiguration": same_rules,
    }
    write_json(run / "run.json", manifest)
    absent = {"Count": 0, "First": "", "Last": ""}
    event_rows, new_events = [], []
    notes, extra, skipped = coverage_notes(before, after, before_values, after_values)
    notes += system_notes(members.values(), candidate)
    personal = [] if "Account" in skipped else sorted({
        entry["Value"] for (kind, normalized), entry in after_values.items()
        if kind == "Account" and PERSON.search(normalized) and (kind, comparable(kind, normalized)) in before_values
    })
    if personal:
        notes.append(
            f"Personal accounts are only compared by type (first letter). Check that these {len(personal)} are "
            f"expected on the host: {', '.join(personal[:20])}{', ...' if len(personal) > 20 else ''}")
    titles = event_titles(scanner)
    for key in sorted(before.keys() | after.keys()):
        old, new = before.get(key, absent), after.get(key, absent)
        state = "Channel not observed" if key[0] not in candidate_channels else change(old["Count"], new["Count"])
        event_rows.append((*key, old["Count"], new["Count"], old["First"], old["Last"],
                           new["First"], new["Last"], state))
        if state == "New" and key[0] not in extra:
            title = titles.get((key[0].lower(), key[2]), "")
            # Many providers share these logs, and the list does not say which one it describes.
            if title and key[0] in ("System", "Application"):
                title = f"Possibly: {title}"
            new_events.append((*key, title, new["Count"], new["First"], new["Last"], new["Computer"],
                               sources.get(new["Source"], ""), new["RecordID"]))
    new_events.sort(key=lambda row: not row[3])
    write_csv(run / "event-diff.csv", (
        "Channel", "Provider", "EventId", "BaselineCount", "CandidateCount",
        "BaselineFirstUtc", "BaselineLastUtc",
        "CandidateFirstUtc", "CandidateLastUtc", "Change",
    ), event_rows)
    write_csv(run / "rule-diff.csv", ("RuleID", "Channel", "EventID", "BaselineCount", "CandidateCount", "Change"), (
        (*key, before_rules[key], after_rules[key],
         change(before_rules[key], after_rules[key]) if same_rules else "Scanner or rules changed")
        for key in sorted(before_rules.keys() | after_rules.keys())
    ))
    write_csv(run / "findings.csv", (*FINDING_FIELDS, "SourcePath", "BaselineCount"), (
        (*[row[field] for field in FINDING_FIELDS],
         sources.get(row["SourceSHA256"], ""),
         before_rules[finding_key(row)] if same_rules else "")
        for row in candidate_findings
    ))
    new_values = [
        (kind, entry["Value"], entry["Count"], entry["First"], entry["Last"], entry["Computer"], entry["Details"],
         sources.get(entry["Source"], ""), entry["RecordID"], entry["Channel"], entry["EventID"], normalized)
        for (kind, normalized), entry in sorted(after_values.items())
        if kind not in skipped and (kind, comparable(kind, normalized)) not in before_values
    ]
    write_csv(run / "new-values.csv", (
        "Type", "Value", "Count", "FirstUtc", "LastUtc", "Computer", "Details", "SourcePath", "RecordID",
        "Channel", "EventID", "ComparedAs",
    ), new_values)
    write_json(run / "coverage.json", {
        "BaselineChannels": sorted(base_channels), "CandidateChannels": sorted(candidate_channels),
        "BaselineChannelsNotObserved": sorted(base_channels - candidate_channels),
        "BaselineCaptures": [
            {"Id": key, "Hosts": member.get("Hosts", []),
             **{name: member[name] for name in ("Sources", "EvtxDumpSHA256", "Hayabusa")}}
            for key, member in members.items()
        ],
        "CandidateHosts": candidate.get("Hosts", []), "CandidateSources": sources,
        "CandidateEvtxDumpSHA256": candidate["EvtxDumpSHA256"],
        "CandidateHayabusa": candidate["Hayabusa"],
    })
    if not same_rules:
        notes.append(
            "Hayabusa or its rules are not the same as for the baseline. "
            "A finding can be new because the rule is new.")
    known = lower = 0
    for row in candidate_findings:
        severe = level_rank(row["Level"]) < SHOWN_LEVELS
        known += severe and before_rules[finding_key(row)] > 0
        lower += not severe and not before_rules[finding_key(row)]
    if known:
        notes.append(
            f"{known} findings of level medium or higher are not shown, because the baseline has the same rule.")
    if lower:
        notes.append(f"{lower} new findings of level low or informational are only in findings.csv.")
    new_findings = [
        (group["First"]["Level"], group["First"]["RuleTitle"], group["Rows"], ", ".join(sorted(group["Hosts"])),
         group["First"]["Timestamp"], group["Last"], group["First"]["Details"][:500],
         sources.get(group["First"]["SourceSHA256"], ""), group["First"]["RecordID"])
        for group in group_findings(candidate_findings, before_rules)
    ]
    write_summary(run / "summary.html", (
        f"{candidate['InputPath']}, compared with a baseline from {len(members)} capture(s). Times are in UTC."
    ), notes, new_findings, new_events, [row[:9] for row in new_values])
    manifest["Status"] = "Completed"
    write_json(run / "run.json", manifest)
    print(f"New findings, medium or higher: {len(new_findings)} rules")
    for level, title, count, *_ in new_findings[:10]:
        print(f"  {level:<5} {count:>5}  {title}")
    print(f"New event types: {len(new_events)}")
    print(f"New programs, services, tasks and accounts: {len(new_values)}")
    print(f"Gaps and limits: {len(notes)}")
    return run


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", type=Path)
    commands = parser.add_subparsers(dest="action", required=True)
    for name in ("create", "compare"):
        command = commands.add_parser(name)
        command.add_argument("input", type=Path, nargs="+" if name == "create" else None)
        command.add_argument("--evtx-dump", type=Path, default=Path(r"C:\Tools\bin\evtx_dump.exe"))
        command.add_argument("--hayabusa", type=Path, default=Path(r"C:\Tools\hayabusa\hayabusa.exe"))
        command.add_argument("--rules", type=Path)
        if name == "compare":
            command.add_argument("--output-root", type=Path, default=Path.cwd())
    for name in ("promote", "add"):
        command = commands.add_parser(name)
        command.add_argument("candidate")
        command.add_argument("--against", required=True)
    commands.add_parser("history")
    publication = commands.add_parser("publish")
    publication.add_argument("destination", type=Path)
    publication.add_argument("--description", default="")
    commands.add_parser("list").add_argument("root", type=Path)
    args = parser.parse_args()
    if args.action == "list":
        list_baselines(args.root)
        return
    if not args.db:
        parser.error("--db is required")
    with contextlib.closing(sqlite3.connect(args.db, timeout=30)) as db, db:
        db.executescript(SCHEMA)
        db.execute("BEGIN IMMEDIATE")
        row = db.execute("SELECT capture FROM promotions ORDER BY sequence DESC LIMIT 1").fetchone()
        active = row[0] if row else None
        if args.action == "history":
            for identifier, time in db.execute("SELECT capture, time FROM promotions ORDER BY sequence DESC"):
                print(f"{identifier}  {time}  {len(load_members(db, identifier))} capture(s)")
        elif args.action == "create":
            if active:
                raise ValueError("This database already has a baseline. Use compare and promote to update it.")
            identifier = combine(db, dict(capture_inputs(db, args, directory) for directory in args.input))
            db.execute("INSERT INTO promotions (capture, time) VALUES (?, ?)", (identifier, now()))
            print(f"Baseline: {identifier}")
        elif not active:
            raise ValueError("Create a baseline first.")
        elif args.action == "publish":
            publish(db, active, args.destination, args.description)
            print(f"Published: {args.destination}")
        elif args.action in ("promote", "add"):
            if args.against != active:
                raise ValueError(f"The active baseline changed. Compare again against {active}.")
            if args.candidate != active:
                reviewed = db.execute(
                    "SELECT 1 FROM comparisons WHERE baseline = ? AND candidate = ?",
                    (active, args.candidate),
                ).fetchone()
                if not reviewed:
                    raise ValueError("Compare this candidate with the active baseline before promoting or adding it.")
                active = add_capture(db, active, args.candidate) if args.action == "add" else args.candidate
                db.execute("INSERT INTO promotions (capture, time) VALUES (?, ?)", (active, now()))
            print(f"Baseline: {active}")
        else:
            identifier, capture = capture_inputs(db, args, args.input)
            path = compare(db, active, identifier, capture, args.output_root, args.hayabusa.resolve())
            db.execute("INSERT OR IGNORE INTO comparisons VALUES (?, ?)", (active, identifier))
            print(f"Baseline: {active}\nCandidate: {identifier}\nComparison: {path}")


if __name__ == "__main__":
    # Rule titles can have characters that the console cannot show.
    if isinstance(sys.stdout, io.TextIOWrapper):
        sys.stdout.reconfigure(errors="replace")
    try:
        main()
    except (OSError, sqlite3.Error, ValueError, KeyError) as error:
        print(f"EVTX baseline: {error}", file=sys.stderr)
        sys.exit(1)
