# dfirws-install

**Category:** Utilities

**Homepage:** <https://github.com/reuteras/dfirws>

**Vendor:** reuteras

**License:** [MIT](https://github.com/reuteras/dfirws/blob/main/LICENSE)

**Source:** Installer

**Profiles:** Full, Basic

**Tags:** automation, powershell, cli

dfirws-install installs the tools that are not installed when the sandbox starts.

## Tips
Use -List to see all tools with a short description and which are installed. Everything is installed from local files, so it works offline.

## Usage
dfirws-install.ps1 -<Tool>

## Sample Commands
- `dfirws-install.ps1 -List`
- `dfirws-install.ps1 -Wireshark`
