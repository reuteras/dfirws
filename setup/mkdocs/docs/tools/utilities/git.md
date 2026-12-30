# git

**Category:** Utilities

**Homepage:** <https://gitforwindows.org/>

**Vendor:** git-for-windows

**License:** [GPL-2.0](https://github.com/git-for-windows/build-extra/blob/main/LICENSE.txt)

**Source:** Installer

**Profiles:** Full, Basic

**Tags:** cli, shell

**Install in the sandbox:** `dfirws-install.ps1 -Git`

A fork of Git containing Windows-specific patches.

## Tips
Git for Windows also provides the Unix utilities under Program Files\Git\usr\bin (file.exe, bash, sed) that the verify scripts and several tools rely on. The analysis sandbox is offline, so clone what you need on the host and put it in the readwrite folder.

## Usage
git clone <repository url>

## Sample Commands
- `git clone https://github.com/reuteras/dfirws.git`
