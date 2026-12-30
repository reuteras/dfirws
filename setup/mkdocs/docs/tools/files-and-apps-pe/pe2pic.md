# pe2pic

**Category:** Files and apps / PE

**Homepage:** <https://github.com/hasherezade/pe2pic>

**Vendor:** hasherezade

**License:** [No license stated](https://github.com/hasherezade/pe2pic)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`

**Tags:** pe-analysis, visualization, static-analysis, cli

**Python:** 3.11

pe2pic draws a PE file as a picture, where the colors show the sections and the bytes.

## Tips
Large areas of noise are often packed or encrypted data. --double shows the sections next to the bytes. The picture is also opened, and saved when the viewer is closed. The file is not run.

## Usage
pe2pic.ps1 --infile <file> --outfile <picture.png>

## Sample Commands
- `pe2pic.ps1 --double --infile sample.exe --outfile sample.png`
