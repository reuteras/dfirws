# Changelog

This changelog is for changes affecting the usage of the **dfirws** sandbox. Most updates to installed tools will not be listed here.

## 2026-12-30

- Terminal windows opened from the right-click menu and the shortcuts in the **dfirws** folder have the same `PATH` as other terminal windows, so all tools can be run by name.
- **findtool** lists the right-click actions when you search for a file extension (`findtool m4a` or `findtool -Extension .m4a`), and accepts `*.m4a`.
- More right-click entries:
  - The tools for `.exe` and `.dll` also for `.scr`, `.com`, `.cpl` and `.ocx`.
  - **Indicators** for `.cmd`, `.htm`, `.psd1`, `.psm1`, `.py`, `.sh` and `.wsf`.
  - **decode-vbe.py** shows the source of encoded scripts (`.vbe` and `.jse`) and saves it as a text file in `readwrite`.
  - The Office tools for the slide shows `.ppsx`, `.ppsm` and `.pps`.
  - **sidr** for the Windows Search index (`.edb`), **7-Zip** for `.tgz` and **minidump** for `.mdmp` and `.hdmp`.
- File types that only have tools installed on demand, such as `.vhdx`, `.qcow2`, `.mem` and `.kml`, have an **Install** entry in the right-click menu. It installs the tool, and the entry is then replaced by the actions of the tool.
- **findtool**, the environment report and the documentation now include CanaryTokenScanner, defender-dump, hash-id, Kanvas, mvt, notebook-navigator, parseusbs, PowerSiem, shellconv, sigs.py, smtpsmug and SQLiteWalker, which were installed but not listed. `mvt-ios`, `mvt-android`, CanaryTokenScanner and smtpsmug also have shortcuts.
- New right-click entry **CanaryTokenScanner** for Office documents, `.pdf`, `.eml` and folders. It finds canary tokens and other addresses that a document contacts, without opening it.
- Removed `dfirws-install.ps1 -ForensicTimeliner`, which did not work since the tool is no longer downloaded.
- The shortcuts on the desktop and in the Start menu are created when you run `downloadFiles.ps1` and only unpacked when the sandbox starts, which makes the start lighter.
- The shortcuts for ares, chepy, CyberChef, h2 database and name-that-hash start the tool instead of an empty terminal.
- The folder `Utilities\Crypto` is now part of `Utilities\Cryptography`, `Forensics\Zimmerman` and `Incident Response`, which were empty, are gone, and some shortcuts have moved to the folder of their category.
- New shortcuts to install API Monitor, QEMU, Ruby and WinDbg. The shortcuts to install hashcat, Oh-My-Posh, VeraCrypt and Visual Studio Build Tools disappear when the tool is installed.
- **findtool** also knows evt2sigma, OpenSSL, pe2pic, Pygments and `dfirws-install.ps1`.
- `protodump` and `nvim` are found in PATH again, and the shortcuts for `email-analyzer.py` and `dotnetfile_dump.py` work.
- Removed shortcuts to programs that are not installed: LogParser, es4forensics and pydisasm.
- The environment report (`$WSDFIR_REPORT`) shows tips, all example commands, file types and right-click actions for each tool, and searches in them. It also shows whether a tool that is installed on demand is installed, lists the ones you can install, and leaves out tools that are not in your profile.
- The right-click menus for `.exe` and `.dll` are split into **Details**, **Code and behavior**, **Extract** and **Open in**. Explorer shows at most 16 entries in one menu.
- Right-click actions for more tools:
  - Programs: binlex, CobaltStrikeScan, dumpbin, go-size-analyzer, GoReSym, hacksguard, Iaito, Malcat, pestudio, radare2, redress, speakeasy, unpy2exe, autoit-ripper and upx.
  - Other files: CaRT (`.cart`), HiddenWave (`.wav`), JupyterLab (`.ipynb`), Mail Viewer (`.eml` and `.msg`), Marp (`.md`), OfficeMalScanner (`.doc`, `.ppt` and `.xls`) and White-Phoenix (`.encrypted`, `.locked` and `.enc`).
