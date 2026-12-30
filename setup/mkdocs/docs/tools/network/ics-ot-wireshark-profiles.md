# ICS-OT_wireshark_profiles

**Category:** Network

**Homepage:** <https://github.com/DhaeyerWolf/ICS-OT_wireshark_profiles>

**Vendor:** DhaeyerWolf

**License:** [GPL-3.0](https://github.com/DhaeyerWolf/ICS-OT_wireshark_profiles/blob/main/DhaeyerWolf/LICENSE)

**Source:** Git

**Profiles:** Full, Basic

**Tags:** network-analysis, protocol-analysis, plugins

**Needs:** Wireshark

Wireshark configuration profiles for industrial control systems (ICS/OT) protocols: AMS, BACnet, CIP (EtherNet/IP), DNP3, Modbus/TCP, NTP, OPC UA, Profinet and S7Comm, plus DNS and SMB.

## Tips
dfirws-install.ps1 -Wireshark installs the profiles. Notes on the protocols are in C:\git\ICS-OT_wireshark_profiles\DhaeyerWolf\notes. The Lua dissectors in the plugins folder are not installed; copy them to %APPDATA%\Wireshark\plugins if you need them.

## Usage
Install Wireshark with dfirws-install.ps1 -Wireshark and select a profile in the lower right corner of the Wireshark window.
