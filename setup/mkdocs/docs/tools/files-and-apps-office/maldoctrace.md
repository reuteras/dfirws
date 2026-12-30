# MaldocTrace

**Category:** Files and apps / Office

**Homepage:** <https://github.com/debugactiveprocess/MaldocTrace>

**Vendor:** debugactiveprocess

**License:** [Apache License 2.0](https://github.com/debugactiveprocess/MaldocTrace/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.doc`, `.docm`, `.docx`, `.xls`, `.xlsm`, `.xlsb`, `.xlsx`, `.ppt`, `.pptm`, `.pptx`, `.rtf`, `.one`, `.eml`, `.msg`, `.dot`, `.dotm`, `.dotx`, `.xlt`, `.xltm`, `.xltx`, `.pot`, `.potm`, `.potx`, `.ppsx`, `.ppsm`, `.pps`

**Tags:** office, vba, malware-analysis, emulation, static-analysis, ioc

MaldocTrace analyzes malicious Office documents without running them. It emulates VBA and Excel 4.0 macros, rebuilds stomped macros from p-code, detects Equation Editor and CVE-2017-0199 exploits and triages RTF, OneNote, emails and archives into a verdict and IOCs.

## Tips
Archives are read in memory with the passwords infected, malware and virus. For the dfirws samples add --password dfirwsTesting. Use --format json for the full report, --dump-payloads <dir> to save decoded payloads and analyze <dir> --recursive --format jsonl for a folder.

## Usage
maldocTrace analyze <file> [--format json|text|jsonl] [--password PW] [--dump-payloads DIR]

## Sample Commands
- `maldocTrace analyze C:\git\dfirws-sample-files\DOCM\IcedID\2c60ce4900f8a5f108c58fc05a7705c27a62eed29e1fc230df86d652ef0b45ac.zip --password dfirwsTesting`

## Right-click Actions

| Action | File types |
| --- | --- |
| maldocTrace (analyze) | `.doc`, `.docm`, `.docx`, `.dot`, `.dotm`, `.dotx`, `.xls`, `.xlsb`, `.xlsm`, `.xlsx`, `.xlt`, `.xltm`, `.xltx`, `.ppt`, `.pptm`, `.pptx`, `.pot`, `.potm`, `.potx`, `.ppsx`, `.ppsm`, `.pps`, `.rtf`, `.one`, `.eml`, `.msg` |
