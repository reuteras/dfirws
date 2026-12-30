# machofile

**Category:** Reverse Engineering

**Homepage:** <https://github.com/pstirparo/machofile>

**Vendor:** pstirparo

**License:** [MIT](https://github.com/pstirparo/machofile/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.macho`, `.dylib`

**Tags:** macos, binary-analysis, reverse-engineering

**Python:** 3.11

machofile is a pure Python module to parse Mach-O binaries, with a CLI for headers, load commands, segments, dylibs, symbols, signatures and similarity hashes.

## Tips
Use -a for everything or pick sections such as -d (dylibs), -i (imports) and -e (exports). -j gives JSON output for scripting.

## Usage
machofile.py -a -f <file>

## Sample Commands
- `machofile.py -a -f sample.macho`

## Right-click Actions

| Action | File types |
| --- | --- |
| machofile.py -a | `.macho`, `.dylib` |
