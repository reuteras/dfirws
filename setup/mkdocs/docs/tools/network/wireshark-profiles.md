# wireshark_profiles

**Category:** Network

**Homepage:** <https://github.com/amwalding/wireshark_profiles>

**Vendor:** Andrew Walding (CellStream)

**License:** [MIT License](https://github.com/amwalding/wireshark_profiles/blob/main/LICENSE)

**Source:** Git

**Profiles:** Full, Basic

**Tags:** network-analysis, protocol-analysis, plugins

**Needs:** Wireshark

Wireshark configuration profiles from the CellStream Wireshark Profiles Repository: columns, coloring rules, display filter buttons and I/O graphs for security, TLS, JA4+, HTTP, DNS, SMB, DHCP, VoIP, WLAN, TCP troubleshooting and many other protocols.

## Tips
dfirws-install.ps1 -Wireshark installs a selection of the profiles (Security, JA4+, TLS, HTTPS and TLS, QUIC, HTTP, DHCP, ARP, ICMP, USB, WLAN security and a few more). Change profile by clicking the profile name in the lower right corner of the Wireshark window. The other profiles are in C:\git\wireshark_profiles and can be added with Edit -> Configuration Profiles -> Import -> From Zip File. The JA4+ profile uses the fields of the FoxIO JA4 plugin, which is not installed, so its JA4+ columns stay empty; Wireshark itself has the JA4 client fingerprint in tls.handshake.ja4. The repository also has a large sample capture, OLSNS_Comprehensive_Pcap_v12.pcapng.gz.

## Usage
Install Wireshark with dfirws-install.ps1 -Wireshark and select a profile in the lower right corner of the Wireshark window.

## Sample Files
- C:\git\wireshark_profiles\OLSNS_Comprehensive_Pcap_v12.pcapng.gz
