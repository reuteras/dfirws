# QELP

**Category:** Forensics

**Homepage:** <https://github.com/strozfriedberg/QELP>

**Vendor:** Stroz Friedberg

**License:** [Apache-2.0](https://github.com/strozfriedberg/QELP/blob/v1.0.3/LICENSE.txt)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.zip`, `.tar`, `.gz`, `.tgz`

**Tags:** forensics, log-analysis

Extracts collected VMware ESXi logs and produces per-log CSVs and a timeline.

## Tips
Give it a directory of collected ESXi bundles and a separate writable output directory. Set -l to put the run log in the case directory.

## Usage
QELP.exe <input folder> <output folder> -l <log file>

## Sample Commands
- `QELP.exe input output`
