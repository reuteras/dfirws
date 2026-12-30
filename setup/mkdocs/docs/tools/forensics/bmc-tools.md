# bmc-tools

**Category:** Forensics

**Homepage:** <https://github.com/ANSSI-FR/bmc-tools>

**Vendor:** ANSSI-FR

**License:** [CECILL-2.1 License](https://github.com/ANSSI-FR/bmc-tools/blob/master/LICENCE.txt)

**Source:** Git

**Profiles:** Full, Basic

**Tags:** forensics, network, windows

**Python:** 3.11

RDP Bitmap Cache parser

## Tips
Parse RDP bitmap cache files from Users\<user>\AppData\Local\Microsoft\Terminal Server Client\Cache. The -b option writes a collage; feed the individual tiles into RdpCacheStitcher to reconstruct what was seen on screen.

## Usage
bmc-tools.py -s <bcache or cache file or folder> -d <output dir> -b

## Sample Commands
- `bmc-tools.py -s Cache0000.bin -d output -b`
