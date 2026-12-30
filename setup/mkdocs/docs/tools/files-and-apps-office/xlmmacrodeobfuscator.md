# XLMMacroDeobfuscator

**Category:** Files and apps / Office

**Homepage:** <https://github.com/DissectMalware/XLMMacroDeobfuscator>

**Vendor:** DissectMalware

**License:** [Apache-2.0](https://github.com/DissectMalware/XLMMacroDeobfuscator/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.xls`, `.xlsm`, `.xlsb`

**Tags:** office, vba, deobfuscation, malware-analysis

**Python:** 3.11

XLMMacroDeobfuscator emulates and deobfuscates malicious Excel 4.0 (XLM) macros in XLS, XLSM and XLSB files.

## Tips
Emulates Excel 4.0 (XLM) macros to reveal the hidden commands. --no-ms-excel forces the internal emulator and -x extracts the macros only.

## Usage
xlmdeobfuscator -f <file.xls>

## Sample Commands
- `xlmdeobfuscator -f document.xls`
- `xlmdeobfuscator -f document.xls --export-json macros.json`

## Right-click Actions

| Action | File types |
| --- | --- |
| XLM (inspect Excel 4 macros) | `.xls`, `.xlsm`, `.xlsb` |
