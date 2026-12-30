# Burp Suite

**Category:** Network

**Homepage:** <https://portswigger.net/burp>

**Vendor:** PortSwigger

**License:** [Proprietary](https://portswigger.net/burp/eula)

**Source:** Winget

**Profiles:** Full (not included in Basic profile)

**Tags:** web, security-testing, network

**Install in the sandbox:** `dfirws-install.ps1 -BurpSuite`

Burp Suite is an integrated platform for performing security testing of web applications. It provides a wide range of tools for intercepting HTTP traffic, analyzing web applications, and automating security testing tasks.

## Tips
Install on demand. The community edition works offline for manual proxying; use the network sandbox and point a browser at 127.0.0.1:8080 to inspect web traffic from a sample or a suspicious site.

## Usage
dfirws-install.ps1 -BurpSuite
