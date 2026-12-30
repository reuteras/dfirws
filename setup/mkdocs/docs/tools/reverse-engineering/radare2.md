# Radare2

**Category:** Reverse Engineering

**Homepage:** <https://www.radare.org>

**Vendor:** radareorg

**License:** [LGPL-3.0](https://github.com/radareorg/radare2/blob/master/COPYING.md)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.elf`, `.bin`, `.so`, `.mach-o`

**Tags:** reverse-engineering, disassembler, debugging

UNIX-like reverse engineering framework and command-line toolset

## Tips
Type ? for help. Common commands: aaa (analyse), afl (list functions), pdf @ main (disassemble), s (seek), V (visual mode), pdc (pseudo code), iz (strings).

## Usage
radare2 -A <file>

## Sample Commands
- `radare2 -A sample.exe`
- `rabin2 -I sample.exe`
- `rabin2 -zz sample.exe`

## Right-click Actions

| Action | File types |
| --- | --- |
| Open in → radare2 (analyze and open shell) | `.exe`, `.dll`, `.elf`, `.so` |
