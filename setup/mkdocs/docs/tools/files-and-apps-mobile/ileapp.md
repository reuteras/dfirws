# iLEAPP

**Category:** Files and apps / Mobile

**Homepage:** <https://github.com/abrignoni/iLEAPP>

**Vendor:** abrignoni

**License:** [MIT](https://github.com/abrignoni/iLEAPP/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.tar`, `.zip`

**Tags:** mobile-forensics, artifact-extraction

iLEAPP is a tool for parsing and analyzing iOS logs, events, and plists. It can be used to extract artifacts from iOS devices and analyze them in a structured way.

## Tips
Works on iTunes backups, full file system extractions and sysdiagnose archives. ileapp.exe opens the window when started without arguments (the iLEAPPGUI shortcut). It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Use --itunes_password for an encrypted iTunes backup, and pair with iShutdown for shutdown.log analysis.

## Usage
ileapp.exe -t fs -i <extraction folder> -o <output dir>

## Sample Commands
- `ileapp.exe -t zip -i ios.zip -o output`
- `ileapp.exe -t fs -i extracted -o output`

## Right-click Actions

| Action | File types |
| --- | --- |
| Mobile forensics → iLEAPP (iOS filesystem) | folders |
