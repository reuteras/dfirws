# dfirws Artifact Knowledge Base

**Category:** Enrichment / Knowledge Base

**Homepage:** <https://github.com/reuteras/dfirws/tree/main/resources/knowledge>

**Vendor:** dfirws

**License:** [MIT License](https://github.com/reuteras/dfirws/blob/main/LICENSE)

**Source:** Enrichment

**Profiles:** Full, Basic

**File Extensions:** `.yaml`

**Tags:** documentation, forensics, windows

Offline notes on forensic artifacts that larger collections do not cover yet, such as the Windows 11 AIDD DLL inventory (ProcessLoadedDllList.db). Each artifact is a YAML file with ForensicArtifacts compatible sources plus paths, format, interpretation, caveats, collection steps, example queries and references.

## Tips
Search with rg -i <term> C:\enrichment\knowledge. The README describes the entry format; new entries are welcome as pull requests.

## Usage
The resources\knowledge folder is copied to enrichment\knowledge, which is C:\enrichment\knowledge in the sandbox.