- Every command line tool has example commands in **findtool** and the environment report, and wrong instructions for several tools are corrected, such as mkyara, MetadataPlus and CaRT.
- `recbin` starts again. It lacked a library.
- `bazaar`, `yaraify` and `shodan` lacked Python packages and did not start. They are now installed with them.
- The [tool pages](https://reuteras.github.io/dfirws/tools/) are updated and show the right-click actions, the install command and what each tool needs.

## 2026-12-29

- New tool [whisper.cpp](https://github.com/ggml-org/whisper.cpp) turns speech into text, offline. Right-click an audio or video file and choose Swedish, English or automatic language detection. The transcript is a lead, not evidence, so check it against the recording.
- New setting `$WHISPER_MODELS` in `dfirws-config.ps1`. The default models take 1.7 GB. Choose other models there, or set it to `@()` to download none. A `dfirws-config.ps1` without the setting gets the default models.
- More right-click entries for audio and video files such as `.m4a`, `.opus`, `.amr` and `.webm`, and new entries to save the sound as WAV and a spectrogram as PNG.
- YARA scans of folders always save their result, also without matches, and are listed in Case Results.
- VLC no longer asks about privacy and network access at the first start.

## 2026-12-23

- New right-click menu **dfirws - Investigate** for files and folders. For a file it shows the real type, hashes, Mark of the Web, warnings (wrong or double extension) and matching tools. For a folder it groups the files by kind of evidence in a suggested order of work. It does not open or run the evidence. The signature is only checked with `Invoke-Investigation.ps1 <file> -CheckSignature`.
- **findtool** matches every word (`findtool deobfuscate javascript`), knows common synonyms (`eventlog`, `lateral movement`) and puts the best matches first. `findtool -Path <file>` recognizes files by content and name, also without an extension, and `-Json` returns JSON.
- New right-click entries: **Indicators** for `.bat`, `.hta`, `.html`, `.ps1`, `.reg` and `.vbs`, **olevba** for `.vbs`, **regipy** for `.hve` and **Display as JSON** for `.plist`.
- New script `scripts\Invoke-SandboxTest.ps1` for development. It keeps an offline sandbox open and runs menu, shortcut and fixture tests or single commands in it, without a full `-Verify`. See *Faster tests in a running sandbox* in the README.
- `downloadFiles.ps1` closes only the build sandbox it opened, if it can identify its window, and does not run at the same time as a test sandbox.
- `sync_to_usb.ps1` updates the sync scripts on the USB drive from the workspace and restarts if it was itself updated. Copy the new version to the drive by hand once.
- Fixed the right-click menu **box-js**, which stopped with `dynamicOnclickHandlers is not defined` for every script. On the command line, run `box-js` with `--prepended-code default`.

## 2026-12-21

- New setting `WSDFIR_WIRESHARK_PROFILES` in `config.txt`. It is `Yes` by default, so `dfirws-install.ps1 -Wireshark` installs the Wireshark profiles that come with **dfirws** as before. Set `$WSDFIR_WIRESHARK_PROFILES="No"` in `local\config.txt` to only install your own profiles from `local\wireshark\profiles`. A `config.txt` without the setting works as `Yes`.

## 2026-12-15

- Added [PQSee](https://pqsee.com) from NCSA. It finds post-quantum and hybrid key exchanges and algorithms in TLS, QUIC, SSH and DNSSEC in packet captures and Zeek logs, and writes CSV reports. Right-click a `.pcap` or `.pcapng` file, or run `pqsee.exe analyze <capture> <output folder> --summary`.
- `dfirws-install.ps1 -Wireshark` installs Wireshark configuration profiles. Select a profile by clicking the profile name in the lower right corner of the Wireshark window. The profiles are:
    - The Wireshark 5.x suites from [CellStream](https://www.cellstream.com/wireshark-profiles-repository/): TCP Analysis (troubleshooting, timing, sequence and SACK analysis), VoIP (SIP, SDP, RTP, RTCP, QoS and MGCP), WLAN (including Security & Authentication) and DHCP, and the Better Default, DNS and SMB profiles.
    - Security, JA4+, TLS, HTTPS and TLS, QUIC with decryption, HTTP, DHCPv4, ARP, ICMP, USBPcap, Check Point, TCP Delta Time, WLAN Detail Security and Better Default with Redaction from [amwalding/wireshark_profiles](https://github.com/amwalding/wireshark_profiles). The other profiles in that repository are in `C:\git\wireshark_profiles` and can be added with *Edit > Configuration Profiles > Import > From Zip File*.
    - ICS/OT profiles for AMS, BACnet, CIP (EtherNet/IP), DNP3, Modbus/TCP, NTP, OPC UA, Profinet and S7Comm from [ICS-OT_wireshark_profiles](https://github.com/DhaeyerWolf/ICS-OT_wireshark_profiles) (not in the Basic profile).
- Profiles you already have with the same name are kept. A profile archive with files that are not plain text is skipped, and folder and TLS key log paths from the authors' computers are removed.
- New Wireshark profile **dfirws DFIR** for incident response and malware traffic analysis, installed by `dfirws-install.ps1 -Wireshark`. It has columns for UTC time, ports, HTTP host or TLS server name (SNI), URI, User-Agent, JA4 and GeoIP country, no name resolution, and filter buttons grouped in menus: Web (the basic Unit 42 web filters), Hosts, DNS, Files, Credentials, Lateral, Ports and Stream. Tagging rules mark Windows executables, cleartext credentials, TLS without SNI, HTTP to IP addresses, script and tool user agents, long DNS names and connections to unusual ports (filter button *Tags*).
- The incident response profiles from the [Wireshark for Incident Response and Threat Hunting](https://github.com/themikewylie/wireshark) workshop (IR-Hunting, GeoIP, HAFNIUM, DNS, HTTP, HTTPs, ICMPv4 and SMB) are installed with *IR Workshop -* in front of the name.
- Your own Wireshark profiles in `local\wireshark\profiles` are installed too.
- Coloring rules and filter buttons in the older profiles that Wireshark 5 cannot use are fixed when they are installed: sets get commas (`{80, 443}`), numbers get a leading zero (`0.5`), and the rules for `systemd_journal` (moved to Stratoshark) and the old `checksum_bad` fields are removed.

## 2026-12-11

- Text files (`.md`, `.txt`, `.json` and the other editor extensions) open in the editor chosen with `WSDFIR_TEXT_EDITOR` in `config.txt` (`nvim` or `notepad_plus_plus`) again, without Windows asking which app to use. The chosen editor is installed even if `WSDFIR_NEOVIM` or `WSDFIR_NOTEPAD` is `No`.
- `test-context-menus.ps1` writes everything to `Desktop\readwrite\context-menu-test\`: the extracted samples and, for each run, a folder with `results.csv`, the logs and the files the tools create. Remove that folder to clean up.

## 2026-12-10

- The right-click menus are now tested with `test-context-menus.ps1` in `Documents\tools\utils`. It checks that every menu entry points to an existing program and with `-Run` runs each entry against a sample from [dfirws-sample-files](https://github.com/reuteras/dfirws-sample-files), with the results in `Desktop\readwrite\context-menu-test-<time>\results.csv`. See the README section *Right-click menus* for how to report problems.
- Fixed right-click menus: **hayabusa** uses `dfir-timeline` (hayabusa 4.5 removed `csv-timeline` and `json-timeline`), **lessmsi (list files)** lists the files instead of showing the help, and **pst-extract.py** opens the PST read-only so it works on files in read-only folders.
- The **PacketCircle** plugin is installed for Wireshark 5.0 when you run `dfirws-install.ps1 -Wireshark`.
- Downloads from GitHub releases are checked against the SHA256 published for the file (the GitHub digest or a `.sha256`/`checksums.txt` file in the release). A download with the wrong checksum is rejected and the earlier version is kept.
- `-Verify` no longer reports Stratoshark as missing.

## 2026-12-09

- **Loki** is replaced by [Loki-RS](https://github.com/Neo23x0/Loki-RS), the Rust successor. Install it with `dfirws-install.ps1 -Loki` as before and scan with `loki.exe --folder <path> --no-procs`. It uses the YARA Forge core rules it ships with instead of signature-base.
- **binlex** is updated to version 2 (release candidate), which also adds the helpers `blhash`, `blimage`, `blyara`, `blpdb`, `blrizin`, `blelfsym` and `blmachosym`.
- Removed the archived `legacy-sigmatools` (use `sigma-cli` with the pySigma backends) and the archived `gostringungarbler`.
- Desktop folders: `Malware tools` is merged into `Malware Analysis` (with ClamAV, Cobalt Strike and Gootloader tools), `DidierStevens` moved to `Malware Analysis\DidierStevens`, `Logs` to `Files and apps\Log`, `Cloud` and csvkit to `Utilities`, bmc-tools to `Forensics` and PolarProxy to `Network`. The Python 3 shortcut is now in `Programming\Python`.

## 2026-12-08

- New command **findtool** to search the tool metadata by keyword, tag or file extension, for example `findtool evtx`, `findtool -Extension .pcap` or `findtool -Tag sigma`. It shows a short description, how to run or install the tool and which right-click menus it has.
- `dfirws-install.ps1 -List` (or `dfirws-install.ps1` without options) lists all tools that can be installed with a description and whether they are already installed.
- Added [MaldocTrace](https://github.com/debugactiveprocess/MaldocTrace), which analyzes malicious Office documents, RTF, OneNote and emails without running them. It emulates VBA and Excel 4.0 macros and gives a verdict and IOCs. Run `maldocTrace analyze <file>` or use the right-click menu on Office files, `.rtf`, `.one`, `.eml` and `.msg`.
- Added [IRMind](https://github.com/ns2switch/irmind), a terminal assistant for incident investigations with a signed chain of custody, and the [irmind-skills](https://github.com/ns2switch/irmind-skills) methods in `C:\git\irmind-skills`. Run `irmind demo` for an offline walkthrough. Asking a model needs the network sandbox and an API key.
- Removed the unrelated `peutils` package from PyPI from the default Python environment. It replaced the `peutils` module that comes with pefile, so `import peutils` now gives pefile's PEiD signature matching (`peutils.SignatureDatabase`) again.

## 2026-12-04

- Wireshark is now downloaded from wireshark.org with the version from the release tags on [GitLab](https://gitlab.com/wireshark/wireshark) instead of from winget, so new versions are available sooner. This updates Wireshark to 5.0. The PacketCircle plugin is installed for Wireshark 5.0 too (v.0.6.1 and later ship a plugin for 5.0).
- Added [Stratoshark](https://stratoshark.org/), the Wireshark sibling for system call captures from sysdig and Falco and logs such as AWS CloudTrail. Install it with `dfirws-install.ps1 -Stratoshark` or the shortcut in `OS\Linux`.
- The Visual C++ Redistributable is now the Visual Studio 2026 version (14.52), which Wireshark 5.0 and Stratoshark need. Run `.\downloadFiles.ps1 -Http` to download it as `downloadscredist_18_x64.exe`.

## 2026-11-27

- Added [juntei](https://github.com/Yamato-Security/juntei), a Windows forensic artifact parser from Yamato Security, [usbhawk](https://github.com/aakashraman/usbhawk) for USB forensics and [mpenginedb_parser](https://github.com/Protokol-7/mpenginedb_parser) for the Microsoft Defender `mpenginedb.db`. All three are new projects, so expect changes. Start juntei and usbhawk from the shortcuts in `Forensics` and mpenginedb_parser from `OS\Windows`.

## 2026-11-04

- Zircolite is now the release binary in `C:\Tools\zircolite` instead of a Python venv. The binary includes the compiled flattening kernel, which is more than twice as fast, and no longer breaks the Python sandbox when its dependencies change. Run `Zircolite.exe` instead of `zircolite.ps1`, and `venv.ps1 -zircolite` is removed. Rulesets are in `C:\Tools\zircolite\rules`.

## 2026-10-30

- Added [GLEAPP](https://github.com/abrignoni/GLEAPP) for triage of large sets of images and video. Start it from the shortcuts in `Utilities\Media`.
- The verify sandbox (`-Verify`) now checks that Ghidra and all jar files run with the installed Amazon Corretto. The report is written to `log\java-tools.txt` and `log\java-tools.csv`.
- The same report lists the Ghidra extensions in `C:\Tools\ghidra_extensions` that are not built for the installed Ghidra version. Ghidra will not install them. dfirws follows the latest Ghidra, so these are listed as a note and not as an error.
- The verify sandbox also checks that all Python venvs match the Python they use, and reports which packages block moving to Python 3.12, 3.13 and 3.14. The report is written to `log\python-tools.txt` and `log\python-tools.csv`. Run `.\scripts\Get-PythonToolVersions.ps1 -CheckPyPI` on the host to also check if the latest release of each blocking package on PyPI supports the newer Python.
- The .NET 9 runtime is no longer downloaded or installed since no tool needs it. YAMAGoya is .NET 9 but self-contained.
- The .NET check in the verify sandbox now checks against the runtimes that are installed instead of a fixed list.
- Fixed downloads that kept the old file when the URL changed, which left Amazon Corretto 21 in place after the switch to Corretto 25.
- Added `.\downloadFiles.ps1 -Basic` to only update the runtimes, build tools and installers in `basic.ps1`, such as Java, Python and Ghidra.
- ZAP now uses the cross-platform release, installed to `C:\Program Files\ZAP`, since the Windows installer can't run unattended on Java 25. Run `dfirws-install.ps1 -ZAProxy` as before and start ZAP from the shortcut, not from the command line.
- Removed `EfsInfo64.exe` since it is no longer part of the Sysinternals Suite.
- 25 Python tools moved from Python 3.11 to 3.13, such as `scapy`, `hachoir`, `litecli` and `ptpython`. Profiles that exclude Python 3.13 keep them on 3.11.

## 2026-10-27

- Fixed a corrupt `uv.exe` that broke the Python sandbox. `downloadFiles.ps1` now only extracts the newest uv release and removes older downloads.
- Removed the URLhaus ClamAV signatures (`urlhaus.ndb`) since abuse.ch now requires an Auth-Key to download them.

## 2026-10-26

- The Zimmerman tools are now downloaded and synced in a separate build sandbox, so the host no longer needs the .NET 10 runtime.
- KAPE is updated in the same sandbox if `local\kape.zip` exists. `-Kape` now also runs the Zimmerman download.
- The .NET 6 runtime is no longer downloaded or installed since no tool needs it.
- The verify sandbox (`-Verify`) now checks that all .NET programs have the runtime they need. The report is written to `log\dotnet-tools.txt` and `log\dotnet-tools.csv`.

## 2026-10-24

- Added the .NET 10 Desktop Runtime. The Zimmerman tools now use the .NET 10 builds since .NET 9 builds are no longer published. The .NET 8 and 9 runtimes are still installed.

## 2026-10-16

- opencode is updated to version 2 and is now installed from the `@opencode/cli` npm package instead of `opencode-ai`.

## 2026-10-15

- `pst-extract` now saves every attachment of a message. Before only the last attachment was saved and messages without attachments caused a crash.

## 2026-10-10

- Restored debloat since the repository is available on GitHub again.

## 2026-10-08

- HTML files (`.html` and `.htm`) now always open in Edge. `.html` is no longer opened in the text editor by default, use the right-click menu to edit it.
- New option `-VerifyOnSuccess` for `downloadFiles.ps1` that only starts the verify sandbox if the downloads finished without errors or warnings.
- Removed forensic-timeliner since the repository is no longer available on GitHub.

## 2026-09-16

- Added [hacksguard](https://github.com/Rhacknarok/hacksguard)
- Added [forensic-webhistory](https://github.com/acquiredsecurity/forensic-webhistory)
- Added [EventHawk](https://github.com/Mihir-Choudhary/EventHawk) (own venv, use `eventhawk.ps1`)
- Added [pycdc](https://github.com/zrax/pycdc) (built in the MSYS2 sandbox)
- Added [pyinstxtractor-ng](https://github.com/pyinstxtractor/pyinstxtractor-ng)
- Added [APKiD](https://github.com/rednaga/APKiD)
- Added [filterforge](https://github.com/cloudflare/filterforge) (first tool running on Python 3.13)
- Python 3.13 is now installed in the sandbox next to 3.11 so tools can be moved to newer Python versions one by one.
- Usage and Tips documentation added for all tools in the wiki.

## 2026-06-09

There is a new option to have a link on the sandbox desktop to `CHANGELOG.md` file showing updated versions of installed tools. This is updated tools after running the `downloadFiles.ps1` script. The file is always generated and to have it on the desktop make sure you change the default of `No` for this setting to `Yes`:

```bash
# Show a CHANGELOG.md shortcut on the sandbox Desktop.
# The changelog is always generated in downloads/CHANGELOG.md by downloadFiles.ps1.
# Set to "Yes" to place a shortcut to it on the Desktop.
$WSDFIR_CHANGELOG="No"

Obsidian has a new plugin, Notebook Navigator, that can be used instead of Calendar and also adds many other functions.
```

## 2026-03-30

Now the default timezone is set to UTC by default.

Added 

- [https://github.com/lucasg/Dependencies](https://github.com/lucasg/Dependencies)
- [https://github.com/y-vladimir/smartdeblur](https://github.com/y-vladimir/smartdeblur)

## 2026-03-13

- Removed RegRipper4.0 and Events-Ripper due to README for RegRipper4.0 stating that it is not allowed to be included in distributions and Events-Ripper being based on RegRipper4.0. If you want to use RegRipper4.0 or Events-Ripper, you can still install them in the sandbox by cloning their GitHub repositories and running the respective tools from the command line.

## 2026-03-12

- Removed Persistencesniper and added [Pyrsistencesniper](https://github.com/Hexastrike/PyrsistenceSniper) instead.

## 2026-03-09

- To get full functionality for ULogViewer the following tools where added:
    - [https://github.com/iFred09/libimobiledevice-windows](https://github.com/iFred09/libimobiledevice-windows)
    - [Android SDK Platform Tools](https://developer.android.com/studio/releases/platform-tools)
    - [Azure CLI](https://azure.microsoft.com/en-us/products/azure-cli/)
- More functions to check before starting to download tools. Now checks for winget and also checking that curl is not an alias.

## 2026-03-06

- Added [ULogViewer](https://github.com/carina-studio/ULogViewer/)
- Added [Resource Hacker](https://www.angusj.com/resourcehacker/)
- Added [ILSpy](https://github.com/icsharpcode/ILSpy)
- Added etl2pcapng to convert ETL files to PCAPNG format
- Added [go-size-analyzer](https://github.com/Zxilly/go-size-analyzer)
- Added [RpcView](https://github.com/silverf0x/RpcView)

Also more fixes to documentation and some of the scripts. The documentation is available at <https://reuteras.github.io/dfirws/>.

## 2026-02-25

- Add [NetworkMiner](https://www.netresec.com/?page=NetworkMiner) by Netresec.

## 2026-02-09

- Start updating the changelog. Lots of changes from 2024-11-12 until now is not listed here.
- Documentation has been changed from using GitHub wiki to using MkDocs. This file is now located in the *docs* folder and will be used to generate the documentation site.

## 2024-11-12

- Add [artemis](https://github.com/puffyCid/artemis)
- Add [godap](https://github.com/Macmod/godap)
- Add [DetectionHistory Parser](https://github.com/jklepsercyber/defender-detectionhistory-parser)
- Add [litecli](https://github.com/dbcli/litecli)

## 2024-10-17

- Add cache for Visual Studio Buildtools and make it available to install in sandbox.
- Add [LogBoost](https://github.com/joeavanzato/LogBoost)

## 2024-10-06

- Add [takajo](https://github.com/Yamato-Security/takajo)
- Add Intel driver for **hashcat**
- Add DSpellCheck and NppMarkdownPanel plugins for **Notepad++**

## 2024-10-05

- Add recbin based on the blog post [Windows RecycleBin Forensics](https://medium.com/@mehrnoush/windows-recyclebin-forensics-a0855b957a31)
- Add capa Explorer Web

## 2024-09-13

- Added Google Earth Pro
- Added [OSFMount](https://www.osforensics.com/tools/mount-disk-images.html)
- Added installers for Tailscale, Wireguard and OpenVPN
- Added [ngrok](https://ngrok.com)

## 2024-09-12

- Added the option *-verify* do `downloadFiles.ps1` to verify that downloads are correct and tool are available in a running sandbox.
- Added [yq](https://github.com/mikefarah/yq/)
- Added [yara-x](https://github.com/VirusTotal/yara-x)
- Added [ffmpeg](https://github.com/BtbN/FFmpeg-Builds) built for Windows
- Added alias `di` for `dfirws-install.ps1` to save typing
- Added [fibratus](https://github.com/rabbitstack/fibratus) - An adversary tradecraft detection, protection, and hunting tool
- Added [SSHniff](https://github.com/CrzPhil/SSHniff) - More information in the authors post, [SSH Keystroke Obfuscation Bypass](https://crzphil.github.io/posts/ssh-obfuscation-bypass/)
- Added [Audacity](https://github.com/audacity/audacity)
- Added [HiddenWave](https://github.com/techchipnet/HiddenWave) repository
- Added [stego-lsb](https://pypi.org/project/stego-lsb/)

## 2024-09-03

- Added MSYS2 compiler and plugin for Visual Studio Code to use it.

## 2024-05-20

- Switch to download release version of Zircolite.

## 2024-05-08

- Download some Obsidian plugins.

## 2024-04-20

- Added repository cvelistV5 that contains CVE information in JSON format.

## 2024-04-03

- Added ZAProxy and Burp Suite

## 2024-04-02

- Added VLC
- Added PowerShell module ImportExcel
- Added DBeaver
- Added GoLang package install and added protodump. **Requires** that you create new .wsb files for it to work!

## 2024-04-01

- Add cvs-stats.py by Didier Stevens
- Added sigs.py

## 2024-03-27

- Added mmdbinspect from Maxmind

## 2024-03-26

- Added Irfanview

## 2024-03-22

- Add Foxit Reader as an installable option for **dfirws-install.ps1**
- Context menu options for .js, .pdf and Office files

## 2024-03-21

- Add [ingestr](https://bruin-data.github.io/ingestr/)
- Start adding more programs to context menus.

## 2024-03-17

- Added Veracrypt
- Added Google magika, AI based version of the file command.
- Added ClamAV. Freshclam is also an option to **downloadFiles.ps1**

## 2024-03-15

- IPinfo.io added as an option to enrichment
- Added helper script to show automation if a file Quarantine.zip exits in the *readonly* folder.
- Content of dfirws folder are now added to the Start menu. Can be disabled.

## 2024-03-13

- Added Chrome, Firefox and Tor browser
- Added Putty
- Added DCode
- Added HFS
- Added Maltego
- Add option to add programs in the dfirws folder to the start menu (enabled in default config)

## 2024-03-08

- Added [malwarebazaar](https://github.com/3c7/bazaar) - a command-line tool to access [MalwareBazaar](https://bazaar.abuse.ch/).
- Also added [malware-bazaar-advanced-search](https://github.com/montysecurity/malware-bazaar-advanced-search) introduced [in this blog](https://montysecurity.medium.com/hunting-cobalt-strike-lnk-loaders-f3c407a991c0)
- Add [pdfalyzer](https://github.com/michelcrypt4d4mus/pdfalyzer)

## 2024-03-05

- Added [peepdf-3](https://github.com/digitalsleuth/peepdf-3) in a separate venv with pyreadline and stpyv8 installed.

## 2024-03-04

- Install full regipy in separate venv
- Add gootloader and Sigma-Rules Git repositories.
- Moved yara-forge rules to *C:\enrichment* from *C:\Data*
- Use **.\downloadFiles.ps1 -Enrichment** instead of **.\enrichment.ps1**

## 2024-02-29

- Add simple script pst-extrac.py to extract msg-files from pst-files. Also save all attachments (added venv aspose).
- Add fx and gron for JSON
- Add gpg4win
- Add BinaryNinja-Free for test
- Split office and email in the dfirws link folder on the desktop

## 2024-02-27

- Add jpterm
- Add toolong (tl)
- Add option to auto hide toolbar (defaults to hide)

## 2024-02-25

- Add plugins to sigma in venv sigma-cli

## 2024-02-19

- Fix capa integration in Ghidra with ghidrathon

## 2024-02-15

- Move configuration files to *local* and defaults to *local\defaults*
- Better handling of fonts and oh-my-posh settings
- Added [tabby.sh](https://tabby.sh)
- Added ruff and shellcheck extensions to Visual Studio Code
- Gollum is not started on boot, only after clicking the link
- Added [rexi](https://github.com/royreznik/rexi) for testing regular expressions
- Added [shodan cli](https://github.com/achillean/shodan-python)
- Added [DC3-MWCP](https://github.com/dod-cyber-crime-center/DC3-MWCP) venv

## 2024-02-09

- Add [MemProcFS](https://github.com/ufrisk/MemProcFS) to sandbox. Also add [Dokany](https://github.com/dokan-dev/dokany).
- It is now possible to create a VM.

## 2024-02-08

- First support for using downloaded files to build a VM with VMware Workstation is done. Documentation will come later.

## 2024-02-01

- Add option to add oh-my-posh and NerdFonts
- Switch venv pySigma to venv sigma-cli
- Autocomplete added for some Rust tools
- Add Rust based tools:  mft2bodyfile and usnjrnl
- Add script to download PowerShell modules
- Add iShutdown to Path
- Always add PersistenceSniper to Path
- Copy AuthLogParser to Program Files
- Updated links to programs in the *dfirws* folder on the desktop. Clicking on links now runs the cli commands to output help information.

## 2024-01-29

- Add more links to the *dfirws* folder on the desktop, now for Sysinternals and Didier Stevens tools. Also more comments to help describe some of the tools. More to come later.

## 2024-01-28

- Links in the *dfirws* folder on the desktop to Zimmerman tools.
- More Zimmerman tools are copied to *Program Files* during sandbox start to be able to write files in their respective installation directory.
- If the **enrichment.ps1** script is used, then **iisGeolocate** will get the latest database from Maxmind.
- Add default configuration for xelfviewer and hasher.
- Move configuration files to *local* directory. Defaults are used if no custom one has been created.
- Fixed script **recaf.bat**
- Fix download and unpack of **pestudio** and **hayabusa**.
- Since the sandbox has no permanent storage the license for most Sysinternal scripts have been accepted. Please read the license and EULA on your regular desktop computer.
- Modify **dfirws-install.ps1** to use **PowerShell** *switch* statements instead of custom *--switch* statements. Now it is possible to use tab-complete and also to list options by running **Get-Help dfirws-install.ps1**.

## 2024-01-26

- Add Visual Studio dumpbin tools via the repository [Delphier/dumpbin](https://github.com/Delphier/dumpbin).

## 2024-01-24

- Move **Malcat** from *C:\Tools* to C:\Program files* since the program writes data and configuration to the installation directory.
- Add the GitHub repository [TrimarcJake/BlueTuxedo](https://github.com/TrimarcJake/BlueTuxedo.git).
- Add Python venv with [clearbluejar/ghidrecomp](https://github.com/clearbluejar/ghidrecomp).

## 2024-01-22

- **Important:** The template for the sandbox files have been updated to add *C:\enrichment*. Add it yourself from the template or remove the *.wsb* files and run **.\createSandboxConfig.ps1** again.
- Install option *--wireshark* has been added to **dfirws-install.ps1* which also adds a configuration to enable GeoIP if Maxmind is available.
- If dark mode is enabled, **Notepad++** will start with dark mode.

## 2024-01-19

- Add Git repository [iShutdown](https://github.com/KasperskyLab/iShutdown) see the blog post [A lightweight method to detect potential iOS malware](https://securelist.com/shutdown-log-lightweight-ios-malware-detection-method/111734/).
- Made the update script much faster making it easier to keep the tools updated.

## 2024-01-16

- Download [Adalanche](https://github.com/lkarlslund/Adalanche) to the sandbox. Description: *Active Directory ACL Visualizer and Explorer - who's really Domain Admin?*
- Make it possible to now download and install jep and ghidrathon to save time if not needed.

## 2024-01-15

- Add [CanaryTokenScanner.py](https://github.com/0xNslabs/CanaryTokenScanner/)
- Fix installation of Visual Studio Code so it isn't associated with any file types to avoid questions about using it or Python for .py-files.

## 2024-01-04

- Add Perl to the sandbox. This way it is possible to test code from Perl based malware.
- Add script to enable Ghidrathon in Ghidra.

## 2024-01-03

- Add support for having KAPE in the sandbox. If you place your kape.zip in the *local* directory it will get installed and updated in *C:\Tools\KAPE*.

## 2023-12-29

- Add repository from JPCERT named [Tool Analysis Result Sheet](https://github.com/JPCERTCC/ToolAnalysisResultSheet), run **ToolAnalysisResultSheet.ps1** to start a local web server with its content.
- Add Rust and the tool [dfir-toolkit](https://github.com/dfir-dd/dfir-toolkit) that is written in Rust.
- Add [Volatility Workbench](https://www.osforensics.com/tools/volatility-workbench.html) 2.1 and 3.
- Add tools from Nirsoft for viewing browser data.

## 2023-12-28

- Install both Ghidra 10.4 and the latest version (currently 11.0).
- Download h2database for use with Ghidra BSIM (also download h2.pdf).
- Add [AuthLogParser](https://github.com/YosfanEilay/AuthLogParser/) repository.
- Add [Shadow-Pulse](https://github.com/StrangerealIntel/Shadow-Pulse) repository with information about ransomware.
- Add [CaRT (Compressed and RC4 Transport)](https://github.com/CybercentreCanada/cart) package from pypi. The CaRT file format is used to store/transfer malware and its associated metadata. It neuters the malware so it cannot be executed and encrypts it so anti-virus software cannot flag the CaRT file as malware.

## 2023-12-21

- Add Yara rules from [Yara Forge](https://yarahq.github.io/). Currently available under *C:\data\packages\* in the directories *core*, *extended* and *full*.

## 2023-12-18

- Add [evtx_dump](https://github.com/omerbenamram/evtx)

## 2023-12-13

- Switch to own fork of [PatchaPalooza](https://github.com/reuteras/PatchaPalooza) to get updates for December 2023.

## 2023-12-11

- Update Python to 3.11.7

## 2023-12-08

- Add script *ipexpand.py* to the sandbox.
- Add *enrichment.ps1* that can be used to download lists of Tor exit nodes, Maxmind databases and more to be used in the sandbox during investigations. Data is stored in the folder *C:\Downloads\enrichment*.
- Download Elasticsearch, Kibana, Logstash and some beats.
- Add [sorairolake/qrtool](https://github.com/sorairolake/qrtool)

## 2023-12-05

- Add two Git repositories with sample files, [reuteras/dfirws-sample-files](https://github.com/reuteras/dfirws-sample-files) and [AndrewRathbun/DFIRArtifactMuseum](https://github.com/AndrewRathbun/DFIRArtifactMuseum)

## 2023-12-04

- Add [box-js](https://github.com/CapacitorSet/box-js)
- Add [pestudio](https://www.winitor.com/download)
- Add [Exeinfo Pe](https://github.com/ExeinfoASL/ASL)
- Add [email-analyzer.py](https://github.com/keraattin/EmailAnalyzer)
- Add [aLEAPP](https://github.com/abrignoni/aLEAPP)
- Add [iLEAPP](https://github.com/abrignoni/iLEAPP)
- Add [MFTBrowser](https://github.com/kacos2000/MFT_Browser)
- Add [RdpCacheStitcher](https://github.com/BSI-Bund/RdpCacheStitcher) by BSI
- Add [Sleuthkit](https://www.sleuthkit.org/sleuthkit/)
- Download [Velociraptor](https://github.com/Velocidex/velociraptor)
- Create new venv *dissect* and install package [dissect](https://www.fox-it.com/nl-en/dissect/) by FOX IT (NCCgroup)

Added Git repositories:
- <https://github.com/mattifestation/CimSweep.git>
- <https://github.com/swisscom/PowerSponse.git>
- <https://github.com/ahmedkhlief/APT-Hunter.git>

## 2023-12-02

- Add Iaito from Radareorg (Reversing tools)
- Log startup times to *C:\tmp\start_sandbox.log*
- Update [Jupyter notebooks](Jupyter-notebooks.md) for PE files

## 2023-11-28

- Update IO output limit for Jupyter Notebooks

## 2023-11-24

- Added [Ares](https://github.com/bee-san/Ares) as a replacement for ciphey. Ciphey is being [deprecated](https://github.com/Ciphey/Ciphey/issues/764).
- Added [Binary Refinary](https://github.com/binref/refinery/) via [pypi](https://pypi.org/project/binary-refinery/). [Documentation](https://binref.github.io/).

## 2023-11-23

- Added customization for Ghidra to [local/example-customize.ps1](https://github.com/reuteras/dfirws/blob/main/local/example-customize.ps1). If you already have a *local/customize.ps1* now is a good time to merge the updates into that file.
- A GoLang-extension for Ghidra is available for installation in *C:\Tools\ghidra_extensions*.

## Start

This file only contains changes from 2023-11-23 and onward.
