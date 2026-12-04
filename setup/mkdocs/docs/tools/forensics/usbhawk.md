# usbhawk

**Category:** Forensics

**Homepage:** <https://github.com/aakashraman/usbhawk>

**Vendor:** aakashraman

**License:** [MIT](https://github.com/aakashraman/usbhawk/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**Tags:** forensics, artifact-extraction, detection-rules, sigma, incident-response, windows

USBHawk analyses a Windows triage collection (KAPE, Velociraptor, a mounted image or a live machine) for USB activity. It scores sessions that look like data exfiltration, detects wiped USB evidence, generates detection rules (Sigma, Elastic, Microsoft Sentinel) and builds a device graph across hosts. The project is new (first commits in November 2026).

## Tips
Run it from C:\Tools\usbhawk, where the demo evidence is in the examples folder. Use --triage <folder> to point it at a collection; evidence is recognised by file name. The release ships SHA256SUMS.txt for the download.

## Usage
usbhawk.exe tamper --triage <triage folder>

## Sample Commands
- `usbhawk.exe detections run --events examples\detections\insider_timeline.jsonl`
- `usbhawk.exe tamper --triage examples\tamper\wiped-host`
- `usbhawk.exe graph --runs examples\graph\fleet`
