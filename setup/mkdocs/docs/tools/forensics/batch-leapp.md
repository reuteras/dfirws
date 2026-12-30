# Batch LEAPP

**Category:** Forensics

**Homepage:** <https://github.com/abrignoni/batch-leapp>

**Vendor:** abrignoni

**License:** [MIT](https://github.com/abrignoni/batch-leapp/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**Tags:** forensics, mobile-forensics, automation, triage

Batch LEAPP finds every extraction archive and disk image under a folder and runs ALEAPP, iLEAPP, RLEAPP, VLEAPP or DLEAPP on each one. It writes one report folder per input, a SHA-256 manifest and a master index.html that links all reports.

## Tips
Point the LEAPP tool field at C:\Tools\bin\aleapp.exe, ileapp.exe, rleapp.exe, vleapp.exe or dleapp.exe and the output folder at Desktop\readwrite. It refuses tools with gui in the name. Use --dry-run to see the commands first and -j to run several inputs in parallel.

## Usage
batch-leapp.exe <input dir> <output dir> --leapp C:\Tools\bin\ileapp.exe

## Sample Commands
- `C:\Tools\batch-leapp\batch-leapp.exe extractions output --leapp C:\Tools\bin\ileapp.exe`
