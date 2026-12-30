# chainsaw

**Category:** Files and apps / Log

**Homepage:** <https://github.com/WithSecureLabs/chainsaw>

**Vendor:** WithSecureLabs

**License:** [GPL-3.0](https://github.com/WithSecureOpenSource/chainsaw/blob/master/LICENCE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.evtx`

**Tags:** log-analysis, incident-response, sigma, detection

Rapidly Search and Hunt through Windows Forensic Artefacts

## Tips
Fast Sigma based hunting in EVTX plus search and dump commands for other artifacts (MFT, SRUM, shimcache). Use the mappings shipped with chainsaw and add chainsaw-rules for more coverage.

## Usage
chainsaw hunt <evtx dir> -s <sigma rules dir> --mapping <mapping.yml>

## Sample Commands
- `chainsaw.exe hunt evtx -s C:\git\sigma\rules\windows --mapping C:\Tools\chainsaw\mappings\sigma-event-logs-all.yml`
- `chainsaw.exe search -t "Event.System.EventID: =4624" evtx`

## Right-click Actions

| Action | File types |
| --- | --- |
| Event logs → Chainsaw (recursive Sigma hunt to CSV) | folders |
| chainsaw hunt (Sigma, CSV to readwrite) | `.evtx` |
