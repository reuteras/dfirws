# flow.record

**Category:** Forensics

**Homepage:** <https://dissect.tools>

**Vendor:** fox-it

**License:** [AGPL-3.0-or-later](https://github.com/fox-it/flow.record/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.rec`

**Tags:** forensics, data-processing, library

**Python:** 3.11

flow.record defines structured records that can be streamed to disk or piped between tools. It is the output format of dissect.target.

## Tips
Reads and writes dissect record streams. Use rdump with -F to select fields, -s for filter expressions and -w to write CSV, JSON or JSONL.

## Usage
rdump records.rec -w out.csv
