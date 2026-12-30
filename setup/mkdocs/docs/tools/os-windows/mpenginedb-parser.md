# mpenginedb_parser

**Category:** OS / Windows

**Homepage:** <https://github.com/Protokol-7/mpenginedb_parser>

**Vendor:** Protokol-7

**License:** [MIT](https://github.com/Protokol-7/mpenginedb_parser/blob/main/LICENSE)

**Source:** Git

**Profiles:** Full, Basic

**File Extensions:** `.db`

**Tags:** forensics, windows, sqlite, decryption, timeline

**Python:** 3.11

Forensic parser for Microsoft Defender's MpEngineDb (mpenginedb.db). The database is SQLite with every page RC4 encrypted, so normal SQLite tools can't open it. The parser decrypts it, replays the WAL, carves deleted rows and writes a timeline. The project is new (first commits in November 2026).

## Tips
Collect mpenginedb.db together with its -wal file from C:\ProgramData\Microsoft\Windows Defender\Scans, or the newest changes are missing. Write the output folder to Desktop\readwrite. Python standard library only. defender-detectionhistory-parser covers a different Defender artifact.

## Usage
python C:\git\mpenginedb_parser\mpenginedb_parser.py -f <mpenginedb.db or folder> -o <output folder>

## Sample Commands
- `python C:\git\mpenginedb_parser\mpenginedb_parser.py -f mpenginedb.db -o output`

## Right-click Actions

| Action | File types |
| --- | --- |
| Windows artifacts → Defender (folder containing mpenginedb.db) | folders |
| Defender (parse mpenginedb.db) | `.db` |
