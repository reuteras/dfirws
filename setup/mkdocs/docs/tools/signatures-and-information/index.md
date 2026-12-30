# Signatures and information

| Tool | Source | Description | Tags | File Extensions | Profiles |
| --- | --- | --- | --- | --- | --- |
| [Loki](loki.md) | GitHub Release | Loki-RS is a high-performance, multi-threaded YARA and IOC scanner, the Rust successor of Loki. | malware-analysis, ioc-scanner, yara, detection | `.exe`, `.dll`, `.bin` |  |
| [MSRC](msrc.md) | Git | Data from Microsoft patch tuesdays. | vulnerability, windows |  |  |
| [PatchaPalooza](patchapalooza.md) | Git | A comprehensive tool that provides an insightful analysis of Microsoft's monthly security updates. | vulnerability, windows, binary-diffing |  |  |
| [Shadow-Pulse](shadow-pulse.md) | Git | Information about ransomware groups (Ransomware Analysis Notes) | threat-intelligence, ioc |  |  |
| [YARA](yara.md) | GitHub Release | YARA is a tool for identifying and classifying malware. | yara, malware-analysis, detection, detection-rules | `.yar`, `.yara`, `.exe`, `.dll`, `.bin` |  |
| [chainsaw-rules](chainsaw-rules.md) | Git | A set of custom Chainsaw rules for event log threat hunting. | sigma, detection-rules |  |  |
| [evt2sigma](evt2sigma.md) | Python | evt2sigma makes a first draft of a Sigma rule from a log entry. | sigma, detection-rules, event-log, cli |  | Full only |
| [god-mode-rules](god-mode-rules.md) | Git | God Mode Detection Rules | yara, sigma, detection-rules |  |  |
| [mkyara](mkyara.md) | Python | mkYARA generates YARA rules from a region of binary code by masking operands, so the rule matches the same function in related samples. | yara, detection-rules, malware-analysis | `.exe`, `.dll`, `.bin` |  |
| [ppdeep](ppdeep.md) | Python | Pure Python implementation of ssdeep fuzzy hashing. | hashing, fuzzy-hashing, binary-diffing, library |  |  |
| [pySigma-backend-loki](pysigma-backend-loki.md) | Python | pySigma backend that converts Sigma rules to Grafana Loki LogQL queries. | sigma, detection, library | `.yml`, `.yaml` |  |
| [pysigma-backend-elasticsearch](pysigma-backend-elasticsearch.md) | Python | pySigma backend that converts Sigma rules to Elasticsearch Lucene, ES\|QL and EQL queries. | sigma, detection, log-analysis, search, library | `.yml`, `.yaml` |  |
| [pysigma-backend-splunk](pysigma-backend-splunk.md) | Python | pySigma backend that converts Sigma rules to Splunk SPL queries. | sigma, detection, siem, library | `.yml`, `.yaml` |  |
| [pysigma-backend-sqlite](pysigma-backend-sqlite.md) | Python | pySigma backend that converts Sigma rules to SQLite queries. | sigma, detection, sqlite, library | `.yml`, `.yaml` |  |
| [pysigma-pipeline-sysmon](pysigma-pipeline-sysmon.md) | Python | pySigma processing pipeline that maps generic Sigma rules to Sysmon event IDs and fields. | sigma, detection, event-log, windows, library | `.yml`, `.yaml` |  |
| [pysigma-pipeline-windows](pysigma-pipeline-windows.md) | Python | pySigma processing pipeline that maps generic Sigma rules to Windows event log channels and fields. | sigma, detection, windows, library | `.yml`, `.yaml` |  |
| [sigma](sigma.md) | Git | Main Sigma Rule Repository | sigma, detection-rules, siem |  |  |
| [sigma-cli](sigma-cli.md) | Python | sigma-cli converts Sigma detection rules to queries for SIEMs and other backends and checks rules for errors. It uses pySigma and the installed backends. | sigma, detection, log-analysis | `.yml`, `.yaml` |  |
| [signature-base](signature-base.md) | Git | YARA signature and IOC database for my scanners and tools. | yara, detection-rules, ioc | `.yara` |  |
| [threat-intel](threat-intel.md) | Git | Signatures and IoCs from public Volexity blog posts. | threat-intelligence, ioc |  |  |
| [yara-python](yara-python.md) | Python | Python interface for YARA, for compiling rules and scanning files and memory from scripts. | yara, malware-analysis, detection, library | `.yar`, `.yara` |  |
| [yara-x](yara-x.md) | GitHub Release | yara-x is a faster and more flexible version of YARA. | yara, malware-analysis, detection, detection-rules | `.yar`, `.yara`, `.exe`, `.dll`, `.bin` |  |
| [yq](yq.md) | GitHub Release | yq is a portable command-line YAML, JSON, XML, CSV, TOML and properties processor. | yaml, data-processing, cli | `.yaml`, `.yml`, `.json`, `.xml`, `.toml` |  |