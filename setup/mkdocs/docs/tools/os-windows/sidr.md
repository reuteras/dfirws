# sidr

**Category:** OS / Windows

**Homepage:** <https://github.com/strozfriedberg/sidr>

**Vendor:** strozfriedberg

**License:** [Apache-2.0](https://github.com/strozfriedberg/sidr/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.edb`, `.db`

**Tags:** browser-forensics, forensics

Search Index Database Reporter

## Tips
Reports on the Windows Search index (files, emails, activity history) from Windows.edb or the newer SQLite based Windows.db. Copy the database from the image first.

## Usage
sidr <folder containing Windows.edb or Windows.db> -o <output dir>

## Sample Commands
- `sidr C:\case\search -f csv -o output`

## Right-click Actions

| Action | File types |
| --- | --- |
| Windows artifacts → sidr (Windows Search index) | folders |
| sidr (Windows Search index) | `.edb` |
