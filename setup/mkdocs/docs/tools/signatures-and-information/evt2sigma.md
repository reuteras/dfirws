# evt2sigma

**Category:** Signatures and information

**Homepage:** <https://github.com/Neo23x0/evt2sigma>

**Vendor:** Florian Roth

**License:** [LGPL-3.0](https://github.com/Neo23x0/evt2sigma/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full (not included in Basic profile)

**Tags:** sigma, detection-rules, event-log, cli

**Python:** 3.13

evt2sigma makes a first draft of a Sigma rule from a log entry.

## Tips
Save one log entry as text or XML and choose the service that matches the log, such as security or sysmon. The rule is a starting point: remove fields that only match your case, and test it with sigma check. Not included in the Basic profile.

## Usage
evt2sigma.ps1 -f <log entry> -p windows -s <service> -o rule.yml

## Sample Commands
- `evt2sigma.ps1 -f event.xml -p windows -s sysmon -o rule.yml`
