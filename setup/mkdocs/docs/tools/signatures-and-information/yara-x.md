# yara-x

**Category:** Signatures and information

**Homepage:** <https://virustotal.github.io/yara-x/>

**Vendor:** VirusTotal

**License:** [BSD-3-Clause](https://github.com/VirusTotal/yara-x/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.yar`, `.yara`, `.exe`, `.dll`, `.bin`

**Tags:** yara, malware-analysis, detection, detection-rules

yara-x is a faster and more flexible version of YARA.

## Tips
Use yr compile to validate rules and save a compiled ruleset. Use yr scan for matching.

## Usage
yr scan rules.yar <file or dir>

## Sample Commands
- `yr.exe scan rules.yar sample.exe`
- `yr.exe scan -r rules.yar C:\case`
- `yr.exe check rules.yar`

## Right-click Actions

| Action | File types |
| --- | --- |
| YARA-X (validate and compile) | `.yar`, `.yara` |
