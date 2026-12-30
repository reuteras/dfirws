# Stratoshark

**Category:** OS / Linux

**Homepage:** <https://stratoshark.org/>

**Vendor:** The Wireshark developer community, https://www.wireshark.org

**License:** [GPL-2.0](https://gitlab.com/wireshark/wireshark/-/blob/HEAD/COPYING)

**Source:** HTTP

**Profiles:** Full, Basic

**File Extensions:** `.scap`

**Tags:** linux, log-analysis, monitoring

**Install in the sandbox:** `dfirws-install.ps1 -Stratoshark`

Stratoshark is a sibling of Wireshark from the Wireshark Foundation for system call and log analysis. It reads system call captures made with sysdig or Falco and logs such as AWS CloudTrail, and shows them with the Wireshark interface and display filters.

## Tips
Install on demand. Open .scap captures from sysdig or Falco on Linux hosts and filter them like packets, for example with evt.type == execve or proc.name == "sshd". Live capture needs a Linux host and is not available in the sandbox. The command line version, like tshark, is C:\Program Files\Stratoshark\strato.exe. It is not added to PATH since its capinfos, editcap and mergecap would conflict with the ones from Wireshark.

## Usage
dfirws-install.ps1 -Stratoshark

## Right-click Actions

| Action | File types |
| --- | --- |
| Stratoshark (after `dfirws-install.ps1 -Stratoshark`) | `.scap` |
