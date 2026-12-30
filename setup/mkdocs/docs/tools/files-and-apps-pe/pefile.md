# pefile

**Category:** Files and apps / PE

**Homepage:** <https://github.com/erocarrera/pefile>

**Vendor:** erocarrera

**License:** [MIT](https://github.com/erocarrera/pefile/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.sys`

**Tags:** pe-analysis, reverse-engineering, library

**Python:** 3.11

pefile parses and edits Portable Executable (PE) files from Python and is used by many malware analysis tools.

## Tips
Parse PE headers, imports, exports and resources in Python. pe.dump_info() prints everything; pe.get_imphash() gives the import hash. The peutils module that comes with pefile matches PEiD style packer signatures (peutils.SignatureDatabase).

## Usage
import pefile; pe = pefile.PE('file.exe')
