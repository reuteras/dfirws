# Wireshark

**Category:** Network

**Homepage:** <https://www.wireshark.org/>

**Vendor:** The Wireshark developer community, https://www.wireshark.org

**License:** [GPL-2.0](https://gitlab.com/wireshark/wireshark/-/blob/HEAD/COPYING)

**Source:** HTTP

**Profiles:** Full, Basic

**File Extensions:** `.pcap`, `.pcapng`, `.cap`

**Tags:** network-analysis, pcap, protocol-analysis

**Install in the sandbox:** `dfirws-install.ps1 -Wireshark`

Wireshark is a widely used network protocol analyzer that allows you to capture and analyze network traffic. It can be used for troubleshooting network issues, analyzing security incidents, and learning about network protocols. Wireshark provides a graphical interface for viewing and filtering captured packets, making it easier to analyze complex network traffic.

## Tips
Install on demand. tshark is added to PATH too so you can script extraction (tshark -r file.pcap -Y http -T fields -e http.host). The PacketCircle plugin (traffic matrix view) and configuration profiles for security, TLS, DNS, SMB, TCP, VoIP, WLAN and ICS/OT analysis are installed too; select a profile in the lower right corner of the Wireshark window.

## Usage
dfirws-install.ps1 -Wireshark

## Right-click Actions

| Action | File types |
| --- | --- |
| Wireshark (after `dfirws-install.ps1 -Wireshark`) | `.pcap`, `.pcapng`, `.cap` |
| capinfos (after `dfirws-install.ps1 -Wireshark`) | `.pcap`, `.pcapng`, `.cap` |
| tshark (protocol hierarchy) (after `dfirws-install.ps1 -Wireshark`) | `.pcap`, `.pcapng`, `.cap` |
