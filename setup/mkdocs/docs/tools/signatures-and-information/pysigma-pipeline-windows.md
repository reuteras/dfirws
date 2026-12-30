# pysigma-pipeline-windows

**Category:** Signatures and information

**Homepage:** <https://github.com/SigmaHQ/pySigma-pipeline-windows>

**Vendor:** SigmaHQ

**License:** [LGPL-2.1-only](https://github.com/SigmaHQ/pySigma-pipeline-windows/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.yml`, `.yaml`

**Tags:** sigma, detection, windows, library

**Python:** 3.11

pySigma processing pipeline that maps generic Sigma rules to Windows event log channels and fields.

## Tips
Pipelines that map generic Sigma log sources to Windows event log channels and audit event IDs.

## Usage
sigma convert -t <target> -p windows-logsources <rules dir>
