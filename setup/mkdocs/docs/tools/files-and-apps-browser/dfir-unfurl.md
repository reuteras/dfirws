# dfir-unfurl

**Category:** Files and apps / Browser

**Homepage:** <https://github.com/RyanDFIR/unfurl>

**Vendor:** RyanDFIR

**License:** [Apache-2.0](https://github.com/RyanDFIR/unfurl/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**Tags:** osint, network, forensics, visualization

**Python:** 3.11

unfurl expands URLs into a graph of their components and decodes the data in them, such as timestamps, IDs and encoded parameters.

## Tips
Breaks URLs into their parts and decodes embedded timestamps, IDs and tracking data (Google, Twitter, Discord, Snowflake IDs). Start the web UI with unfurl_app for a graph view. Runs in its own venv (venv.ps1 -unfurl).

## Usage
unfurl '<url>'

## Sample Commands
- `unfurl.exe "https://www.google.com/search?q=test&ei=yTLGXeyKN_2y0PEP2smVuAg"`
