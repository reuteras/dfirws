# dissect

**Category:** Forensics

**Homepage:** <https://dissect.tools>

**Vendor:** fox-it

**License:** [AGPL-3.0-or-later](https://github.com/fox-it/dissect/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.dd`, `.raw`, `.tar`

**Tags:** forensics, incident-response, data-extraction

**Python:** 3.11

Dissect is Fox-IT's digital forensics and incident response framework for accessing and analysing artifacts from many disk, file system and file formats.

## Tips
The Dissect framework: target-query runs plugins against images (E01, VMDK, VHDX, tar, acquire collections) without mounting, target-shell browses the file system and target-dump exports records. Pipe records into rdump for CSV or JSON.

## Usage
target-query -f users <image>

## Sample Commands
- `target-info image.E01`
- `target-fs image.E01 ls /`
- `target-dump -f mft image.E01 -o output`
- `rdump records.rec --csv`
