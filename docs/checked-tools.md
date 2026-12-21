# Checked tools

## 2026-12-21

Reviewed the [dfirws tool definitions at `6830253`](https://github.com/reuteras/dfirws/tree/683025371e7fa5fa9de3af2c9b6466e1fe656a71/resources/download), generated tool docs, open and closed GitHub issues, and upstream documentation. Inclusion here means dfirws defines a tool. Windows Sandbox runtime testing is pending for the proposals.

### New candidates

| Tool | Decision | Reason |
| --- | --- | --- |
| [Masstin](https://github.com/jupyterj0nes/masstin) | [Deferred #568](https://github.com/reuteras/dfirws/issues/568) | Deferred for now. EvtxECmd and Timeline Explorer cover the current authentication-log extraction and timeline review workflows. |
| [HEART](https://github.com/MetadataForensics/HEART_by_Metadata_Forensics) | [Deferred #570](https://github.com/reuteras/dfirws/issues/570) | Deferred for now. iLEAPP already covers Apple Health artifacts. |
| [Trivium](https://github.com/sumeshi/trivium) | [Not needed at the moment #569](https://github.com/reuteras/dfirws/issues/569) | Structured log review with nested JSON, annotations and IOC matching. |
| [Vigie](https://github.com/Bouliw/vigie) | [Not needed at the moment #575](https://github.com/reuteras/dfirws/issues/575) | Sigma triage for AI agent and LLM application logs. |
| [Exhume](https://github.com/forensicxlab/exhume) | [Deferred #571](https://github.com/reuteras/dfirws/issues/571) | Deferred for now. Sleuth Kit and Autopsy cover the current disk and filesystem inspection workflows. |

### LEAPPs and LAVA

Scope covers the apps, supporting tools, and package channels named in the [2026 year-in-review](https://leapps.org/blog-post?post=2026-12-18-leapps-and-lava-2026-in-review).

| Tool | dfirws status |
| --- | --- |
| ALEAPP and iLEAPP | Defined with CLI and GUI shortcuts. The current upstream Windows assets fail the existing filename filters. [#572](https://github.com/reuteras/dfirws/issues/572) tracks the update. |
| GLEAPP | Included for media triage. The previous request was completed in [#430](https://github.com/reuteras/dfirws/issues/430). |
| RLEAPP, VLEAPP, DLEAPP and LAVA | Absent. [#573](https://github.com/reuteras/dfirws/issues/573) tracks evaluation. |
| Batch LEAPP | Absent. [#574](https://github.com/reuteras/dfirws/issues/574) tracks evaluation. |
| LEAPP Launcher | Absent. Deferred because dfirws manages downloads, updates and shortcuts. |
| qnxprobe and ewfprobe | No standalone entries. Upstream bundles them with VLEAPP. Revisit standalone packaging if a workflow needs direct use outside the parsers. |
| pstprobe | [#587](https://github.com/reuteras/dfirws/issues/587). DLEAPP v2026.5.1 bundles pstprobe for Outlook reporting. DFIRWS exposes the same source through a separate Email entry and Explorer actions for PST/OST file information and checksum verification. |
| regfprobe, dpapiprobe and cimreader | No standalone entries. Deferred while DLEAPP integration is evaluated. |
| mmkv-parser, hive-parser, cblite-parser and sqlite-wal | No standalone entries. Revisit when a case workflow needs standalone access to these app data stores. |
| exoprobe, chromiumcacheprobe, mediacarve, heicreader and c2pareader | No standalone entries. Revisit when a media workflow calls for a specific parser. |
| Known-data logger for Android, known-data logger for iOS and appwalk | Absent. Phone-side test collection and app documentation workflows sit outside the current Windows Sandbox inventory. |
| LEAPP quality kit | Absent. Upstream artifact review and QA tooling. |
| Homebrew tap and Scoop bucket | Absent. Upstream distribution channels. dfirws currently downloads LEAPP release assets directly. |

### Previous issue reviews

Reviewed all 191 open and closed issues numbered below #568, excluding pull requests. This section records tools with open follow-up, prior decisions worth preserving, and cases where the current inventory resolves an older request. Historical closure reasons come from the linked issues. Current coverage was checked against the download and install definitions, the generated tool index, and the changelog at `6830253`.

| Tool | Previous issue | Current status |
| --- | --- | --- |
| IRTEX | [#528](https://github.com/reuteras/dfirws/issues/528) | Watching. The newest release is v0.2.0-alpha. The existing issue waits for a beta. |
| STViewer | [#452](https://github.com/reuteras/dfirws/issues/452) | Watching for maintenance. v0.1.1 remains the latest release, dated 2026-11-03. dfirws already offers PST Walker. |
| pymsi | [#411](https://github.com/reuteras/dfirws/issues/411) | Open evaluation. The Python MSI reader would complement the included lessmsi and msidump. |
| OneDriveExplorer | [#115](https://github.com/reuteras/dfirws/issues/115) | Worth revisiting. The issue records a v2 branch addition. The current inventory has no entry, and upstream ships ODE.zip in its December 2026 release. |
| QELP and qelp-ir-triage-esxi | [#120](https://github.com/reuteras/dfirws/issues/120), [#112](https://github.com/reuteras/dfirws/issues/112) | Worth revisiting QELP for ESXi logs. The issue records a v2 branch addition, and upstream offers QELP.exe in v1.0.3. Neither tool appears in the current inventory, and the ESXi triage extension was deferred. |
| ForensicTimeliner | [#579](https://github.com/reuteras/dfirws/issues/579), [#110](https://github.com/reuteras/dfirws/issues/110) | Deferred for now. Version 2.3 uses the [CC BY-NC 4.0 license](https://github.com/acquiredsecurity/forensic-timeliner/blob/v2.3/LICENSE), and there is currently no server available for the output. |
| jsdeob-workbench | [#206](https://github.com/reuteras/dfirws/issues/206) | Closed proposal, absent from the current inventory. The issue gives no disposition beyond closure. |
| freelawproject/x-ray | [#190](https://github.com/reuteras/dfirws/issues/190) | Closed proposal, absent from the current inventory. Revisit for PDF redaction review if needed. |
| minusone and pdf_object_hashing | [#116](https://github.com/reuteras/dfirws/issues/116), [#118](https://github.com/reuteras/dfirws/issues/118) | Both issues record v2 branch additions. Neither appears in the current inventory. |
| MpEngineDb_SQLECmd | [#473](https://github.com/reuteras/dfirws/issues/473) | Deferred in the issue. The underlying mpenginedb_parser is included. The wrapper adds SQLECmd-style output and had no stated SQLECmd test. |
| Regipy Rust backend | [#559](https://github.com/reuteras/dfirws/issues/559) | The optional extra is already installed. The issue deferred changing the dfirws CLI and MCP integration until upstream supports selecting the backend. |
| Forensia, Mulder and Trudi | [#425](https://github.com/reuteras/dfirws/issues/425) | Forensia was deferred over its Python 3.14 and local-model requirements at review. Mulder and Trudi were skipped over Linux host requirements. Marimo Pair was added. |
| Elastic agent skills | [#315](https://github.com/reuteras/dfirws/issues/315) | Deferred because the required Elastic CLI had only Linux builds at review. YARA Rule Skill was added. |
| PE-Import-Analyzer | [#306](https://github.com/reuteras/dfirws/issues/306), [#409](https://github.com/reuteras/dfirws/issues/409) | Passed over because hacksguard covers the same PE import triage and was added. |
| Reko, sqlite-scanner, file-forensic and mquire | [#205](https://github.com/reuteras/dfirws/issues/205), [#200](https://github.com/reuteras/dfirws/issues/200), [#285](https://github.com/reuteras/dfirws/issues/285), [#283](https://github.com/reuteras/dfirws/issues/283) | Closed as not planned. No current entries. |
| Jumplist Parser | [#113](https://github.com/reuteras/dfirws/issues/113) | Deferred because dfirws already had Jump List tools. Jumplist Browser is in the current inventory. |
| RegRipper 4.0 | [#81](https://github.com/reuteras/dfirws/issues/81), [#305](https://github.com/reuteras/dfirws/issues/305) | Removed over upstream usage rules. |
| gostringungarbler | [#188](https://github.com/reuteras/dfirws/issues/188) | Removed after upstream archived the project, as recorded in the changelog. |
| Decompyle++, uncompyle6 and Origami | [#106](https://github.com/reuteras/dfirws/issues/106), [#210](https://github.com/reuteras/dfirws/issues/210) | The Decompyle++ proposal was deferred at the time, and dfirws later built pycdc. The REMnux review passed over uncompyle6 and Origami and added APKiD and pyinstxtractor-ng. |
| DeTTECT and Mobile Verification Toolkit | [#103](https://github.com/reuteras/dfirws/issues/103), [#32](https://github.com/reuteras/dfirws/issues/32) | The earlier reviews cited Docker for DeTTECT and unsupported native Windows operation for MVT. |
| PcapPlusPlus, Plaso, Blint and jnv | [#8](https://github.com/reuteras/dfirws/issues/8), [#23](https://github.com/reuteras/dfirws/issues/23), [#76](https://github.com/reuteras/dfirws/issues/76), [#56](https://github.com/reuteras/dfirws/issues/56) | The issues cite limited use for PcapPlusPlus and build dependencies for the other three. No current entries found. |
| ViperMonkey and Nimfilt | [#75](https://github.com/reuteras/dfirws/issues/75), [#79](https://github.com/reuteras/dfirws/issues/79) | ViperMonkey's Python port failed dependency compatibility checks. Nimfilt was deferred because it is for IDA. |
| Segugio and WhoYouCalling | [#89](https://github.com/reuteras/dfirws/issues/89), [#86](https://github.com/reuteras/dfirws/issues/86) | Deferred in issue comments. No current entries found. |
| PowerToys | [#95](https://github.com/reuteras/dfirws/issues/95), [#96](https://github.com/reuteras/dfirws/issues/96) | Earlier Windows Sandbox compatibility concern. No current entry found. |
| mitmproxy and Maltego | [#87](https://github.com/reuteras/dfirws/issues/87), [#50](https://github.com/reuteras/dfirws/issues/50) | Closed proposals. No current entries or explicit dispositions found. |
| ImportExcel | [#62](https://github.com/reuteras/dfirws/issues/62) | Included in the PowerShell module download. |
| rat_king_parser and NppMarkdownPanel | [#71](https://github.com/reuteras/dfirws/issues/71), [#91](https://github.com/reuteras/dfirws/issues/91) | Historical addition recorded in the changelog or issue. No active packaging found in the definitions reviewed. DSpellCheck and LibreOffice dictionaries from the same Notepad++ issue still have entries. |
| jless | [#43](https://github.com/reuteras/dfirws/issues/43) | Previously deferred over Windows support. fx and gron from the same issue are in the current inventory. |
| Chocolatey | [#2](https://github.com/reuteras/dfirws/issues/2) | No Chocolatey definition found. The requested Detect It Easy tool is already packaged through GitHub Releases. |
| MailView | [#64](https://github.com/reuteras/dfirws/issues/64) | Included as MiTeC Mail Viewer in the current HTTP download definitions, despite the older decision to skip it. |
| PQSee, MaldocTrace, USBHawk, irmind, Stratoshark and juntei | [#527](https://github.com/reuteras/dfirws/issues/527), [#494](https://github.com/reuteras/dfirws/issues/494), [#472](https://github.com/reuteras/dfirws/issues/472), [#471](https://github.com/reuteras/dfirws/issues/471), [#468](https://github.com/reuteras/dfirws/issues/468), [#462](https://github.com/reuteras/dfirws/issues/462) | Confirmed in current definitions. Stratoshark is on demand. |
| CellStream and other Wireshark profiles | [#525](https://github.com/reuteras/dfirws/issues/525), [#526](https://github.com/reuteras/dfirws/issues/526) | Included through the Wireshark installer, including TCP, VoIP, WLAN, and security profiles. |
| EventHawk, FilterForge, SmartDeblur and forensic-webhistory | [#389](https://github.com/reuteras/dfirws/issues/389), [#318](https://github.com/reuteras/dfirws/issues/318), [#317](https://github.com/reuteras/dfirws/issues/317), [#291](https://github.com/reuteras/dfirws/issues/291) | Confirmed in current definitions. |
| GhidrAssistMCP and Regipy MCP | [#211](https://github.com/reuteras/dfirws/issues/211) | Both have current integration. Radare2 is packaged and the configured radare2 MCP integration uses r2mcp. |
| FLARE-VM and ashemery/malware-tools | [#12](https://github.com/reuteras/dfirws/issues/12), [#68](https://github.com/reuteras/dfirws/issues/68) | Broad source lists for discovery. The issues do not identify a specific outstanding tool. |
