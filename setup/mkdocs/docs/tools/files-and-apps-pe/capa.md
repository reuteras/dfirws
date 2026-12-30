# capa

**Category:** Files and apps / PE

**Homepage:** <https://mandiant.github.io/capa/>

**Vendor:** mandiant

**License:** [Apache-2.0](https://github.com/mandiant/capa/blob/master/LICENSE.txt)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`

**Tags:** malware-analysis, pe-analysis, reverse-engineering, mitre-attack

capa rules for identifying capabilities in binaries.

## Tips
Identifies capabilities mapped to ATT&CK and MBC in PE, ELF, .NET, shellcode and sandbox reports. Use -vv for evidence, -j for JSON and the capa Explorer extension in Ghidra to navigate to the matches.

## Usage
capa.exe <file>

## Sample Commands
- `capa.exe sample.exe`
- `capa.exe -v sample.exe`
- `capa.exe -j sample.exe > capa.json`

## Right-click Actions

| Action | File types |
| --- | --- |
| Binary analysis → capa | all files |
