# RLEAPP

**Category:** Forensics

**Homepage:** <https://github.com/abrignoni/RLEAPP>

**Vendor:** abrignoni

**License:** [MIT](https://github.com/abrignoni/RLEAPP/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**Tags:** forensics, artifact-extraction, parsing

RLEAPP parses returns from service providers, such as the data that Google, Meta, Apple, Snapchat and others hand over for a legal request, into a browsable HTML report and a LAVA file.

## Tips
Point it at the folder or zip received from the provider and write the report to Desktop\readwrite. rleapp.exe opens the window when started without arguments (the RLEAPP (GUI) shortcut). It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Batch LEAPP can run it over a folder of inputs.

## Usage
rleapp.exe -t <fs|zip|tar|file> -i <input> -o <output dir>

## Sample Commands
- `rleapp.exe -t zip -i return.zip -o output`
