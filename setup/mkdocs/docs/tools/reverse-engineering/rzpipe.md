# rzpipe

**Category:** Reverse Engineering

**Homepage:** <https://rizin.re>

**Vendor:** rizinorg

**License:** [MIT](https://pypi.org/project/rzpipe/)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.elf`, `.bin`

**Tags:** reverse-engineering, scripting, library

**Python:** 3.11

rzpipe scripts the rizin reverse engineering framework from Python.

## Tips
Script Rizin (the engine behind Cutter) from Python with r.cmd('aaa'). r2pipe works the same for radare2.

## Usage
import rzpipe; r = rzpipe.open('file.exe')
