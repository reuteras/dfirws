# INDXRipper

**Category:** Files and apps / Disk

**Homepage:** <https://github.com/harelsegev/INDXRipper>

**Vendor:** harelsegev

**License:** [MIT](https://github.com/harelsegev/INDXRipper/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.dd`, `.raw`, `.img`, `.001`

**Tags:** ntfs, filesystem, forensics, metadata

Carve file metadata from NTFS index ($I30) attributes

## Tips
Select an NTFS partition image. For a whole disk use the CLI and supply the partition offset with -o.

## Usage
INDXRipper.exe ntfs.001 output.csv

## Sample Commands
- `INDXRipper.exe image.dd output.csv`
- `INDXRipper.exe -o 2048 -f bodyfile image.dd output.bodyfile`

## Right-click Actions

| Action | File types |
| --- | --- |
| INDXRipper (NTFS partition to CSV) | `.dd`, `.raw`, `.img`, `.001` |
