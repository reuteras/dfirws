# mkyara

**Category:** Signatures and information

**Homepage:** <https://pypi.org/project/mkYARA/>

**Vendor:** Jelle Vergeer / Fox-IT

**License:** [GPL-3.0](https://pypi.org/project/mkyara/)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.bin`

**Tags:** yara, detection-rules, malware-analysis

**Python:** 3.11

mkYARA generates YARA rules from a region of binary code by masking operands, so the rule matches the same function in related samples.

## Tips
Generates YARA rules from a code region by masking operands. Use it to write a signature for a unique function in a sample.

## Usage
mkyara -i x86 -a <x86|x64> -f <file> -o <start offset> -s <size>

## Sample Commands
- `mkyara -i x86 -a x64 -f sample.exe -o 0x1000 -s 128`
