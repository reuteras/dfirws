# msoffcrypto-tool

**Category:** Files and apps / Office

**Homepage:** <https://github.com/nolze/msoffcrypto-tool>

**Vendor:** nolze

**License:** [MIT](https://github.com/nolze/msoffcrypto-tool/blob/master/LICENSE.txt)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.doc`, `.docx`, `.xls`, `.xlsx`, `.ppt`, `.pptx`, `.docm`, `.xlsm`, `.pptm`, `.ppsx`, `.ppsm`, `.pps`

**Tags:** office, encryption, decryption

**Python:** 3.11

Python tool and library for decrypting and encrypting MS Office files using a password or other keys

## Tips
Decrypts password protected Office files (including the default VelvetSweatshop password) so olevba and oledump can analyse them. Use -t to test whether a file is encrypted.

## Usage
msoffcrypto-tool -p <password> encrypted.docx decrypted.docx

## Sample Commands
- `msoffcrypto-tool --test document.docx`
- `msoffcrypto-tool -p password encrypted.docx decrypted.docx`

## Right-click Actions

| Action | File types |
| --- | --- |
| msoffcrypto (check encryption) | `.doc`, `.docx`, `.docm`, `.xls`, `.xlsx`, `.xlsm`, `.ppt`, `.pptx`, `.pptm`, `.ppsx`, `.ppsm`, `.pps` |
