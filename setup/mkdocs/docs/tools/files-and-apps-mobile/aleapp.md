# aLEAPP

**Category:** Files and apps / Mobile

**Homepage:** <https://github.com/abrignoni/ALEAPP>

**Vendor:** abrignoni

**License:** [MIT](https://github.com/abrignoni/ALEAPP/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.tar`, `.zip`

**Tags:** mobile-forensics, android, artifact-extraction

ALEAPP is a tool for parsing and analyzing Android logs, events, and protobuf files. It can be used to extract artifacts from Android devices and analyze them in a structured way.

## Tips
Accepts tar, zip or extracted folders from Android devices. aleapp.exe opens the window when started without arguments (the aleappGUI shortcut); reports are HTML under the output folder. It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Artifact support changes fast, so keep it updated.

## Usage
aleapp.exe -t fs -i <extraction folder> -o <output dir>

## Sample Commands
- `aleapp.exe -t zip -i android.zip -o output`
- `aleapp.exe -t fs -i extracted -o output`

## Right-click Actions

| Action | File types |
| --- | --- |
| Mobile forensics → aLEAPP (Android filesystem) | folders |
