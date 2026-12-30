# adalanche

**Category:** OS / Windows / Active Directory

**Homepage:** <https://www.netsection.com>

**Vendor:** lkarlslund

**License:** [AGPL-3.0](https://github.com/lkarlslund/Adalanche/blob/master/license.MD)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**Tags:** windows, network-analysis, threat-intelligence, visualization

Attack Graph Visualizer and Explorer (Active Directory) ...Who's *really* Domain Admin?

## Tips
Collect from a domain joined host or the network sandbox, then run analyze in the sandbox to open the attack graph UI in a browser. Excluded from the Basic profile.

## Usage
adalanche.exe collect activedirectory --domain <domain> ; adalanche.exe analyze

## Sample Commands
- `adalanche.exe analyze --datapath C:\Users\WDAGUtilityAccount\Desktop\readwrite\data`
- `adalanche.exe collect activedirectory --domain example.com`
