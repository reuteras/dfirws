# pstprobe

**Category:** Files and apps / Email

**Homepage:** <https://github.com/abrignoni/pstprobe>

**Vendor:** abrignoni

**License:** [MIT](https://github.com/abrignoni/DLEAPP/blob/v2026.5.1/scripts/vendor/LICENSE-pstprobe)

**Source:** HTTP

**Profiles:** Full, Basic

**File Extensions:** `.pst`, `.ost`

**Tags:** email, forensics, data-extraction

**Needs:** python

**Python:** 3.11

Read-only Outlook PST and OST inspection using the same pstprobe source bundled in DLEAPP v2026.5.1.

## Tips
Use info for format and node counts, folders for the folder tree, and verify to check the stored CRCs. The Explorer actions display results in Windows Terminal.

## Usage
python C:\Tools\pstprobe\pstprobe.py <info|folders|verify> <file>

## Sample Commands
- `python C:\Tools\pstprobe\pstprobe.py info sample.pst`
- `python C:\Tools\pstprobe\pstprobe.py verify sample.pst`

## Right-click Actions

| Action | File types |
| --- | --- |
| pstprobe (file information) | `.pst`, `.ost` |
| pstprobe (verify checksums) | `.pst`, `.ost` |
