# DLEAPP

**Category:** Forensics

**Homepage:** <https://github.com/abrignoni/DLEAPP>

**Vendor:** abrignoni

**License:** [MIT](https://github.com/abrignoni/DLEAPP/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**Tags:** forensics, artifact-extraction, browser-forensics

DLEAPP triages desktop application artifacts, mainly Electron and Chromium based applications, into a browsable HTML report and a LAVA file.

## Tips
Point it at a collected user profile or application folder and write the report to Desktop\readwrite. dleapp.exe opens the window when started without arguments (the DLEAPP (GUI) shortcut). It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Batch LEAPP can run it over a folder of inputs.

## Usage
dleapp.exe -t <fs|zip|tar|file> -i <input> -o <output dir>

## Sample Commands
- `dleapp.exe -t zip -i collection.zip -o output`
