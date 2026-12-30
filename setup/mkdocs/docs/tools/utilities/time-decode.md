# time-decode

**Category:** Utilities

**Homepage:** <https://github.com/digitalsleuth/time_decode>

**Vendor:** digitalsleuth

**License:** [MIT](https://github.com/digitalsleuth/time_decode/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**Tags:** metadata, forensics, decoding

**Python:** 3.13

time-decode decodes and encodes timestamps in many formats found in forensic artifacts, such as FILETIME, Unix epoch, Mac absolute time and Chrome time.

## Tips
Converts timestamps between formats (Unix, Windows FILETIME, WebKit, Cocoa, OLE, GPS and dozens more). --guess tries every format on a raw value.

## Usage
time-decode --guess <value>

## Sample Commands
- `time-decode --guess 133801632000000000`
- `time-decode --guess 1735689600`
