# ese-analyst

**Category:** Files and apps / Database

**Homepage:** <https://github.com/MarkBaggett/ese-analyst>

**Vendor:** MarkBaggett

**License:** [No license stated](https://github.com/MarkBaggett/ese-analyst)

**Source:** Git

**Profiles:** Full, Basic

**File Extensions:** `.dat`

**Tags:** forensics, windows, database, csv

This is a set of tools for doing forensics analysis on Microsoft ESE databases.

## Tips
Parses ESE databases such as SRUM (SRUDB.dat), Windows Search (Windows.edb) and WebCacheV01.dat to CSV. Copy the database out of the image first, because ESE files must be writable and may need a repair with esentutl.

## Usage
C:\git\ese-analyst\ese2csv.exe -p srudb_plugin -o <output folder> <SRUDB.dat>

## Sample Commands
- `C:\git\ese-analyst\ese2csv.exe --list-tables SRUDB.dat`
- `C:\git\ese-analyst\ese2csv.exe -p srudb_plugin -o output SRUDB.dat`
