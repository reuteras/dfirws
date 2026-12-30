# cart

**Category:** Forensics

**Homepage:** <https://github.com/CybercentreCanada/cart>

**Vendor:** CybercentreCanada

**License:** [MIT](https://github.com/CybercentreCanada/cart/blob/master/LICENSE.md)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.cart`

**Tags:** malware-analysis, cli

**Python:** 3.13

Compressed and RC4 Transport (CaRT) Neutering format. This is a file format that is used to neuter malware files for distribution in the malware analyst community.

## Tips
Neuters malware for safe transport by RC4 encrypting and compressing it with metadata. Decode with -d before analysis; -s shows the metadata header.

## Usage
cart <file> (creates file.cart, or unpacks a .cart file)

## Sample Commands
- `cart sample.exe`
- `cart sample.exe.cart -o sample.exe`
- `cart -s sample.exe.cart`

## Right-click Actions

| Action | File types |
| --- | --- |
| CaRT (unpack to readwrite) | `.cart` |
| CaRT (show metadata) | `.cart` |
