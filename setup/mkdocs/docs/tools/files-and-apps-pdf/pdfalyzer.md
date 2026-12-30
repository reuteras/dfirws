# pdfalyzer

**Category:** Files and apps / PDF

**Homepage:** <https://github.com/michelcrypt4d4mus/pdfalyzer>

**Vendor:** michelcrypt4d4mus

**License:** [GPL-3.0-or-later](https://github.com/michelcrypt4d4mus/pdfalyzer/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.pdf`

**Tags:** pdf, malware-analysis, visualization

**Python:** 3.11

Analyze PDFs with colors (and YARA). Visualize a PDF's inner tree-like data structure, check it against a library of YARA rules, force decodes of suspicious font binaries, and more.

## Tips
Visualises the PDF object tree, runs YARA rules and decodes suspicious streams and fonts. Use --streams to dump stream contents and --extract-binary for embedded data.

## Usage
pdfalyze <file.pdf>

## Sample Commands
- `pdfalyze document.pdf`
- `pdfalyze --docinfo --tree document.pdf`

## Right-click Actions

| Action | File types |
| --- | --- |
| pdfalyze | `.pdf` |
