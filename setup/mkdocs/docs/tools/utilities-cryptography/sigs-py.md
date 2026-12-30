# sigs.py

**Category:** Utilities / Cryptography

**Homepage:** <https://github.com/clausing/scripts>

**Vendor:** Jim Clausing

**License:** [BSD-3-Clause](https://github.com/clausing/scripts/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**Tags:** hashing, file-analysis, cli

**Python:** 3.11

sigs.py calculates MD5, SHA1, SHA256, SHA512 and SHA3 hashes of files, and checks files against a list of hashes.

## Tips
All common hashes are calculated by default. Use -r for folders, -p for pipe separated output and -c to check a saved list. The SHA512 value is Base64, not hex.

## Usage
sigs.py [-r] <files or folders>

## Sample Commands
- `sigs.py sample.exe`
- `sigs.py -r -p evidence`
