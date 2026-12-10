# OS / Windows

| Tool | Source | Description | Tags | File Extensions | Profiles |
| --- | --- | --- | --- | --- | --- |
| [API Monitor](api-monitor.md) | HTTP | API Monitor is a tool for monitoring Windows API calls. | reverse-engineering, api-tracing, dynamic-analysis | `.exe`, `.dll` |  |
| [BlueTuxedo](bluetuxedo.md) | Git | A tiny tool built to find and fix common misconfigurations in Active Directory-integrated DNS. Licensed under the Commons Clause, which forbids selling it. | windows, network-analysis, dns |  |  |
| [CimSweep](cimsweep.md) | Git | CimSweep is a suite of CIM/WMI-based tools that enable the ability to perform incident response and hunting operations remotely across all versions of Windows. | windows, forensics |  |  |
| [Fibratus](fibratus.md) | GitHub Release | Adversary tradecraft detection, protection, and hunting | windows, monitoring | `.etl` | Full only |
| [Jumplist Browser](jumplist-browser.md) | GitHub Release | Automatic/Custom Destinations & LNK (MS-SHLLINK) Browser | windows, forensics, artifact-extraction | `.automaticDestinations-ms`, `.customDestinations-ms`, `.lnk` |  |
| [LnkParse3](lnkparse3.md) | Python | Windows Shortcut file (LNK) parser | windows, forensics, file-analysis | `.lnk` |  |
| [Prefetch Browser](prefetch-browser.md) | GitHub Release | Prefetch Browser is a tool for analyzing Windows Prefetch files, which can provide valuable information about program execution and system activity. | windows, forensics, filesystem | `.pf` |  |
| [ProcDOT](procdot.md) | HTTP | ProcDOT is a visual malware analysis tool for process, file, and network activity. | malware-analysis, visualization, dynamic-analysis | `.csv`, `.log` | Full only |
| [Thumbcacheviewer](thumbcacheviewer.md) | GitHub Release | Thumbcache Viewer - Extract Windows Vista, Windows 7, Windows 8, Windows 8.1, and Windows 10 thumbcache database files. | windows, forensics, metadata | `.db` |  |
| [TotalRecall](totalrecall.md) | Git | This tool extracts and displays data from the Recall feature in Windows 11, providing an easy way to access information about your PC's activity snapshots. | windows, forensics |  |  |
| [mpenginedb_parser](mpenginedb-parser.md) | Git | Forensic parser for Microsoft Defender's MpEngineDb (mpenginedb.db). The database is SQLite with every page RC4 encrypted, so normal SQLite tools can't open it. The parser decrypts it, replays the WAL, carves deleted rows and writes a timeline. The project is new (first commits in November 2026). | forensics, windows, sqlite, decryption, timeline | `.db` |  |
| [psexposed](psexposed.md) | Git | Community-driven PowerShell detection indicators | windows, forensics | `.ps1` |  |
| [recbin](recbin.md) | HTTP | recbin parses Windows Recycle Bin files. | binary-analysis, carving | `.bin` |  |
| [sidr](sidr.md) | GitHub Release | Search Index Database Reporter | browser-forensics, forensics | `.db`, `.sqlite` |  |
| [srum_dump](srum-dump.md) | GitHub Release | A forensics tool to convert the data in the Windows srum (System Resource Usage Monitor) database to an xlsx spreadsheet. | windows, forensics, filesystem | `.dat` |  |
| [usnjrnl](usnjrnl.md) | Cargo | The usnjrnl tool is a command-line utility for parsing Windows UsnJrnl files. It allows you to extract and analyze information from the USN Journal, which is a feature of the NTFS file system that tracks changes to files and directories. This tool can be useful for forensic investigations and understanding file system activity. | filesystem, forensics, ntfs, windows | `.bin` |  |