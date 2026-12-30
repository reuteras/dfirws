# parseusbs

**Category:** Files and apps / Disk

**Homepage:** <https://github.com/khyrenz/parseusbs>

**Vendor:** Kathryn Hedley (Khyrenz)

**License:** [GPL-3.0](https://github.com/khyrenz/parseusbs/blob/main/LICENSE)

**Source:** Git

**Profiles:** Full, Basic

**File Extensions:** `.dat`, `.hiv`, `.hve`

**Tags:** forensics, registry, windows, timeline, cli

parseUSBs lists the USB devices that have been connected to a Windows computer, with serial numbers, drive letters, users and times. It reads registry hives, or a whole mounted volume.

## Tips
With -v it also reads event logs and LNK files from the mounted volume; run it in a terminal that is started as administrator. Keep the transaction logs in the same folder as the hives. -o csv writes usb-info.csv and usb-timeline.csv, so set -d to a folder in Desktop\readwrite.

## Usage
parseusbs.exe -s <SYSTEM> -w <SOFTWARE> -u <NTUSER.DAT> -o csv -d <output folder>, or parseusbs.exe -v <drive letter>:

## Sample Commands
- `parseusbs.exe -s SYSTEM -w SOFTWARE -u NTUSER.DAT -o csv -d usb-output`
- `parseusbs.exe -v F:`
