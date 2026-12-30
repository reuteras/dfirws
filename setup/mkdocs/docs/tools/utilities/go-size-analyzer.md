# go-size-analyzer

**Category:** Utilities

**Homepage:** <https://github.com/Zxilly/go-size-analyzer>

**Vendor:** Zxilly

**License:** [AGPL-3.0](https://github.com/Zxilly/go-size-analyzer/blob/master/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`

**Tags:** golang, binary-analysis

go-size-analyzer (gsa) is a tool to analyze the size of Go binaries.

## Tips
Shows which packages make up a Go binary. Use --web for an interactive treemap to spot third party libraries a malware sample embeds.

## Usage
gsa <go binary>

## Sample Commands
- `gsa.exe sample.exe`
- `gsa.exe -f json -o sizes.json sample.exe`

## Right-click Actions

| Action | File types |
| --- | --- |
| Code and behavior → go-size-analyzer (packages) | `.exe`, `.dll` |
