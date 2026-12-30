# White-Phoenix (venv)

**Category:** IR

**Homepage:** <https://github.com/cyberark/White-Phoenix>

**Vendor:** CyberArk

**License:** [Apache License 2.0](https://github.com/cyberark/White-Phoenix/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.encrypted`, `.locked`, `.enc`

**Tags:** ransomware, encryption, decryption, forensics, data-recovery

**Python:** 3.11

White-Phoenix is a tool that recovers content from files encrypted by Ransomware using intermittent encryption. It is designed to help incident responders and forensic analysts to retrieve data from encrypted files when the decryption key is not available.

## Tips
Works on files hit by intermittent encryption (BlackCat, Play, Qilin and similar). It deletes everything in a folder named temp in the current folder, so start it in an empty one. Supports PDF, Office and zip based formats; recovery is partial so triage the most valuable files first. Excluded from the Basic profile.

## Usage
venv.ps1 -whitephoenix ; White-Phoenix.py -f <encrypted file> -o <output dir>

## Sample Commands
- `venv.ps1 -whitephoenix; White-Phoenix.py -f document.docx.encrypted -o output`

## Right-click Actions

| Action | File types |
| --- | --- |
| White-Phoenix (recover content to readwrite) | `.encrypted`, `.locked`, `.enc` |
