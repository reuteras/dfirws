# oletools

**Category:** Files and apps

**Homepage:** <https://github.com/decalage2/oletools>

**Vendor:** decalage2

**License:** [BSD](https://github.com/decalage2/oletools/blob/master/LICENSE.md)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.doc`, `.docx`, `.xls`, `.xlsx`, `.ppt`, `.pptx`, `.rtf`, `.docm`, `.dot`, `.dotm`, `.dotx`, `.xlsm`, `.xlt`, `.xltm`, `.xltx`, `.pptm`, `.pot`, `.potm`, `.potx`, `.ppsx`, `.ppsm`, `.pps`, `.vbs`

**Tags:** office, malware-analysis, vba

**Python:** 3.11

Python tools to analyze security characteristics of MS Office and OLE files (also called Structured Storage, Compound File Binary Format or Compound Document File Format), for Malware Analysis and Incident Response #DFIR.

## Tips
oleid triages, olevba extracts and deobfuscates VBA (--deobf for obfuscated macros), mraptor flags auto exec macros, msodde finds DDE links, rtfobj extracts objects from RTF and oleobj extracts embedded objects.

## Usage
olevba <file> ; oleid <file> ; mraptor <file>

## Sample Commands
- `oleid document.doc`
- `olevba document.docm`
- `olevba --deobf --reveal document.docm`
- `mraptor document.docm`
- `rtfobj document.rtf`

## Right-click Actions

| Action | File types |
| --- | --- |
| olevba | `.vbs`, `.doc`, `.docm`, `.docx`, `.dot`, `.dotm`, `.dotx`, `.xls`, `.xlsm`, `.xlsx`, `.xlt`, `.xltm`, `.xltx`, `.ppt`, `.pptm`, `.pptx`, `.pot`, `.potm`, `.potx`, `.ppsx`, `.ppsm`, `.pps` |
| View → ezhexviewer | all files |
| rtfobj | `.rtf` |
| mraptor | `.doc`, `.docm`, `.docx`, `.dot`, `.dotm`, `.dotx`, `.xls`, `.xlsm`, `.xlsx`, `.xlt`, `.xltm`, `.xltx`, `.ppt`, `.pptm`, `.pptx`, `.pot`, `.potm`, `.potx`, `.ppsx`, `.ppsm`, `.pps` |
| oleid | `.doc`, `.docm`, `.docx`, `.dot`, `.dotm`, `.dotx`, `.xls`, `.xlsm`, `.xlsx`, `.xlt`, `.xltm`, `.xltx`, `.ppt`, `.pptm`, `.pptx`, `.pot`, `.potm`, `.potx`, `.ppsx`, `.ppsm`, `.pps` |
