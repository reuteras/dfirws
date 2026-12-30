# acquire

**Category:** Forensics

**Homepage:** <https://dissect.tools>

**Vendor:** fox-it

**License:** [AGPL-3.0-or-later](https://github.com/fox-it/acquire/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.tar`

**Tags:** forensics, incident-response, acquisition, disk-forensics

**Python:** 3.11

acquire from Fox-IT collects forensic artifacts from disk images or a live system into a lightweight container for later analysis with dissect.

## Tips
Dissect's collector: 'acquire -p full' collects artifacts from a live host or 'acquire <image>' from an image into a tar file. acquire-decrypt opens encrypted collections.

## Usage
acquire --help

## Sample Commands
- `acquire --help`
- `acquire E:\image.E01 -p full -o C:\Users\WDAGUtilityAccount\Desktop\readwrite`
