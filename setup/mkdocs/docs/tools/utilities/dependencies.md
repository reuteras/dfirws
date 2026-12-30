# Dependencies

**Category:** Utilities

**Homepage:** <https://github.com/lucasg/Dependencies>

**Vendor:** Lucas Gabriel

**License:** [MIT](https://github.com/lucasg/Dependencies/blob/master/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.scr`, `.ocx`, `.cpl`, `.com`

**Tags:** pe-analysis, binary-analysis, windows, gui

Dependencies is a tool to view dependencies of Windows binaries.

## Tips
Modern Dependency Walker replacement showing DLL imports, API sets and delay loads. Use -chain from the command line to list the full dependency tree and spot missing or hijackable DLLs.

## Usage
DependenciesGui.exe <file> or Dependencies.exe -imports <file>

## Sample Commands
- `C:\Tools\Dependencies\Dependencies.exe -imports sample.exe`
- `C:\Tools\Dependencies\Dependencies.exe -json -modules sample.exe`

## Right-click Actions

| Action | File types |
| --- | --- |
| Details → Dependencies (import viewer) | `.exe`, `.dll`, `.scr`, `.ocx`, `.cpl`, `.com` |
