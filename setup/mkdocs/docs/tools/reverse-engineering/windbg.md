# WinDbg

**Category:** Reverse Engineering

**Homepage:** <https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/>

**Vendor:** Microsoft

**License:** [Proprietary](https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/)

**Source:** Winget

**Profiles:** Full, Basic

**File Extensions:** `.dmp`, `.mdmp`, `.hdmp`, `.exe`, `.dll`, `.sys`

**Tags:** debugging, memory-forensics, windows

**Install in the sandbox:** `dfirws-install.ps1 -Windbg`

WinDbg is a powerful debugger from Microsoft that can be used for analyzing crash dumps, debugging applications, and performing memory forensics. It is commonly used in incident response and malware analysis to investigate system crashes and analyze the behavior of malicious software.

## Tips
Open crash dumps and full memory dumps in the modern WinDbg; load the NetExt extension with .load for managed heap analysis. Symbol downloads need the network sandbox or a local symbol store.

## Usage
windbgx <dump file>

## Right-click Actions

| Action | File types |
| --- | --- |
| WinDbg (open crash dump) (after `dfirws-install.ps1 -Windbg`) | `.dmp`, `.mdmp`, `.hdmp` |
