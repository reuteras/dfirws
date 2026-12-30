# PatchaPalooza

**Category:** Signatures and information

**Homepage:** <https://github.com/reuteras/PatchaPalooza>

**Vendor:** reuteras

**License:** [No license (the README allows any use)](https://github.com/reuteras/PatchaPalooza)

**Source:** Git

**Profiles:** Full, Basic

**Tags:** vulnerability, windows, binary-diffing

A comprehensive tool that provides an insightful analysis of Microsoft's monthly security updates.

## Tips
Analyses Microsoft security updates by month or CVE. Works offline against the data in C:\git\MSRC, or fetches live data when run in the network sandbox.

## Usage
python C:\git\PatchaPalooza\PatchaPalooza.py --help

## Sample Commands
- `cd C:\git\PatchaPalooza; python PatchaPalooza.py --month Nov --year 2026`
- `cd C:\git\PatchaPalooza; python PatchaPalooza.py --detail CVE-2026-0001`
