# csvkit

**Category:** Utilities

**Homepage:** <https://github.com/wireservice/csvkit>

**Vendor:** wireservice

**License:** [MIT](https://github.com/wireservice/csvkit/blob/master/COPYING)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.csv`

**Tags:** csv, data-processing, cli

**Python:** 3.11

A suite of command-line tools for working with CSV, the king of tabular file formats.

## Tips
csvcut, csvgrep, csvsort, csvstat, csvsql (SQL on CSV), in2csv (Excel and JSON to CSV) and csvjson. Use -e for encoding problems and -t for tab separated input.

## Usage
csvcut -c 1,3 file.csv | csvlook

## Sample Commands
- `csvcut -n file.csv`
- `csvcut -c 1,3 file.csv | csvlook`
- `csvgrep -c 1 -m text file.csv`
- `csvstat file.csv`

## Right-click Actions

| Action | File types |
| --- | --- |
| csvcut (list columns) | `.csv` |
| csvstat (column statistics) | `.csv` |
