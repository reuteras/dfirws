# HindSight

**Category:** Files and apps / Browser

**Homepage:** <https://dfir.blog/hindsight/>

**Vendor:** RyanDFIR

**License:** [Apache-2.0](https://github.com/RyanDFIR/hindsight/blob/main/LICENSE.md)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.db`, `.sqlite`

**Tags:** browser-forensics, browser, artifact-extraction

Browser forensics tool for Google Chrome (and other Chromium-based browsers).

## Tips
Parses Chromium history, downloads, cookies, cache, autofill and more into XLSX, SQLite or JSONL. hindsight_gui starts a local web interface. See forensic-webhistory for Firefox and IE.

## Usage
hindsight.exe -i <Chrome profile folder> -o report -l hindsight.log --temp_dir ${env:TEMP}\hindsight

## Sample Commands
- `hindsight.exe -i "C:\case\Chrome\Default" -o report -f xlsx`

## Right-click Actions

| Action | File types |
| --- | --- |
| Browser artifacts → HindSight (Chromium profile) | folders |
