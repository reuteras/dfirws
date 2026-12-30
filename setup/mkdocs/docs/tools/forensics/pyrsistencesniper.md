# PyrsistenceSniper

**Category:** Forensics

**Homepage:** <https://github.com/Hexastrike/PyrsistenceSniper>

**Vendor:** Hexastrike

**License:** [MIT License](https://github.com/Hexastrike/PyrsistenceSniper/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**Tags:** malware-analysis, forensics, ioc, data-extraction, enrichment

**Python:** 3.11

Point it at a KAPE dump, a Velociraptor collection, or a mounted disk image and get offline Windows persistence detection in seconds. No live system access, no admin privileges, no PowerShell. Runs on Windows, Linux, and macOS because investigators don't always get to pick their workstation.

## Tips
Point it at a KAPE or Velociraptor collection or a mounted image and review the persistence techniques it reports (run keys, services, scheduled tasks, WMI subscriptions and more). Output can be written as CSV or JSON for the timeline.

## Usage
pyrsistencesniper -h

## Sample Commands
- `pyrsistencesniper --list-checks`
- `pyrsistencesniper E:\ --format csv --output persistence.csv`
