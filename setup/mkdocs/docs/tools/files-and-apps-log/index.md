# Files and apps / Log

| Tool | Source | Description | Tags | File Extensions | Profiles |
| --- | --- | --- | --- | --- | --- |
| [APT-Hunter](apt-hunter.md) | Git | APT-Hunter is Threat Hunting tool for windows event logs which made by purple team mindset to provide detect APT movements hidden in the sea of windows event logs to decrease the time to uncover suspicious activity. | event-log, threat-hunting | `.evtx` |  |
| [EVTX-ATTACK-SAMPLES](evtx-attack-samples.md) | Git | Windows Events Attack Samples. | event-log, mitre-attack | `.evtx` |  |
| [Elastic Stack (ELK + Beats)](elastic-stack-elk-beats.md) | HTTP | Downloads Elasticsearch, Kibana, Logstash, Elastic Agent, and Beats. | siem, log-analysis, search, visualization | `.json`, `.log` | Full only |
| [EventHawk](eventhawk.md) | Python | EventHawk parses Windows EVTX logs at speed, maps events to MITRE ATT&CK techniques, extracts IOCs and exports to JSON, CSV, XML, HTML, PDF, STIX 2.1, OpenIOC and YARA. Analysis profiles focus on themes such as logon activity, and the Sentinel module builds a baseline from known-good logs and flags anomalies with Sigma rules. Includes a Qt GUI. | event-log, log-analysis, threat-hunting, mitre-attack, ioc | `.evtx` | Full only |
| [FullEventLogView](fulleventlogview.md) | HTTP | FullEventLogView is a tool for viewing Windows event logs. | log-analysis, event-log, windows | `.evtx` |  |
| [LUMEN](lumen.md) | npm | Your Browser-based EVTX Companion. | log-analysis, event-log, forensics, visualization | `.evtx` | Full only |
| [LogBoost](logboost.md) | GitHub Release | Convert a variety of log formats to CSV while enriching detected IPs with Geolocation, ASN, DNS, WhoIs, Shodan InternetDB and Threat Indicator matches. | log-analysis, event-log | `.evtx`, `.csv`, `.json` | Full only |
| [MasterParser](masterparser.md) | Git | MasterParser is a powerful DFIR tool designed for analyzing and parsing Linux logs | log-analysis, linux, security-testing | `.log` |  |
| [PowerSiem](powersiem.md) | Git | PowerSiem shows new Sysmon events in the terminal as they happen, such as started processes, network connections and created files. | event-log, monitoring, dynamic-analysis, powershell, windows |  |  |
| [ToolAnalysisResultSheet](toolanalysisresultsheet.md) | Git | This repository summarizes the results of examining logs recorded in Windows upon execution of the 49 tools which are likely to be used by the attacker that has infiltrated a network. | forensics, documentation, security-testing | `.evtx` |  |
| [YAMAGoya](yamagoya.md) | GitHub Release | Yet Another Memory Analyzer for malware detection and Guarding Operations with YARA and SIGMA | yara, detection-rules | `.yar`, `.yara` | Full only |
| [Zircolite](zircolite.md) | GitHub Release | Zircolite is a standalone SIGMA-based detection tool for EVTX, Auditd, Sysmon for linux, XML or JSONL,NDJSON Logs | log-analysis, sigma, detection, incident-response | `.evtx`, `.json`, `.xml`, `.jsonl` |  |
| [chainsaw](chainsaw.md) | GitHub Release | Rapidly Search and Hunt through Windows Forensic Artefacts | log-analysis, incident-response, sigma, detection | `.evtx` |  |
| [dfir-toolkit](dfir-toolkit.md) | Cargo | The dfir-toolkit is a collection of command-line tools for digital forensics and incident response (DFIR) tasks. It includes various utilities for analyzing log files, registry hives, prefetch files and other artifacts commonly encountered in DFIR investigations. | forensics, timeline, log-analysis, event-log, registry, filesystem | `.evtx`, `.reg`, `.dat`, `.lnk`, `.pf`, `.zip` |  |
| [evtx](evtx.md) | Python | python-evtx parses Windows event log (EVTX) files and includes scripts such as evtx_dump.py for dumping records as XML. | log-analysis, event-log, windows, library | `.evtx` |  |
| [evtx_dump](evtx-dump.md) | GitHub Release | A Fast (and safe) parser for the Windows XML Event Log (EVTX) format | log-analysis, event-log, windows | `.evtx` |  |
| [flatten_json](flatten-json.md) | Python | Flatten JSON objects | python, json | `.json` |  |
| [fx](fx.md) | GitHub Release | fx is a terminal JSON viewer and processor. | json, data-processing, visualization | `.json`, `.jsonl` |  |
| [gron](gron.md) | GitHub Release | gron makes JSON greppable by transforming it into discrete assignments that can be easily searched and filtered using standard command-line tools. | json, data-processing, search | `.json` |  |
| [hayabusa](hayabusa.md) | GitHub Release | Hayabusa (隼) is a sigma-based threat hunting and fast forensics timeline generator for Windows event logs. | log-analysis, event-log, sigma, detection, timeline, incident-response | `.evtx` |  |
| [hayabusa-rules](hayabusa-rules.md) | Git | Curated Windows event log Sigma rules used in Hayabusa and Velociraptor. | event-log, detection-rules, sigma | `.evtx` |  |
| [takajo](takajo.md) | GitHub Release | Takajō (鷹匠) is a Hayabusa results analyzer. | log-analysis, timeline | `.jsonl` |  |
| [toolong](toolong.md) | Python | Toolong is a terminal viewer, tailer and analyzer for log files, including large and JSON lines logs. | log-analysis, tui | `.log`, `.txt` |  |