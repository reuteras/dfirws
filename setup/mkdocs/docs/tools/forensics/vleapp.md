# VLEAPP

**Category:** Forensics

**Homepage:** <https://github.com/abrignoni/VLEAPP>

**Vendor:** abrignoni

**License:** [MIT](https://github.com/abrignoni/VLEAPP/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**Tags:** forensics, artifact-extraction, parsing

VLEAPP parses vehicle infotainment and telematics extractions into a browsable HTML report and a LAVA file.

## Tips
Accepts folders, zip and tar extractions from vehicle systems and write the report to Desktop\readwrite. vleapp.exe opens the window when started without arguments (the VLEAPP (GUI) shortcut). It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Batch LEAPP can run it over a folder of inputs.

## Usage
vleapp.exe -t <fs|zip|tar|file> -i <input> -o <output dir>

## Sample Commands
- `vleapp.exe -t zip -i vehicle.zip -o output`
