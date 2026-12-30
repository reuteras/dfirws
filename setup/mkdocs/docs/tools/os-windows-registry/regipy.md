# regipy

**Category:** OS / Windows / Registry

**Homepage:** <https://github.com/mkorman90/regipy/>

**Vendor:** mkorman90

**License:** [MIT](https://github.com/mkorman90/regipy/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.reg`, `.dat`, `.hiv`, `.hve`

**Tags:** registry, windows, forensics

**Python:** 3.11

Regipy is a python library for parsing offline registry hives.

## Tips
Parses offline registry hives. regipy-plugins-run executes all plugins (run keys, services, user assist, shellbags and more), regipy-dump exports a hive, regipy-diff compares two hives, and --transaction-logs applies dirty LOG files first.

## Usage
regipy-plugins-run <hive> -o out.json

## Sample Commands
- `regipy-parse-header SYSTEM`
- `regipy-plugins-run SYSTEM -o system.json`
- `regipy-dump SYSTEM -o system.jsonl`
- `regipy-diff NTUSER-1.DAT NTUSER-2.DAT -o diff.csv`

## Right-click Actions

| Action | File types |
| --- | --- |
| regipy (hive plugins to JSON) | `.dat`, `.hiv`, `.hve` |
