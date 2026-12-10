# IRMind

**Category:** IR

**Homepage:** <https://github.com/ns2switch/irmind>

**Vendor:** ns2switch

**License:** [Apache License 2.0 or MIT License](https://github.com/ns2switch/irmind/blob/main/LICENSE-APACHE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.evtx`, `.json`, `.csv`

**Tags:** incident-response, ai, tui, timeline, sigma, log-analysis

IRMind is a terminal assistant for incident investigations. It ingests local evidence into a case with a timeline and entity graph, runs local Sigma rules, loads forensic skills and keeps a signed chain of custody of every step. It is pre-1.0 evaluation software.

## Tips
Run irmind demo for an offline walkthrough without a model or API key. Ingesting evidence, searching the timeline, Sigma rules and verifying cases work offline. Asking a model needs the network sandbox and an API key, or a local model through the OpenAI-compatible module. Keep the IRMind version that created a case, since case formats change between minor versions.

## Usage
irmind demo ; irmind (TUI: /new, /ingest, /skills, /verify, /report)

## Sample Commands
- `irmind demo`
- `irmind --help`
