# binlex

**Category:** Files and apps

**Homepage:** <https://github.com/c3rb3ru5d3d53c/binlex>

**Vendor:** c3rb3ru5d3d53c

**License:** [MIT](https://github.com/c3rb3ru5d3d53c/binlex/blob/master/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.elf`, `.bin`

**Tags:** malware-analysis, binary-analysis, binary-diffing

binlex is a binary genetic traits lexer for malware analysis. Version 2 also installs the helpers blelfsym, blhash, blimage, blmachosym, blpdb, blrizin and blyara.

## Tips
Extracts genetic traits (byte and instruction patterns) from PE and ELF code for similarity analysis. Compare traits between samples to cluster a malware family or write YARA rules.

## Usage
binlex -i <file> -o traits.json

## Sample Commands
- `binlex.exe -i sample.exe -o traits.json`

## Right-click Actions

| Action | File types |
| --- | --- |
| Details → binlex (code traits to readwrite) | `.exe`, `.dll`, `.elf` |
