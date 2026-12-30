# Flare-Floss

**Category:** Utilities

**Homepage:** <https://github.com/mandiant/flare-floss>

**Vendor:** mandiant

**License:** [Apache-2.0](https://github.com/mandiant/flare-floss/blob/master/LICENSE.txt)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.bin`, `.scr`, `.ocx`, `.cpl`, `.com`

**Tags:** malware-analysis, string-extraction, deobfuscation

Flare-Floss is a tool for extracting strings from malware samples.

## Tips
Extracts static, stack, tight and decoded strings from malware. Use --only decoded to focus on obfuscated strings, -j for JSON and --no static to skip plain strings.

## Usage
floss.exe <file>

## Sample Commands
- `floss.exe sample.exe`
- `floss.exe --no static -- sample.exe`
- `floss.exe -j sample.exe > floss.json`

## Right-click Actions

| Action | File types |
| --- | --- |
| Extract → FLOSS (strings, saved to readwrite) | `.exe`, `.scr`, `.ocx`, `.cpl`, `.com`, `.dll` |
