# hayabusa

**Category:** Files and apps / Log

**Homepage:** <https://github.com/Yamato-Security/hayabusa>

**Vendor:** Yamato-Security

**License:** [AGPL-3.0](https://github.com/Yamato-Security/hayabusa/blob/main/LICENSE.txt)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.evtx`

**Tags:** log-analysis, event-log, sigma, detection, timeline, incident-response

Hayabusa (隼) is a sigma-based threat hunting and fast forensics timeline generator for Windows event logs.

## Tips
Sigma based EVTX hunting and timelining. Run update-rules from the network sandbox, then dfir-timeline (-t csv or json); analyse the output with takajo or Timeline Explorer.

## Usage
hayabusa.exe dfir-timeline -d <evtx dir> -o timeline.csv

## Sample Commands
- `hayabusa.exe dfir-timeline -d evtx -w -o timeline.csv`
- `hayabusa.exe logon-summary -d evtx`

## Right-click Actions

| Action | File types |
| --- | --- |
| Event logs → Hayabusa (recursive EVTX timeline to CSV) | folders |
| hayabusa dfir-timeline (to readwrite) | `.evtx` |
