# LAVA

**Category:** Forensics

**Homepage:** <https://leapps.org>

**Vendor:** LEAPPs

**License:** [Freeware EULA](https://github.com/leapps-org/LAVA-releases/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.lava`

**Tags:** forensics, mobile-forensics, timeline, viewer, gui

**Install in the sandbox:** `dfirws-install.ps1 -Lava`

LAVA (LEAPP Artifact Viewer App) opens the _lava_data.lava file that ALEAPP, iLEAPP, RLEAPP, VLEAPP, DLEAPP and GLEAPP write next to their HTML report. It adds case-wide timelines, filtering, tagging and exports across one or more reports.

## Tips
Install on demand with dfirws-install.ps1 -Lava. Run a LEAPP first with the report in Desktop\readwrite, then open the _lava_data.lava file from the report folder. Batch LEAPP links the .lava file of every report from its master index.html.

## Usage
dfirws-install.ps1 -Lava
