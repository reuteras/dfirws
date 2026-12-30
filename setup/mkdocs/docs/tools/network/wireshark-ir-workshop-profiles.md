# Wireshark IR workshop profiles

**Category:** Network

**Homepage:** <https://github.com/themikewylie/wireshark>

**Vendor:** Michael Wylie

**License:** [Freeware (no license stated)](https://github.com/themikewylie/wireshark)

**Source:** Git

**Profiles:** Full, Basic

**Tags:** network-analysis, threat-hunting, incident-response

**Needs:** Wireshark

Wireshark profiles from the workshop Wireshark for Incident Response and Threat Hunting (DEF CON 29): IR-Hunting, GeoIP (country and organization columns and filter buttons), HAFNIUM (Exchange exploitation), DNS (tunneling), HTTP, HTTPs, ICMPv4 and SMB (PrintNightmare).

## Tips
dfirws-install.ps1 -Wireshark installs them with IR Workshop - in front of the name. The GeoIP columns use the MaxMind databases that dfirws configures for Wireshark. The repository also has the workshop setup capture wireshark-workshop-setup.pcapng.

## Usage
Install Wireshark with dfirws-install.ps1 -Wireshark and select a profile in the lower right corner of the Wireshark window.

## Sample Files
- C:\git\wireshark\wireshark-workshop-setup.pcapng
