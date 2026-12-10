# dissect.target

**Category:** Forensics

**Homepage:** <https://dissect.tools>

**Vendor:** fox-it

**License:** [AGPL-3.0-or-later](https://github.com/fox-it/dissect.target/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.dd`, `.raw`, `.tar`, `.vmdk`, `.E01`

**Tags:** forensics, incident-response, artifact-extraction

dissect.target ties the Dissect modules together and provides the target-query, target-shell and other command line tools for disk images and file collections.

## Tips
Interactive shell over a disk image or collection, and target-query -l lists the plugins (evtx, registry, prefetch, mft, browser history and more). Records pipe into rdump.

## Usage
target-shell <image>
