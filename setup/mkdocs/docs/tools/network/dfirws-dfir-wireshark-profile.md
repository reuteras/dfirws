# dfirws DFIR Wireshark profile

**Category:** Network

**Homepage:** <https://github.com/reuteras/dfirws>

**Vendor:** reuteras

**License:** [MIT License](https://github.com/reuteras/dfirws/blob/main/LICENSE)

**Source:** Git

**Profiles:** Full, Basic

**Tags:** network-analysis, threat-hunting, malware-analysis

**Needs:** Wireshark

Wireshark 5.x profile for incident response and malware traffic analysis. Columns for UTC time, ports, HTTP host or TLS server name, URI, User-Agent, JA4 and GeoIP country, with name resolution turned off. Tagging rules mark Windows executables, cleartext credentials, TLS without server name, HTTP to IP addresses, script and tool user agents, long DNS names and connections to unusual ports.

## Tips
dfirws-install.ps1 -Wireshark installs it as dfirws DFIR. The filter buttons are grouped in menus: Web (the basic Unit 42 web filters), Hosts, DNS, Files, Credentials, Lateral, Ports, Tags and Stream. Put your own profiles in local\wireshark\profiles to have them installed too.

## Usage
Install Wireshark with dfirws-install.ps1 -Wireshark and select the dfirws DFIR profile in the lower right corner of the Wireshark window.
