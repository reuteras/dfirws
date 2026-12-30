# takajo

**Category:** Files and apps / Log

**Homepage:** <https://yamato-security.github.io/takajo/>

**Vendor:** Yamato-Security

**License:** [AGPL-3.0](https://github.com/Yamato-Security/takajo/blob/main/LICENSE.txt)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.jsonl`

**Tags:** log-analysis, timeline

Takajō (鷹匠) is a Hayabusa results analyzer.

## Tips
Post processes hayabusa JSONL output: automagic runs every analyser, or use timeline-logon, timeline-suspicious-processes, list-domains and extract-vt individually. Run it from C:\Tools\takajo, otherwise it does not start.

## Usage
cd C:\Tools\takajo; .\takajo.exe automagic -t <hayabusa jsonl> -o <output dir>

## Sample Commands
- `cd C:\Tools\takajo; .\takajo.exe automagic -t C:\case\timeline.jsonl -o C:\case\takajo`

## Right-click Actions

| Action | File types |
| --- | --- |
| Takajo (analyze Hayabusa JSONL) | `.jsonl` |
