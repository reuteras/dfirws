# shellconv

**Category:** Files and apps / PE

**Homepage:** <https://github.com/hasherezade/shellconv>

**Vendor:** hasherezade

**License:** [GPL](https://github.com/hasherezade/shellconv/blob/master/shellconv.py)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.txt`

**Tags:** disassembler, malware-analysis, reverse-engineering, cli

**Needs:** msys2

**Python:** 3.11

shellconv disassembles shellcode that is written as text, such as \x90\x31\xc0 in an exploit or script. It uses objdump.

## Tips
Reads \x escaped bytes from a text file, not a binary file. The default is 32-bit x86, use --arch i386:x86-64 for 64-bit code. The bytes are also saved as a binary file (out.tmp, or --outfile) that other tools such as speakeasy and rizin can open.

## Usage
shellconv.py --infile <text file> --outfile shellcode.bin

## Sample Commands
- `shellconv.py --infile shellcode.txt --arch i386:x86-64 --outfile shellcode.bin`
