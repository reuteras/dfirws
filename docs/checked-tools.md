# Checked tools

## 2026-12-21

Reviewed the [dfirws tool definitions at `6830253`](https://github.com/reuteras/dfirws/tree/683025371e7fa5fa9de3af2c9b6466e1fe656a71/resources/download), generated tool docs, open and closed GitHub issues, and upstream documentation. Inclusion here means dfirws defines a tool. Windows Sandbox runtime testing is pending for the proposals.

### New candidates

| Tool | Decision | Reason |
| --- | --- | --- |
| [Masstin](https://github.com/jupyterj0nes/masstin) | [Evaluate #568](https://github.com/reuteras/dfirws/issues/568) | Cross-source authentication timelines and lateral-movement graph analysis. |
| [HEART](https://github.com/MetadataForensics/HEART_by_Metadata_Forensics) | [Evaluate #570](https://github.com/reuteras/dfirws/issues/570) | Dedicated Apple Health and Fitness reports. Installer fit needs checking. |
| [Trivium](https://github.com/sumeshi/trivium) | [Evaluate #569](https://github.com/reuteras/dfirws/issues/569) | Structured log review with nested JSON, annotations and IOC matching. |
| [Vigie](https://github.com/Bouliw/vigie) | [Evaluate #575](https://github.com/reuteras/dfirws/issues/575) | Sigma triage for AI agent and LLM application logs adds coverage beyond the existing event-log tools. |
| [Exhume](https://github.com/forensicxlab/exhume) | [Evaluate #571](https://github.com/reuteras/dfirws/issues/571) | Selected modules could provide APFS and LVM cross-validation. |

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
| regfprobe, dpapiprobe, cimreader and pstprobe | No standalone entries. Deferred while DLEAPP integration is evaluated. |
| mmkv-parser, hive-parser, cblite-parser and sqlite-wal | No standalone entries. Revisit when a case workflow needs standalone access to these app data stores. |
| exoprobe, chromiumcacheprobe, mediacarve, heicreader and c2pareader | No standalone entries. Revisit when a media workflow calls for a specific parser. |
| Known-data logger for Android, known-data logger for iOS and appwalk | Absent. Phone-side test collection and app documentation workflows sit outside the current Windows Sandbox inventory. |
| LEAPP quality kit | Absent. Upstream artifact review and QA tooling. |
| Homebrew tap and Scoop bucket | Absent. Upstream distribution channels. dfirws currently downloads LEAPP release assets directly. |
