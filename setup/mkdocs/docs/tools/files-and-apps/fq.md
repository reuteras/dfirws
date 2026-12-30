# fq

**Category:** Files and apps

**Homepage:** <https://github.com/wader/fq>

**Vendor:** wader

**License:** [MIT](https://github.com/wader/fq/blob/master/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.pcap`, `.pcapng`, `.mp4`, `.mp3`, `.flac`, `.zip`, `.tar`, `.gif`, `.png`, `.m4a`, `.m4v`, `.webm`, `.3gp`, `.aac`, `.opus`

**Tags:** data-processing, binary-analysis, file-analysis

jq for binary formats - tool, language and decoders for working with binary and text formats

## Tips
jq for binary formats: decodes PE, ELF, PCAP, ZIP, PNG, MP4 and many more into a queryable tree. Use -d <format> to force a decoder and jq expressions to extract fields.

## Usage
fq d file.bin

## Sample Commands
- `fq d file.mp4`
- `fq -d pcap . capture.pcap`

## Right-click Actions

| Action | File types |
| --- | --- |
| fq (decode binary structure) | `.pcap`, `.pcapng`, `.mp4`, `.mp3`, `.flac`, `.zip`, `.tar`, `.gif`, `.png`, `.m4a`, `.m4v`, `.webm`, `.3gp`, `.aac`, `.opus` |
