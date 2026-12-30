# Loki

**Category:** Signatures and information

**Homepage:** <https://github.com/Neo23x0/Loki-RS>

**Vendor:** Neo23x0

**License:** [GPL-3.0](https://github.com/Neo23x0/Loki-RS/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.bin`

**Tags:** malware-analysis, ioc-scanner, yara, detection

**Install in the sandbox:** `dfirws-install.ps1 -Loki`

Loki-RS is a high-performance, multi-threaded YARA and IOC scanner, the Rust successor of Loki.

## Tips
Install on demand. Scans files and processes with the YARA Forge core rules and IOCs bundled in C:\Program Files\loki\signatures. Use --folder to scan a mounted image or folder and --no-procs to skip the sandbox processes. It writes a log, JSONL and HTML report to the current folder, so start it in Desktop\readwrite.

## Usage
dfirws-install.ps1 -Loki

## Sample Commands
- `loki.exe --folder C:\Users\WDAGUtilityAccount\Desktop\readwrite --no-procs`
