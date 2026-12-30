# dfir_ntfs

**Category:** Files and apps / Disk

**Homepage:** <https://github.com/msuhanov/dfir_ntfs>

**Vendor:** msuhanov

**License:** [GPL-3.0](https://github.com/msuhanov/dfir_ntfs/blob/master/License)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.mft`, `.dd`, `.raw`, `.img`

**Tags:** ntfs, filesystem, forensics, disk-forensics

**Python:** 3.13

An NTFS/FAT parser for digital forensics & incident response.

## Tips
Parses NTFS (MFT, USN journal, LogFile) and FAT structures including deleted entries and can decrypt BitLocker volumes with a key. fat_parser.py handles FAT12/16/32 images.

## Usage
ntfs_parser.py --mft <MFT file> out.csv

## Sample Commands
- `ntfs_parser.py --mft MFT mft.csv`

## Right-click Actions

| Action | File types |
| --- | --- |
| dfir_ntfs (MFT to CSV) | `.mft` |
