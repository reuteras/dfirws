# juntei

**Category:** Forensics

**Homepage:** <https://github.com/Yamato-Security/juntei>

**Vendor:** Yamato-Security

**License:** [RPL-1.5](https://github.com/Yamato-Security/juntei/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**Tags:** forensics, artifact-extraction, parsing, timeline, triage, windows

Juntei is a Windows forensic artifact parser from Yamato Security, a sibling of Hayabusa for artifacts that are not event logs. It supports 42 artifacts (registry, Prefetch, SRUM, MFT and more) and has an auto-parse mode and a persistence hunter. The project is new (first commits in October 2026).

## Tips
Run auto-parse on a collection to parse every supported artifact in parallel. The parsers use temporary file copies on the output filesystem, so write the output to Desktop\readwrite with enough free space. Overlaps with the Zimmerman tools and dfir-toolkit, which makes it useful for cross-checking results.

## Usage
juntei.exe auto-parse -d <evidence dir> -o <output dir>

## Sample Commands
- `juntei.exe auto-parse -d <evidence dir> -o <output dir>`
- `juntei.exe parse-file prefetch -d <evidence dir> -o prefetch.csv`
- `juntei.exe persistence-hunter --help`
