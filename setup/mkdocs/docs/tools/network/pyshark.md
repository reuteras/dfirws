# pyshark

**Category:** Network

**Homepage:** <https://github.com/KimiNewt/pyshark>

**Vendor:** KimiNewt

**License:** [MIT](https://github.com/KimiNewt/pyshark/blob/master/LICENSE.txt)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.pcap`, `.pcapng`

**Tags:** network-analysis, pcap, protocol-analysis, library

**Python:** 3.11

Python wrapper for tshark that parses packets with the Wireshark dissectors. It needs Wireshark, installed with dfirws-install.ps1 -Wireshark.

## Tips
Wireshark dissectors from Python. Requires tshark, so install Wireshark on demand first.

## Usage
import pyshark; cap = pyshark.FileCapture('file.pcap')
