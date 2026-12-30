# Kanvas

**Category:** IR

**Homepage:** <https://github.com/WithSecureLabs/Kanvas>

**Vendor:** WithSecureLabs

**License:** [GPL-3.0](https://github.com/WithSecureLabs/Kanvas/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.xlsx`

**Tags:** incident-response, timeline, visualization, mitre-attack, gui

**Python:** 3.11

**Install in the sandbox:** `dfirws-install.ps1 -Kanvas`

Kanvas is a case management tool for incident response that keeps the case in a spreadsheet and draws timelines and lateral movement from it.

## Tips
Installed on demand, and not included in the Basic profile. Start from the included sod.xlsx, since the column names must match, and save the case in Desktop\readwrite. Lookups of IP addresses, domains and hashes need API keys and the network sandbox.

## Usage
dfirws-install.ps1 -Kanvas, then start Kanvas from the desktop shortcut.
