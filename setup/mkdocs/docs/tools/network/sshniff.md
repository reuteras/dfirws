# SSHniff

**Category:** Network

**Homepage:** <https://github.com/CrzPhil/SSHniff>

**Vendor:** CrzPhil

**License:** [GPL-3.0](https://github.com/CrzPhil/SSHniff/blob/main/LICENSE)

**Source:** Cargo

**Profiles:** Full, Basic

**File Extensions:** `.pcap`, `.pcapng`

**Tags:** network-analysis, network, pcap

**Needs:** msys2

**Install in the sandbox:** `dfirws-install.ps1 -Rust`

SSHniff is a command-line tool for capturing and analyzing SSH network traffic. It can be used to monitor and inspect SSH sessions, helping in forensic analysis of network communications.

## Tips
Fingerprints SSH sessions in a PCAP and infers keystrokes, commands, sudo prompts and file transfers from packet sizes and timing. Works best on captures containing a single interactive session.

## Usage
sshniff -f capture.pcap

## Right-click Actions

| Action | File types |
| --- | --- |
| SSHniff (SSH session metadata) (after `dfirws-install.ps1 -Wireshark`) | `.pcap`, `.pcapng` |
