# zstd

**Category:** Utilities

**Homepage:** <http://www.zstd.net>

**Vendor:** facebook

**License:** [BSD-3-Clause or GPL-2.0](https://github.com/meta/zstd/blob/dev/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.zst`

**Tags:** compression, decompression, cli

Zstandard is a fast lossless compression algorithm.

## Tips
Decompress Zstandard archives, used by some EDR exports and package formats. 'zstd -l' lists archive information and -T0 uses all cores.

## Usage
zstd -d file.zst

## Sample Commands
- `zstd -d file.zst`
- `zstd -l file.zst`

## Right-click Actions

| Action | File types |
| --- | --- |
| Zstandard (decompress to readwrite) | `.zst` |
| Zstandard (test integrity) | `.zst` |
