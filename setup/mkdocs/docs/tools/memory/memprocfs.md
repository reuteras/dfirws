# MemProcFS

**Category:** Memory

**Homepage:** <https://github.com/ufrisk/MemProcFS>

**Vendor:** ufrisk

**License:** [AGPL-3.0](https://github.com/ufrisk/MemProcFS/blob/master/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.dmp`, `.raw`, `.vmem`, `.img`, `.mem`

**Tags:** memory-forensics, filesystem

MemProcFS is an easy and convenient way of viewing physical memory as files in a virtual file system.

## Tips
To fix the problem with python from Cutter you can run this in the terminal before running MemProcFS: $env:PATH = ($env:PATH -split ';' | Where-Object {$_ -notlike '*cutter*'}) -join ';'

## Usage
MemProcFS.exe -device <memory image> -forensic 1

## Sample Commands
- `MemProcFS.exe -device memory.dmp`
- `MemProcFS.exe -device memory.dmp -forensic 1`

## Right-click Actions

| Action | File types |
| --- | --- |
| MemProcFS (mount as M:) (after `dfirws-install.ps1 -Dokany`) | `.vmem`, `.raw`, `.mem`, `.dmp` |
