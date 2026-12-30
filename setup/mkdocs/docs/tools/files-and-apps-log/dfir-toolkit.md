# dfir-toolkit

**Category:** Files and apps / Log

**Homepage:** <https://codeberg.org/dfir-dd/dfir-toolkit>

**Vendor:** dfir-dd

**License:** [GPL-3.0](https://crates.io/crates/dfir-toolkit)

**Source:** Cargo

**Profiles:** Full, Basic

**File Extensions:** `.evtx`, `.reg`, `.dat`, `.lnk`, `.pf`, `.zip`

**Tags:** forensics, timeline, log-analysis, event-log, registry, filesystem

**Needs:** msys2

**Install in the sandbox:** `dfirws-install.ps1 -Rust`

The dfir-toolkit is a collection of command-line tools for digital forensics and incident response (DFIR) tasks. It includes various utilities for analyzing log files, registry hives, prefetch files and other artifacts commonly encountered in DFIR investigations.

## Tips
A family of small tools: evtx2bodyfile, lnk2bodyfile, pf2bodyfile, evtxanalyze, evtxscan, regdump, cleanhive, pol_export, ipgrep, ts2date, zip2bodyfile. Chain the bodyfile outputs into mactime2 for a unified timeline.

## Usage
evtx2bodyfile <EVTX file> > evtx.bodyfile (see each tool's --help)

## Sample Commands
- `evtx2bodyfile.exe System.evtx > evtx.bodyfile`
- `evtxls.exe System.evtx`
- `mactime2.exe -b evtx.bodyfile -d > timeline.csv`

## Right-click Actions

| Action | File types |
| --- | --- |
| pf2bodyfile (timeline to readwrite) | `.pf` |
| lnk2bodyfile (timeline to readwrite) | `.lnk` |
| evtx2bodyfile (timeline to readwrite) | `.evtx` |
