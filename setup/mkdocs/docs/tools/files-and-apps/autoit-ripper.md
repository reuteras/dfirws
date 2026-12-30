# autoit-ripper

**Category:** Files and apps

**Homepage:** <https://github.com/nazywam/AutoIt-Ripper>

**Vendor:** nazywam

**License:** [MIT](https://github.com/nazywam/AutoIt-Ripper/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.exe`

**Tags:** malware-analysis, scripting, deobfuscation

**Python:** 3.13

Extract AutoIt scripts embedded in PE binaries.

## Tips
Extracts the AutoIt script and bundled resources from compiled AutoIt executables. The script is written as a .au3 text file which can then be read or deobfuscated.

## Usage
autoit-ripper <compiled.exe> <output dir>

## Sample Commands
- `autoit-ripper sample.exe output`

## Right-click Actions

| Action | File types |
| --- | --- |
| Extract → autoit-ripper (AutoIt script to readwrite) | `.exe` |
