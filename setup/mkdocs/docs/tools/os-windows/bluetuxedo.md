# BlueTuxedo

**Category:** OS / Windows

**Homepage:** <https://github.com/jakehildreth/BlueTuxedo>

**Vendor:** jakehildreth

**License:** [Commons Clause License Condition v1.0 (no selling)](https://github.com/jakehildreth/BlueTuxedo/blob/main/LICENSE)

**Source:** Git

**Profiles:** Full, Basic

**Tags:** windows, network-analysis, dns

A tiny tool built to find and fix common misconfigurations in Active Directory-integrated DNS. Licensed under the Commons Clause, which forbids selling it.

## Tips
Finds and fixes Active Directory integrated DNS misconfigurations. It needs a domain joined session, so in the sandbox it is mainly for reviewing the checks.

## Usage
Import-Module C:\git\BlueTuxedo\BlueTuxedo.psd1 ; Invoke-BlueTuxedo
