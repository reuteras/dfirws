# box-js

**Category:** Files and apps / JavaScript

**Homepage:** <https://github.com/CapacitorSet/box-js#readme>

**Vendor:** CapacitorSet

**License:** [MIT](https://github.com/CapacitorSet/box-js/blob/master/LICENSE)

**Source:** npm

**Profiles:** Full, Basic

**File Extensions:** `.js`

**Tags:** malware-analysis, javascript, dynamic-analysis, deobfuscation

**Needs:** nodejs

**Install in the sandbox:** `dfirws-install.ps1 -Node`

A tool for studying JavaScript malware.

## Tips
Emulates JScript and WScript malware and logs dropped files, URLs, shell commands and ActiveX use. Use --loglevel debug when a sample exits early, --no-kill to continue past errors and --timeout to give long sleeps a chance.

## Usage
box-js <sample.js> --prepended-code default --output-dir <dir>

## Sample Commands
- `box-js sample.js --output-dir output`
- `box-js sample.js --prepended-code default --output-dir output`

## Right-click Actions

| Action | File types |
| --- | --- |
| box-js (results to readwrite) | `.js` |
