"""Make a small Chromium profile with one visit, for test-context-menus.ps1."""

import sqlite3
import sys
from pathlib import Path

SCHEMA = """
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
CREATE TABLE urls(id INTEGER PRIMARY KEY, url TEXT, title TEXT, visit_count INTEGER,
    typed_count INTEGER, last_visit_time INTEGER, hidden INTEGER);
CREATE TABLE visits(id INTEGER PRIMARY KEY, url INTEGER, visit_time INTEGER, from_visit INTEGER,
    transition INTEGER, segment_id INTEGER, visit_duration INTEGER);
CREATE TABLE visit_source(id INTEGER PRIMARY KEY, source INTEGER);
INSERT INTO meta VALUES('version', '70');
"""
# 2026-01-01 00:00:00 UTC in microseconds since 1601-01-01.
VISIT_TIME = 13411699200000000

history = Path(sys.argv[1]) / "History"
history.unlink(missing_ok=True)
connection = sqlite3.connect(history)
connection.executescript(SCHEMA)
connection.execute(
    "INSERT INTO urls VALUES(1, 'https://example.test/sample', 'DFIRWS sample', 1, 1, ?, 0)", (VISIT_TIME,)
)
connection.execute("INSERT INTO visits VALUES(1, 1, ?, 0, 805306369, 0, 0)", (VISIT_TIME,))
connection.commit()
connection.close()
