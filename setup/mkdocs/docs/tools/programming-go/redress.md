# redress

**Category:** Programming / Go

**Homepage:** <https://github.com/goretk/redress>

**Vendor:** goretk

**License:** [AGPL-3.0](https://github.com/goretk/redress/blob/develop/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.elf`

**Tags:** reverse-engineering, golang

Redress - A tool for analyzing stripped Go binaries.

## Tips
Recovers package, type and source file information from stripped Go binaries. Use 'Redress.exe packages' and 'Redress.exe types' when Ghidra shows no symbols; GoReSym is the alternative.

## Usage
Redress.exe info <go binary>

## Sample Commands
- `Redress.exe info sample.exe`
- `Redress.exe packages --std sample.exe`
- `Redress.exe source sample.exe`

## Right-click Actions

| Action | File types |
| --- | --- |
| Code and behavior → redress (summary) | `.exe`, `.elf` |
