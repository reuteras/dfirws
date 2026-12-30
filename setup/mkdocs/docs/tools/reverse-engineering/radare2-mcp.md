# radare2-mcp

**Category:** Reverse Engineering

**Homepage:** <https://github.com/radareorg/radare2-mcp>

**Vendor:** radareorg

**License:** [MIT License](https://github.com/radareorg/radare2-mcp/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.elf`, `.bin`, `.so`

**Tags:** reverse-engineering, mcp, ai

**Needs:** Radare2

MCP stdio server for radare2. Enables AI assistants to interact with radare2 for binary analysis. Known issue: Windows binary may crash with stack overflow (GitHub issue #24).

## Tips
Currently not working in dfirws.

## Usage
Enable radare2-mcp in opencode.json (see local\defaults\opencode.json).
