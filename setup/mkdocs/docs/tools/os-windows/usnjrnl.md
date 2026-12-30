# usnjrnl

**Category:** OS / Windows

**Homepage:** <https://www.github.com/janstarke/usnjrnl>

**Vendor:** janstarke

**License:** [GPL-3.0](https://github.com/janstarke/usnjrnl/blob/master/LICENSE)

**Source:** Cargo

**Profiles:** Full, Basic

**File Extensions:** `.bin`

**Tags:** filesystem, forensics, ntfs, windows

**Needs:** msys2

**Install in the sandbox:** `dfirws-install.ps1 -Rust`

The usnjrnl tool is a command-line utility for parsing Windows UsnJrnl files. It allows you to extract and analyze information from the USN Journal, which is a feature of the NTFS file system that tracks changes to files and directories. This tool can be useful for forensic investigations and understanding file system activity.

## Tips
Export the J stream of the UsnJrnl from the image first (icat from Sleuthkit or MFTECmd can do it). The output includes the reason flags; filter on FILE_CREATE and RENAME_NEW_NAME to spot tool staging and cleanup.

## Usage
usnjrnl_dump <UsnJrnl J stream> > usn.jsonl

## Sample Commands
- `usnjrnl_dump.exe UsnJrnl-J.bin > usn.txt`

## Right-click Actions

| Action | File types |
| --- | --- |
| usnjrnl (J stream to CSV) | `.bin` |
