# PowerSiem

**Category:** Files and apps / Log

**Homepage:** <https://github.com/IppSec/PowerSiem>

**Vendor:** IppSec

**License:** [No license stated](https://github.com/IppSec/PowerSiem)

**Source:** Git

**Profiles:** Full, Basic

**Tags:** event-log, monitoring, dynamic-analysis, powershell, windows

PowerSiem shows new Sysmon events in the terminal as they happen, such as started processes, network connections and created files.

## Tips
Useful while running malware in the sandbox. Sysmon must be running: set WSDFIR_SYSMON to Yes in local\config.txt before starting the sandbox. Stop with Ctrl+C. It only shows live events and does not read saved .evtx files.

## Usage
PowerSiem.ps1

## Sample Commands
- `PowerSiem.ps1`
