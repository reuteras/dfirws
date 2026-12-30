# ripgrep

**Category:** Files and apps

**Homepage:** <https://github.com/BurntSushi/ripgrep>

**Vendor:** BurntSushi

**License:** [Unlicense](https://github.com/BurntSushi/ripgrep/blob/master/UNLICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**Tags:** search, cli

ripgrep is a fast, modern, and user-friendly command-line search tool.

## Tips
Very fast recursive search that skips binaries and gitignored paths by default. Use -a to search binaries, -z for compressed files, --hidden to include hidden files and -l to list matching files only.

## Usage
rg -i '<pattern>' <dir>

## Sample Commands
- `rg -i password C:\case`
- `rg -l --hidden 192.0.2.10 C:\case`
- `rg -a -o "https?://[^ ]+" memory.dmp`
