# upx

**Category:** Utilities

**Homepage:** <https://upx.github.io>

**Vendor:** upx

**License:** [GPL-2.0-or-later with the UPX exception](https://github.com/upx/upx/blob/devel/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.elf`

**Tags:** packer-detection, pe-analysis, compression

UPX is a free, portable, extendable, high-performance executable packer.

## Tips
Unpacks UPX packed samples. If it fails the sample uses a modified UPX header; fix the header in PE-bear or dump the unpacked image from memory instead.

## Usage
upx -d packed.exe -o unpacked.exe

## Sample Commands
- `upx -l packed.exe`
- `upx -t packed.exe`
- `upx -d packed.exe -o unpacked.exe`

## Right-click Actions

| Action | File types |
| --- | --- |
| Extract → upx (unpack to readwrite) | `.exe`, `.dll`, `.elf` |
| Details → upx (list packing) | `.exe`, `.dll`, `.elf` |
