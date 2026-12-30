. ".\resources\download\common.ps1"
$TOOL_DEFINITIONS = @()

New-Item -ItemType Directory -Force -Path mount\git | Out-Null
Set-Location mount\git
if (Test-Path .\PatchaPalooza) {
    # Remove PatchaPalooza directory if it exists since we do a local patch
    Remove-Item -Recurse -Force .\PatchaPalooza 2>&1 | Out-Null
}
if (Test-Path .\AuthLogParser) {
    # Remove AuthLogParser since it has been renamed to MasterParser
    Remove-Item -Recurse -Force .\AuthLogParser 2>&1 | Out-Null
}

$repourls = `
    "https://github.com/ahmedkhlief/APT-Hunter.git", `
    "https://github.com/amwalding/wireshark_profiles.git", `
    "https://github.com/AndrewRathbun/DFIRArtifactMuseum.git", `
    "https://github.com/ANSSI-FR/bmc-tools.git", `
    "https://github.com/avasero/psexposed.git", `
    "https://github.com/Bert-JanP/Incident-Response-Powershell.git", `
    "https://github.com/crypto2011/IDR.git", `
    "https://github.com/cyberark/White-Phoenix.git", `
    "https://github.com/DhaeyerWolf/ICS-OT_wireshark_profiles.git", `
    "https://github.com/ExeinfoASL/ASL.git", `
    "https://github.com/fr0gger/jupyter-collection.git", `
    "https://github.com/fboldewin/reconstructer.org.git", `
    "https://github.com/gehaxelt/Python-dsstore.git", `
    "https://github.com/iFred09/libimobiledevice-windows.git", `
    "https://github.com/import-pandas-as-numpy/chainsaw-rules", `
    "https://github.com/JavierYuste/radare2-deep-graph.git", `
    "https://github.com/jklepsercyber/defender-detectionhistory-parser.git", `
    "https://github.com/joeavanzato/Trawler.git", `
    "https://github.com/JPCERTCC/ToolAnalysisResultSheet.git", `
    "https://github.com/KasperskyLab/iShutdown.git", `
    "https://github.com/keraattin/EmailAnalyzer.git", `
    "https://github.com/khyrenz/parseusbs.git", `
    "https://github.com/LibreOffice/dictionaries.git", `
    "https://github.com/Malandrone/PowerDecode.git", `
    "https://github.com/mandiant/flare-floss.git", `
    "https://github.com/mandiant/gootloader.git", `
    "https://github.com/marimo-team/marimo-pair.git", `
    "https://github.com/mkorman90/regipy.git", `
    "https://github.com/mandiant/capa-rules.git", `
    "https://github.com/mandiant/speakeasy.git", `
    "https://github.com/MarkBaggett/ese-analyst.git", `
    "https://github.com/mattifestation/CimSweep.git", `
    "https://github.com/Mihir-Choudhary/EventHawk.git", `
    "https://github.com/montysecurity/malware-bazaar-advanced-search.git", `
    "https://github.com/Neo23x0/god-mode-rules.git", `
    "https://github.com/Neo23x0/signature-base.git", `
    "https://github.com/netspooky/scare.git", `
    "https://github.com/netwho/PacketCircle.git", `
    "https://github.com/ns2switch/irmind-skills.git", `
    "https://github.com/pan-unit42/dotnetfile.git", `
    "https://github.com/Protokol-7/mpenginedb_parser.git", `
    "https://github.com/rabbitstack/fibratus.git", `
    "https://github.com/reuteras/ai-fs-proxy.git", `
    "https://github.com/reuteras/dfirws-sample-files.git", `
    "https://github.com/reuteras/MSRC.git", `
    "https://github.com/rizinorg/cutter-jupyter.git", `
    "https://github.com/Seabreg/Regshot.git", `
    "https://github.com/sbousseaden/EVTX-ATTACK-SAMPLES.git", `
    "https://github.com/SigmaHQ/sigma.git", `
    "https://github.com/sleuthkit/autopsy_addon_modules.git", `
    "https://github.com/StrangerealIntel/Shadow-Pulse.git", `
    "https://github.com/swisscom/PowerSponse.git", `
    "https://github.com/techchipnet/HiddenWave.git", `
    "https://github.com/thewhiteninja/deobshell.git", `
    "https://github.com/themikewylie/wireshark.git", `
    "https://github.com/TrimarcJake/BlueTuxedo.git", `
    "https://github.com/ufrisk/LeechCore.wiki.git", `
    "https://github.com/ufrisk/MemProcFS.wiki.git", `
    "https://github.com/VirusTotal/gti-dev-kit.git", `
    "https://github.com/volexity/one-extract.git", `
    "https://github.com/volexity/threat-intel.git", `
    "https://github.com/wagga40/Zircolite.git", `
    "https://github.com/reuteras/PatchaPalooza.git", `
    "https://github.com/xaitax/TotalRecall.git", `
    "https://github.com/Y-Vladimir/SmartDeblur.git", `
    "https://github.com/Yamato-Security/hayabusa-rules.git", `
    "https://github.com/YARAHQ/yara-rule-skill.git", `
    "https://github.com/securityjoes/MasterParser.git", `
    "https://github.com/yossizap/cutterref.git"

foreach ($repourl in $repourls) {
    $repo = Write-Output $repourl | ForEach-Object { $_ -replace "^.*/" } | ForEach-Object { $_ -replace "\.git$" }
    if ($null -ne $DFIRWS_EXCLUDE_GIT_REPOS -and $DFIRWS_EXCLUDE_GIT_REPOS.Count -gt 0 -and $DFIRWS_EXCLUDE_GIT_REPOS -contains $repo) {
        Write-SynchronizedLog "Skipping git repo ${repo} (excluded by profile)."
        continue
    }
    if ( Test-Path -Path "${repo}" ) {
        Set-Location "${repo}"
        # Clones never have local changes, so always match the remote. This also
        # handles forced updates upstream and clears a previously failed merge.
        ${result} = git fetch 2>&1
        if ("${result}") {
            Write-SynchronizedLog "${result}"
        }
        # Quiet since the output has the commit subject, which can match the log filters
        ${result} = git reset --hard --quiet "@{u}" 2>&1
        if ("${result}") {
            Write-SynchronizedLog "${result}"
        }
        Set-Location ..
    } else {
        $result = git clone "${repourl}" 2>&1
        Write-SynchronizedLog "${result}"
    }
}

# Patch PatchaPalooza
Set-Location PatchaPalooza
(Get-Content .\PatchaPalooza.py -Raw) -replace "import termcolor","import termcolor`nimport colorama`ncolorama.init()" -replace '^#!/usr/bin/.*', '#!/usr/bin/env python' | Set-Content .\PatchaPalooza2.py
Copy-Item .\PatchaPalooza2.py .\PatchaPalooza.py -Force
Remove-Item .\PatchaPalooza2.py
Set-Location ..

# Copy parseUSBs.exe to bin directory
if (Test-Path -Path ".\parseusbs\parseusbs.exe") {
    Copy-Item ".\parseusbs\parseusbs.exe" "..\Tools\bin" -Force | Out-Null
}

# Extract OfficeMalScanner
if (Test-Path -Path ".\reconstructer.org\OfficeMalScanner.zip") {
    if (Test-Path -Path "..\Tools\OfficeMalScanner") {
        Remove-Item -Force -Recurse "..\Tools\OfficeMalScanner"
    }
    & $SEVENZIP x -aoa ".\reconstructer.org\OfficeMalScanner.zip" -o"..\Tools\" | Out-Null
}

# Extract SmartDeblur
if (Test-Path -Path ".\SmartDeblur\dist\SmartDeblur-1.*-win.zip") {
    if (Test-Path -Path "..\Tools\SmartDeblur") {
        Remove-Item -Force -Recurse "..\Tools\SmartDeblur"
    }
    & $SEVENZIP x -aoa ".\SmartDeblur\dist\SmartDeblur-1.*-win.zip" -o"..\Tools\" | Out-Null
    Move-Item ..\Tools\SmartDeblur-* ..\Tools\SmartDeblur
}

& $SEVENZIP x -aoa "ASL\exeinfope.zip" -o"..\Tools" | Out-Null

Set-Location ..\..

$TOOL_DEFINITIONS += @{
    Name = "SmartDeblur"
    Homepage = "https://github.com/y-vladimir/smartdeblur"
    Vendor = "Y. Vladimir"
    License = "GPL-3"
    LicenseUrl = "https://github.com/y-vladimir/smartdeblur"
    Category = "Utilities\Media"
    Shortcuts = @(
         @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Media\SmartDeblur.lnk"
            Target   = "`${TOOLS}\SmartDeblur\SmartDeblur.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\SmartDeblur\SmartDeblur.exe"
            Expect = "PE32"
        }
    )
    Notes = "SmartDeblur is a tool for restoring unfocused and blurred images. It can be used to recover details from images that are out of focus or have motion blur."
    Tips = "Try the Out of Focus preset first and increase the radius slowly; use the Motion Blur mode only when the blur has a clear direction. Useful for recovering text from blurred screenshots and photos."
    Usage = "GUI: start from the desktop shortcut and open a blurred image."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Tags = @("forensics", "gui")
}

$TOOL_DEFINITIONS += @{
    Name = "autopsy_addon_modules"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("forensics", "disk-forensics", "plugins", "documentation")
    Notes = "Collection of third-party add-on modules for Autopsy — ingest modules, content viewers, report modules, and data source processors."
    Tips = "Autopsy must be installed first with dfirws-install.ps1 -Autopsy. In Autopsy use Tools -> Python Plugins to open the plugin directory, copy the module there and restart Autopsy."
    Usage = "Copy the wanted module folder from C:\git\autopsy_addon_modules into the Autopsy python_modules directory."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/sleuthkit/autopsy_addon_modules"
    Vendor = "Sleuth Kit"
    License = "Various (per module)"
    LicenseUrl = "https://github.com/sleuthkit/autopsy_addon_modules"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "libimobiledevice-windows"
    Homepage = "https://github.com/iFred09/libimobiledevice-windows"
    Vendor = "iFred09"
    License = "LGPL-2.1 (libimobiledevice)"
    LicenseUrl = "https://github.com/libimobiledevice/libimobiledevice/blob/master/COPYING"
    Category = "Files and apps\Mobile"
    Notes = "A Windows port of libimobiledevice, a cross-platform library to communicate with iOS devices. It includes tools for extracting data from iOS devices, such as lockdown, idevicebackup2, and more."
    Tips = "Needed by ULogViewer to read logs from an iOS device. The binaries are under C:\git\libimobiledevice-windows; the sandbox cannot see USB devices, so in practice you work with backups and logs copied into the readwrite folder."
    Usage = "idevice_id -l"
    Tags = @("mobile-forensics", "forensics")
}

$TOOL_DEFINITIONS += @{
    Name = "PacketCircle"
    Homepage = "https://github.com/netwho/PacketCircle"
    Vendor = "netwho"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/netwho/PacketCircle?tab=GPL-2.0-1-ov-file"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    Notes = "Wireshark Plugin for traffic-matrix visualization."
    Tips = "Wireshark must be installed first with dfirws-install.ps1 -Wireshark. Once loaded, the traffic matrix visualisation is available in the Wireshark Tools menu."
    Usage = "Copy the Lua plugin into the Wireshark plugins directory and reload Lua plugins (Analyze -> Reload Lua Plugins)."
    SampleCommands = @()
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @("Wireshark")
    Tags = @("network", "plugins", "visualization")
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenuSkipReason = "Traffic visualization is available inside Wireshark."
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "wireshark_profiles"
    Homepage = "https://github.com/amwalding/wireshark_profiles"
    Vendor = "Andrew Walding (CellStream)"
    License = "MIT License"
    LicenseUrl = "https://github.com/amwalding/wireshark_profiles/blob/main/LICENSE"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    Notes = "Wireshark configuration profiles from the CellStream Wireshark Profiles Repository: columns, coloring rules, display filter buttons and I/O graphs for security, TLS, JA4+, HTTP, DNS, SMB, DHCP, VoIP, WLAN, TCP troubleshooting and many other protocols."
    Tips = "dfirws-install.ps1 -Wireshark installs a selection of the profiles (Security, JA4+, TLS, HTTPS and TLS, QUIC, HTTP, DHCP, ARP, ICMP, USB, WLAN security and a few more). Change profile by clicking the profile name in the lower right corner of the Wireshark window. The other profiles are in C:\git\wireshark_profiles and can be added with Edit -> Configuration Profiles -> Import -> From Zip File. The JA4+ profile uses the fields of the FoxIO JA4 plugin, which is not installed, so its JA4+ columns stay empty; Wireshark itself has the JA4 client fingerprint in tls.handshake.ja4. The repository also has a large sample capture, OLSNS_Comprehensive_Pcap_v12.pcapng.gz."
    Usage = "Install Wireshark with dfirws-install.ps1 -Wireshark and select a profile in the lower right corner of the Wireshark window."
    SampleCommands = @()
    SampleFiles = @(
        "C:\git\wireshark_profiles\OLSNS_Comprehensive_Pcap_v12.pcapng.gz"
    )
    Dependencies = @("Wireshark")
    Tags = @("network-analysis", "protocol-analysis", "plugins")
    FileExtensions = @()
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "ICS-OT_wireshark_profiles"
    Homepage = "https://github.com/DhaeyerWolf/ICS-OT_wireshark_profiles"
    Vendor = "DhaeyerWolf"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/DhaeyerWolf/ICS-OT_wireshark_profiles/blob/main/DhaeyerWolf/LICENSE"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    Notes = "Wireshark configuration profiles for industrial control systems (ICS/OT) protocols: AMS, BACnet, CIP (EtherNet/IP), DNP3, Modbus/TCP, NTP, OPC UA, Profinet and S7Comm, plus DNS and SMB."
    Tips = "dfirws-install.ps1 -Wireshark installs the profiles. Notes on the protocols are in C:\git\ICS-OT_wireshark_profiles\DhaeyerWolf\notes. The Lua dissectors in the plugins folder are not installed; copy them to %APPDATA%\Wireshark\plugins if you need them."
    Usage = "Install Wireshark with dfirws-install.ps1 -Wireshark and select a profile in the lower right corner of the Wireshark window."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Wireshark")
    Tags = @("network-analysis", "protocol-analysis", "plugins")
    FileExtensions = @()
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "Wireshark IR workshop profiles"
    Homepage = "https://github.com/themikewylie/wireshark"
    Vendor = "Michael Wylie"
    License = "Freeware (no license stated)"
    LicenseUrl = "https://github.com/themikewylie/wireshark"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    Notes = "Wireshark profiles from the workshop Wireshark for Incident Response and Threat Hunting (DEF CON 29): IR-Hunting, GeoIP (country and organization columns and filter buttons), HAFNIUM (Exchange exploitation), DNS (tunneling), HTTP, HTTPs, ICMPv4 and SMB (PrintNightmare)."
    Tips = "dfirws-install.ps1 -Wireshark installs them with IR Workshop - in front of the name. The GeoIP columns use the MaxMind databases that dfirws configures for Wireshark. The repository also has the workshop setup capture wireshark-workshop-setup.pcapng."
    Usage = "Install Wireshark with dfirws-install.ps1 -Wireshark and select a profile in the lower right corner of the Wireshark window."
    SampleCommands = @()
    SampleFiles = @(
        "C:\git\wireshark\wireshark-workshop-setup.pcapng"
    )
    Dependencies = @("Wireshark")
    Tags = @("network-analysis", "threat-hunting", "incident-response")
    FileExtensions = @()
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "dfirws DFIR Wireshark profile"
    Homepage = "https://github.com/reuteras/dfirws"
    Vendor = "reuteras"
    License = "MIT License"
    LicenseUrl = "https://github.com/reuteras/dfirws/blob/main/LICENSE"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    Notes = "Wireshark 5.x profile for incident response and malware traffic analysis. Columns for UTC time, ports, HTTP host or TLS server name, URI, User-Agent, JA4 and GeoIP country, with name resolution turned off. Tagging rules mark Windows executables, cleartext credentials, TLS without server name, HTTP to IP addresses, script and tool user agents, long DNS names and connections to unusual ports."
    Tips = "dfirws-install.ps1 -Wireshark installs it as dfirws DFIR. The filter buttons are grouped in menus: Web (the basic Unit 42 web filters), Hosts, DNS, Files, Credentials, Lateral, Ports, Tags and Stream. Put your own profiles in local\wireshark\profiles to have them installed too."
    Usage = "Install Wireshark with dfirws-install.ps1 -Wireshark and select the dfirws DFIR profile in the lower right corner of the Wireshark window."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Wireshark")
    Tags = @("network-analysis", "threat-hunting", "malware-analysis")
    FileExtensions = @()
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "OfficeMalScanner"
    Homepage = "https://github.com/fboldewin/reconstructer.org"
    Vendor = "fboldewin"
    License = "Freeware (no license stated)"
    LicenseUrl = "https://github.com/fboldewin/reconstructer.org"
    Category = "Files and apps\Office"
    Shortcuts = @(
         @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\OfficeMalScanner.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${TOOLS}\OfficeMalScanner\OfficeMalScanner.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\OfficeMalScanner\OfficeMalScanner.exe"
            Expect = "PE32"
        }
    )
    Notes = "OfficeMalScanner can scan old office documents."
    Tips = "Use 'info' to dump VBA macros from legacy .doc and .xls files and 'scan brute debug' to find shellcode, encrypted PE files and embedded OLE objects. For OOXML files (docx, xlsm) use olevba or oledump instead."
    Usage = "OfficeMalScanner.exe <file> scan brute"
    SampleCommands = @(
        "C:\Tools\OfficeMalScanner\OfficeMalScanner.exe sample.doc scan brute"
        "C:\Tools\OfficeMalScanner\OfficeMalScanner.exe sample.doc info"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    ContextMenu = @(
        foreach ($extension in @(".doc", ".ppt", ".xls")) {
            @{
                Extension = $extension
                Name      = "OfficeMalScanner (shellcode and embedded files)"
                Command   = (New-ExplorerCommand 'Set-Location (New-Item -ItemType Directory -Path officemalscanner-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop) && C:\Tools\OfficeMalScanner\OfficeMalScanner.exe $args[0] scan brute')
            }
        }
    )
    Tags = @("office", "vba", "malware-analysis")
    FileExtensions = @(".doc", ".ppt", ".xls")
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "RegShot"
    Homepage = "https://github.com/Seabreg/Regshot"
    Vendor = "Seabreg"
    License = "MIT License"
    LicenseUrl = "https://github.com/Seabreg/Regshot/blob/master/LICENSE"
    Category = "OS\Windows\Registry"
    Shortcuts = @(
         @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Registry\RegShot-x64-ANSI.lnk"
            Target   = "`${GIT_PATH}\RegShot\RegShot-x64-ANSI.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Registry\RegShot-x64-Unicode.lnk"
            Target   = "`${GIT_PATH}\RegShot\RegShot-x64-Unicode.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${GIT_PATH}\RegShot\RegShot-x64-ANSI.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "`${GIT_PATH}\RegShot\RegShot-x64-Unicode.exe"
            Expect = "PE32"
        }
    )
    Notes = "RegShot is a small, free and open-source registry compare utility."
    Tips = "Regshot is a small, free and open-source registry compare utility that allows you to quickly take a snapshot of your registry and then compare it with a second one - done after doing system changes or installing a new software product. The changes report can be produced in text or HTML format and contains a list of all modifications that have taken place between the two snapshots. In addition, you can also specify folders (with subfolders) to be scanned for changes as well."
    Usage = "RegShot is a registry compare utility made by Seabreg for Windows. It includes support for taking snapshots of the registry and comparing them."
    SampleCommands = @(
        "RegShot-x64-ANSI.exe"
        "RegShot-x64-Unicode.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("registry", "windows", "gui")
    FileExtensions = @()
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "APT-Hunter"
    Category = "Files and apps\Log"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\APT-Hunter\APT-Hunter.py"
            Expect = "text"
        }
    )
    FileExtensions = @(".evtx")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Event logs"
            Name      = "APT-Hunter (EVTX reports)"
            Command   = (New-ExplorerCommand 'Set-Location (New-Item -ItemType Directory -Path apt-hunter-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop) && C:\venv\apt-hunter\Scripts\python.exe C:\git\APT-Hunter\APT-Hunter.py -p $args[0] -o apt -allreport')
        }
    )
    Tags = @("event-log", "threat-hunting")
    Notes = "APT-Hunter is Threat Hunting tool for windows event logs which made by purple team mindset to provide detect APT movements hidden in the sea of windows event logs to decrease the time to uncover suspicious activity."
    Tips = "Feed it a folder of exported EVTX files (Security, System, PowerShell, Sysmon, TerminalServices and others). Output is CSV and Excel with detections plus a timeline; combine with hayabusa or chainsaw for broader Sigma coverage."
    Usage = "C:\venv\apt-hunter\Scripts\python.exe C:\git\APT-Hunter\APT-Hunter.py -p <EVTX folder> -o report -allreport"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("python")
    Homepage = "https://github.com/ahmedkhlief/APT-Hunter"
    Vendor = "ahmedkhlief"
    License = "GPL-3.0 License"
    LicenseUrl = "https://github.com/ahmedkhlief/APT-Hunter/blob/main/LICENSE"
    PythonVersion = "3.11"
}

$TOOL_DEFINITIONS += @{
    Name = "DFIRArtifactMuseum"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("forensics", "artifact-extraction", "documentation")
    Notes = "The goal of this repo is to archive artifacts from all versions of various OS's and categorizing them by type. This will help with artifact validation processes as well as increase access to artifacts that may no longer be readily available anymore."
    Tips = "Sample artifacts (registry hives, event logs, prefetch, LNK and more) from many OS versions. Use them to validate parsers or to compare a suspect artifact with a known clean one from the same version."
    Usage = "Browse C:\git\DFIRArtifactMuseum."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/AndrewRathbun/DFIRArtifactMuseum"
    Vendor = "AndrewRathbun"
    License = "MIT License"
    LicenseUrl = "https://github.com/AndrewRathbun/DFIRArtifactMuseum/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "bmc-tools"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\bmc-tools.py (RDP Bitmap Cache parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command bmc-tools.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\bin\bmc-tools.py"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("forensics", "network", "windows")
    Notes = "RDP Bitmap Cache parser"
    Tips = "Parse RDP bitmap cache files from Users\<user>\AppData\Local\Microsoft\Terminal Server Client\Cache. The -b option writes a collage; feed the individual tiles into RdpCacheStitcher to reconstruct what was seen on screen."
    Usage = "bmc-tools.py -s <bcache or cache file or folder> -d <output dir> -b"
    SampleCommands = @(
        "bmc-tools.py -s Cache0000.bin -d output -b"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/ANSSI-FR/bmc-tools"
    Vendor = "ANSSI-FR"
    License = "CECILL-2.1 License"
    LicenseUrl = "https://github.com/ANSSI-FR/bmc-tools/blob/master/LICENCE.txt"
    PythonVersion = "3.11"
}

$TOOL_DEFINITIONS += @{
    Name = "psexposed"
    Category = "OS\Windows"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".ps1")
    ContextMenuSkipReason = "Reference material, rules or samples used by other tools."
    Tags = @("windows", "forensics")
    Notes = "Community-driven PowerShell detection indicators"
    Tips = "Community PowerShell detection indicators. Use them as reference when reviewing script block logs (Event ID 4104) or when writing Sigma and YARA rules for PowerShell tradecraft."
    Usage = "Browse C:\git\psexposed for detection indicators."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.powershell.exposed"
    Vendor = "avasero"
    License = "MIT"
    LicenseUrl = "https://github.com/avasero/psexposed#license"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "Incident-Response-Powershell"
    Category = "IR"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("incident-response", "powershell")
    Notes = "PowerShell Digital Forensics & Incident Response Scripts."
    Tips = "Scripts for live collection and triage on Windows hosts. In the sandbox they are mainly useful for review and for parsing collected output; run the collection scripts on the target system, not in the sandbox."
    Usage = "Review the scripts in C:\git\Incident-Response-Powershell and run them on the target host."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Bert-JanP/Incident-Response-Powershell"
    Vendor = "Bert-JanP"
    License = "BSD 3-Clause License"
    LicenseUrl = "https://github.com/Bert-JanP/Incident-Response-Powershell/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "IDR"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\idr (Interactive Delphi Reconstructor).lnk"
            Target   = "`${env:ProgramFiles}\idr\bin\Idr.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Program Files\idr\bin\Idr.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("reverse-engineering", "decompiler")
    Notes = "Interactive Delphi Reconstructor"
    Tips = "Load the knowledge base (.kb) matching the Delphi version to recover class names, forms and event handlers. Export the map file and import it into Ghidra or IDA to name functions."
    Usage = "GUI: run C:\git\IDR\bin\Idr.exe and open a Delphi executable."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/crypto2011/IDR"
    Vendor = "crypto2011"
    License = "MIT License"
    LicenseUrl = "https://github.com/crypto2011/IDR/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "White-Phoenix"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("ransomware", "decryption", "data-recovery")
    Notes = "A tool to recover content from files encrypted with intermittent encryption"
    Tips = "Works on files hit by intermittent encryption (BlackCat, Play, Qilin, BianLian and similar). Supports PDF, Office, zip based formats and some media; recovery is partial, so triage the most valuable files first."
    Usage = "venv.ps1 -whitephoenix ; White-Phoenix.py -f <encrypted file> -o <output dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/cyberark/White-Phoenix"
    Vendor = "CyberArk"
    License = "Apache License 2.0"
    LicenseUrl = "https://github.com/cyberark/White-Phoenix/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "ASL"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\ExeinfoPE.lnk"
            Target   = "`${TOOLS}\exeinfope\exeinfope.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\exeinfope\exeinfope.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe")
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "Binary analysis"
            Name      = "ExeinfoPE"
            Command   = '"C:\Tools\exeinfope\exeinfope.exe" "%1"'
        }
    )
    Tags = @("pe-analysis", "packer-detection")
    Notes = "Detect packer, compiler, protector, .NET obfuscator, PUA application"
    Tips = "Exeinfo PE identifies packers, compilers, protectors and .NET obfuscators and suggests unpacking tools. Compare results with Detect It Easy when the signatures disagree."
    Usage = "GUI: start Exeinfo PE from the desktop shortcut and open an executable."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/ExeinfoASL/ASL"
    Vendor = "A.S.L Soft"
    License = "Freeware"
    LicenseUrl = "https://github.com/ExeinfoASL/ASL"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "jupyter-collection"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("python", "documentation")
    Notes = "Collection of Jupyter Notebooks by @fr0gger_"
    Tips = "Start JupyterLab from the desktop shortcut and browse to the notebook you want. The notebooks cover malware analysis, threat intelligence and reverse engineering workflows and can be copied to the readwrite folder for editing."
    Usage = "Open the notebooks under C:\git\jupyter-collection in JupyterLab."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/fr0gger/jupyter-collection"
    Vendor = "fr0gger"
    License = "Apache License 2.0"
    LicenseUrl = "https://github.com/fr0gger/jupyter-collection/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "Python-dsstore"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\dsstore_parser.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command python `${GIT_PATH}\Python-dsstore\main.py"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\Python-dsstore\main.py"
            Expect = "text"
        }
    )
    FileExtensions = @(".DS_Store")
    ContextMenu = @(
        @{
            Extension = ".DS_Store"
            Name      = "DS Store (list recorded names)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\git\Python-dsstore\main.py $args[0]')
        }
    )
    Tags = @("forensics", "macos", "data-extraction")
    Notes = "A library for parsing .DS_Store files and extracting file names"
    Tips = "Lists the file names recorded in macOS .DS_Store files, which often reveal directory contents on web servers or in archives created on a Mac."
    Usage = "python C:\git\Python-dsstore\main.py <.DS_Store file>"
    SampleCommands = @(
        "python C:\git\Python-dsstore\main.py .DS_Store"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/gehaxelt/Python-dsstore"
    Vendor = "gehaxelt"
    License = "MIT License"
    LicenseUrl = "https://github.com/gehaxelt/Python-dsstore/blob/master/LICENSE.md"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "chainsaw-rules"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("sigma", "detection-rules")
    Notes = "A set of custom Chainsaw rules for event log threat hunting."
    Tips = "Extra community rules for chainsaw. Use them together with the Sigma rules shipped with chainsaw and review false positives before reporting a hit."
    Usage = "chainsaw hunt <evtx dir> -r C:\git\chainsaw-rules"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/import-pandas-as-numpy/chainsaw-rules"
    Vendor = "import-pandas-as-numpy"
    License = "MIT License"
    LicenseUrl = "https://github.com/import-pandas-as-numpy/chainsaw-rules/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "radare2-deep-graph"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("reverse-engineering", "visualization", "plugins")
    Notes = "A Cutter plugin to generate radare2 graphs."
    Tips = "Copy the plugin into the Cutter plugins directory (Edit -> Preferences -> Plugins shows the path) and restart Cutter to get the deep graph view of function relationships."
    Usage = "Install as a Cutter plugin from C:\git\radare2-deep-graph."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Cutter")
    Homepage = "https://github.com/JavierYuste/radare2-deep-graph"
    Vendor = "JavierYuste"
    License = "GPL-3.0 License"
    LicenseUrl = "https://github.com/JavierYuste/radare2-deep-graph/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "defender-detectionhistory-parser"
    Category = "Malware Analysis"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\defender-detectionhistory-parser (dhparser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dhparser -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "dhparser.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("windows", "malware-detection", "forensics")
    Notes = "A parser of Windows Defender's DetectionHistory forensic artifact, containing substantial info about quarantined files and executables."
    Tips = "DetectionHistory files live under ProgramData\Microsoft\Windows Defender\Scans\History\Service\DetectionHistory. Use -d for a whole directory and -o to write JSON. maldump extracts the quarantined files themselves."
    Usage = "dhparser -f <DetectionHistory file> -o <output>"
    SampleCommands = @(
        "dhparser -f DetectionHistoryFile -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/jklepsercyber/defender-detectionhistory-parser"
    Vendor = "jklepsercyber"
    License = "GPL-3.0 License"
    LicenseUrl = "https://github.com/jklepsercyber/defender-detectionhistory-parser/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "mpenginedb_parser"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\mpenginedb_parser (Microsoft Defender MpEngineDb parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command python `${GIT_PATH}\mpenginedb_parser\mpenginedb_parser.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\mpenginedb_parser\mpenginedb_parser.py"
            Expect = "text"
        }
    )
    FileExtensions = @(".db")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Windows artifacts"
            Name      = "Defender (folder containing mpenginedb.db)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\git\mpenginedb_parser\mpenginedb_parser.py -f $args[0] -o (New-Item -ItemType Directory -Path defender-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName')
        }
        @{
            Extension = ".db"
            Name      = "Defender (parse mpenginedb.db)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\git\mpenginedb_parser\mpenginedb_parser.py -f $args[0] -o (New-Item -ItemType Directory -Path defender-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName')
        }
    )
    Tags = @("forensics", "windows", "sqlite", "decryption", "timeline")
    Notes = "Forensic parser for Microsoft Defender's MpEngineDb (mpenginedb.db). The database is SQLite with every page RC4 encrypted, so normal SQLite tools can't open it. The parser decrypts it, replays the WAL, carves deleted rows and writes a timeline. The project is new (first commits in November 2026)."
    Tips = "Collect mpenginedb.db together with its -wal file from C:\ProgramData\Microsoft\Windows Defender\Scans, or the newest changes are missing. Write the output folder to Desktop\readwrite. Python standard library only. defender-detectionhistory-parser covers a different Defender artifact."
    Usage = "python C:\git\mpenginedb_parser\mpenginedb_parser.py -f <mpenginedb.db or folder> -o <output folder>"
    SampleCommands = @(
        "python C:\git\mpenginedb_parser\mpenginedb_parser.py -f mpenginedb.db -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Protokol-7/mpenginedb_parser"
    Vendor = "Protokol-7"
    License = "MIT"
    LicenseUrl = "https://github.com/Protokol-7/mpenginedb_parser/blob/main/LICENSE"
    PythonVersion = "3.11"
}

$TOOL_DEFINITIONS += @{
    Name = "Trawler"
    Category = "IR"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\IR\Trawler.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Get-Help trawler"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "trawler.ps1"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("windows", "malware-analysis", "threat-hunting")
    Notes = "PowerShell script helping Incident Responders discover potential adversary persistence mechanisms."
    Tips = "Trawler hunts persistence on a live system. In the sandbox point it at a mounted image or a KAPE collection with -drivetarget and the hive parameters to review persistence offline; PyrsistenceSniper is the Python alternative."
    Usage = "Get-Help trawler ; trawler -scanoptions All"
    SampleCommands = @(
        "Get-Help trawler"
        "trawler -scanoptions All"
        "trawler -drivetarget E:"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/joeavanzato/Trawler"
    Vendor = "joeavanzato"
    License = "MIT License"
    LicenseUrl = "https://github.com/joeavanzato/Trawler/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "ToolAnalysisResultSheet"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\ToolAnalysisResultSheet (Summarizes the results of examining logs recorded in Windows upon execution common tools used by attackers that has infiltrated a network).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ToolAnalysisResultSheet.ps1"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "ToolAnalysisResultSheet.ps1"
            Expect = "text"
        }
    )
    FileExtensions = @(".evtx")
    ContextMenuSkipReason = "Reference material, rules or samples used by other tools."
    Tags = @("forensics", "documentation", "security-testing")
    Notes = "This repository summarizes the results of examining logs recorded in Windows upon execution of the 49 tools which are likely to be used by the attacker that has infiltrated a network."
    Tips = "Reference material from JPCERT describing the event log, registry and file system traces left by 49 common attacker tools (PsExec, mimikatz, wmic and others). Use it to know which artifacts to look for when a tool is suspected."
    Usage = "ToolAnalysisResultSheet.ps1"
    SampleCommands = @(
        "ToolAnalysisResultSheet.ps1"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/JPCERTCC/ToolAnalysisResultSheet"
    Vendor = "JPCERTCC"
    License = "No license stated"
    LicenseUrl = "https://github.com/JPCERTCC/ToolAnalysisResultSheet"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "iShutdown"
    Category = "Files and apps\Mobile"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\iShutdown_detect.py (sysdiagnose_file.tar.gz).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${GIT_PATH}\iShutdown\iShutdown_detect.py"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\iShutdown_parse.py (A tool to extract and parse iOS shutdown logs from a .tar.gz archive).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${GIT_PATH}\iShutdown\iShutdown_parse.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\iShutdown_stats.py (Process an iOS shutdown.log file to create stats on reboots).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${GIT_PATH}\iShutdown\iShutdown_stats.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\iShutdown\iShutdown_detect.py"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("mobile-forensics", "forensics")
    Notes = "iShutdown scripts: extracts, analyzes, and parses Shutdown.log forensic artifact from iOS Sysdiagnose archives"
    Tips = "Looks for Pegasus style anomalies in the iOS shutdown.log. Run iShutdown_parse.py to extract the log from a sysdiagnose archive and iShutdown_stats.py for reboot statistics."
    Usage = "python C:\git\iShutdown\iShutdown_detect.py <sysdiagnose archive>"
    SampleCommands = @(
        "python C:\git\iShutdown\iShutdown_detect.py sysdiagnose.tar.gz"
        "python C:\git\iShutdown\iShutdown_parse.py -e sysdiagnose.tar.gz -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/KasperskyLab/iShutdown"
    Vendor = "KasperskyLab"
    License = "Kaspersky"
    LicenseUrl = "https://github.com/KasperskyLab/iShutdown/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "EmailAnalyzer"
    Category = "Files and apps\Email"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\email-analyzer.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command .\email-analyzer.py -h"
            Icon     = ""
            WorkDir  = "`${GIT_PATH}\EmailAnalyzer"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\EmailAnalyzer\email-analyzer.py"
            Expect = "text"
        }
    )
    FileExtensions = @(".eml")
    ContextMenu = @(
        @{
            Extension = ".eml"
            Name      = "EmailAnalyzer (headers, links and attachments)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\git\EmailAnalyzer\email-analyzer.py -f $args[0] -H -d -l -a')
        }
    )
    Tags = @("email", "forensics", "phishing")
    Notes = "With EmailAnalyzer you can analyze your suspicious emails. You can extract headers, links, and hashes from the .eml file and you can generate reports."
    Tips = "Extracts headers, links, attachments and hashes from EML files and can write an HTML report with -o. Pair it with emldump.py from the Didier Stevens suite for deeper MIME inspection."
    Usage = "python C:\git\EmailAnalyzer\email-analyzer.py -f <file.eml> -H -d -l -a"
    SampleCommands = @(
        "python C:\git\EmailAnalyzer\email-analyzer.py -f mail.eml -H -d -l -a"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/keraattin/EmailAnalyzer"
    Vendor = "keraattin"
    License = "GPL-3.0 License"
    LicenseUrl = "https://github.com/keraattin/EmailAnalyzer/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "dictionaries"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("password-cracking", "office")
    Notes = "Dictionaries and related code and data for Libreoffice."
    Tips = "LibreOffice dictionaries used by the Notepad++ and VS Code spell checkers. Nothing to run."
    Usage = "Reference data only; used by the spell checkers."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/LibreOffice/dictionaries"
    Vendor = "LibreOffice"
    License = "Various (per dictionary)"
    LicenseUrl = "https://github.com/LibreOffice/dictionaries"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "PowerDecode"
    Category = "Programming\PowerShell"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\PowerShell\PowerDecode.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command .\GUI.ps1"
            Icon     = ""
            WorkDir  = "`${GIT_PATH}\PowerDecode"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\PowerDecode\GUI.ps1"
            Expect = "text"
        }
    )
    FileExtensions = @(".ps1")
    ContextMenuSkipReason = "Runs parts of the script to deobfuscate it."
    Tags = @("powershell", "deobfuscation", "malware-analysis")
    Notes = "PowerDecode is a PowerShell-based tool that allows to deobfuscate PowerShell scripts obfuscated across multiple layers. The tool performs code dynamic analysis, extracting malware hosting URLs and checking http response.It can also detect if the malware attempts to inject shellcode into memory."
    Tips = "Deobfuscates layered PowerShell and extracts URLs and shellcode. Run it in the offline sandbox so URL checks fail safely, or in the network sandbox if you want live HTTP responses; deobshell is the AST based alternative."
    Usage = ".\GUI.ps1 (run from C:\git\PowerDecode)"
    SampleCommands = @(
        "cd C:\git\PowerDecode; .\GUI.ps1"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Malandrone/PowerDecode"
    Vendor = "Malandrone"
    License = "GPL-3.0 License"
    LicenseUrl = "https://github.com/Malandrone/PowerDecode/blob/v2.7.2/LICENSE.txt"
    PythonVersion = ""
}

# Flare floss (flare-floss) has its TOOL_DEFINITIONS in release.ps1.

$TOOL_DEFINITIONS += @{
    Name = "gootloader"
    Category = "Malware Analysis"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\Gootloader (Mandiant).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dir"
            Icon     = ""
            WorkDir  = "`${GIT_PATH}\gootloader"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\gootloader\GootLoaderAutoJsDecode.py"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("malware-analysis", "deobfuscation")
    Notes = "Collection of scripts used to deobfuscate GOOTLOADER malware samples."
    Tips = "The scripts are specific to Gootloader JavaScript loader generations; pick the decoder matching the sample version and follow the README for the extraction workflow."
    Usage = "python C:\git\gootloader\<decoder script>.py <sample.js>"
    SampleCommands = @(
        "python C:\git\gootloader\GootLoaderAutoJsDecode.py sample.js"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mandiant/gootloader"
    Vendor = "Mandiant"
    License = "Apache License 2.0"
    LicenseUrl = "https://github.com/mandiant/gootloader/blob/main/LICENSE.txt"
    PythonVersion = ""
}


# Speakeasy has its TOOL_DEFINITIONS in install_python_tools.ps1.

$TOOL_DEFINITIONS += @{
    Name = "ese-analyst"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\ese-analyst.lnk"
            Target   = "`${GIT_PATH}\ese-analyst\ese2csv.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\ese-analyst\ese2csv.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dat")
    ContextMenuSkipReason = "A .dat file is usually a registry hive. Choose the tables or a plugin for an ESE database in the terminal."
    Tags = @("forensics", "windows", "database", "csv")
    Notes = "This is a set of tools for doing forensics analysis on Microsoft ESE databases."
    Tips = "Parses ESE databases such as SRUM (SRUDB.dat), Windows Search (Windows.edb) and WebCacheV01.dat to CSV. Copy the database out of the image first, because ESE files must be writable and may need a repair with esentutl."
    Usage = "C:\git\ese-analyst\ese2csv.exe -p srudb_plugin -o <output folder> <SRUDB.dat>"
    SampleCommands = @(
        "C:\git\ese-analyst\ese2csv.exe --list-tables SRUDB.dat"
        "C:\git\ese-analyst\ese2csv.exe -p srudb_plugin -o output SRUDB.dat"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/MarkBaggett/ese-analyst"
    Vendor = "MarkBaggett"
    License = "No license stated"
    LicenseUrl = "https://github.com/MarkBaggett/ese-analyst"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "CimSweep"
    Category = "OS\Windows"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("windows", "forensics")
    Notes = "CimSweep is a suite of CIM/WMI-based tools that enable the ability to perform incident response and hunting operations remotely across all versions of Windows."
    Tips = "CIM and WMI based remote collection and hunting. Most useful from the network sandbox against lab hosts or run directly on the target; offline it serves as a reference for the collection functions."
    Usage = "Import-Module C:\git\CimSweep\CimSweep.psd1 ; Get-Command -Module CimSweep"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mattifestation/CimSweep"
    Vendor = "mattifestation"
    License = "BSD 3-Clause License"
    LicenseUrl = "https://github.com/mattifestation/CimSweep/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "malware-bazaar-advanced-search"
    Category = "Signatures and information\Online tools"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\Online tools\malware-bazaar-advanced-search (search.py).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${GIT_PATH}\malware-bazaar-advanced-search\search.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\malware-bazaar-advanced-search\search.py"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("malware-analysis", "threat-intelligence")
    Notes = "Script to chain search parameters for MalwareBazaar"
    Tips = "Needs the network sandbox and an abuse.ch auth key. Chains tags, signatures, file types and dates into a single MalwareBazaar query; the malwarebazaar package offers a simpler CLI."
    Usage = "python C:\git\malware-bazaar-advanced-search\search.py -h"
    SampleCommands = @(
        "python C:\git\malware-bazaar-advanced-search\search.py -h"
    )
    SampleFiles = @()
    Dependencies = @("online")
    Homepage = "https://github.com/montysecurity/malware-bazaar-advanced-search"
    Vendor = "montysecurity"
    License = "No license stated"
    LicenseUrl = "https://github.com/montysecurity/malware-bazaar-advanced-search"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "god-mode-rules"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("yara", "sigma", "detection-rules")
    Notes = "God Mode Detection Rules"
    Tips = "A single broad YARA rule set from Florian Roth designed for quick triage. Expect some false positives and follow up with signature-base for specific detections."
    Usage = "yara C:\git\god-mode-rules\godmode.yar <file or dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Neo23x0/god-mode-rules"
    Vendor = "Neo23x0"
    License = "Apache 2.0 License"
    LicenseUrl = "https://github.com/Neo23x0/god-mode-rules/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "signature-base"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yara")
    ContextMenuSkipReason = "Reference material, rules or samples used by other tools."
    Tags = @("yara", "detection-rules", "ioc")
    Notes = "YARA signature and IOC database for my scanners and tools."
    Tips = "The YARA rules and IOCs used by Loki and THOR. Some rules need external variables (filename, filepath, extension, filetype); Loki sets them for you, with plain yara pass -d filename=x or exclude those rules."
    Usage = "yara -r C:\git\signature-base\yara <dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Neo23x0/signature-base"
    Vendor = "Neo23x0"
    License = "Detection Rule License (DRL) 1.1"
    LicenseUrl = "https://github.com/Neo23x0/signature-base?tab=License-1-ov-file"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "irmind-skills"
    Category = "IR"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("incident-response", "ai", "documentation")
    Notes = "Community forensic methodology packages (skills) for IRMind, covering AWS, Azure, GCP, Windows, Linux, network and Kubernetes investigations."
    Tips = "The core skills are bundled with IRMind (type /skills in the TUI). This checkout lets you read the methods, their required sources and coverage gaps offline in C:\git\irmind-skills."
    Usage = "Browse C:\git\irmind-skills\core and C:\git\irmind-skills\catalog"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/ns2switch/irmind-skills"
    Vendor = "ns2switch"
    License = "Apache License 2.0 or MIT License"
    LicenseUrl = "https://github.com/ns2switch/irmind-skills/blob/main/LICENSE-APACHE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "scare"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\scare.ps1.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command scare.ps1 -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\default\Scripts\scare.ps1"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("reverse-engineering", "emulation", "scripting")
    Notes = "A multi-arch assembly REPL and emulator for your command line."
    Tips = "Interactive assembly REPL with emulation for x86, x64, ARM and other architectures. Ideal for testing shellcode snippets; type /help inside the REPL for the command list."
    Usage = "scare.ps1 -a x64"
    SampleCommands = @(
        "scare.ps1 -a x64"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/netspooky/scare"
    Vendor = "netspooky"
    License = "GPL 2.0 License"
    LicenseUrl = "https://github.com/netspooky/scare/blob/main/LICENSE.md"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "dotnetfile"
    Category = "Programming\dotNET"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\dotNET\dotnetfile_dump.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${GIT_PATH}\dotnetfile\tools\dotnetfile_dump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\dotnetfile\tools\dotnetfile_dump.py"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("pe-analysis", "dotnet")
    Notes = "dotnetfile is a Common Language Runtime (CLR) header parser library for Windows .NET files built in Python. The CLR header is present in every Windows .NET assembly beside the Portable Executable (PE) header. It stores a plethora of metadata information for the managed part of the file."
    Tips = "Dumps CLR header metadata, streams and metadata tables from .NET assemblies without loading them. Use it to compare against dnSpy or ILSpy when a file refuses to decompile."
    Usage = "python C:\git\dotnetfile\tools\dotnetfile_dump.py -f <assembly.exe>"
    SampleCommands = @(
        "python C:\git\dotnetfile\tools\dotnetfile_dump.py -f sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/pan-unit42/dotnetfile"
    Vendor = "Unit42"
    License = "MIT License"
    LicenseUrl = "https://github.com/pan-unit42/dotnetfile/blob/main/LICENSE"
    PythonVersion = ""
}

# Fibratus has its TOOL_DEFINITIONS in release.ps1.

$TOOL_DEFINITIONS += @{
    Name = "ai-fs-proxy"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("ai", "filesystem")
    Notes = "IP over filesystem."
    Tips = "Experimental IP over filesystem proxy for moving traffic through the shared readwrite folder. Read the README before use."
    Usage = "See C:\git\ai-fs-proxy\README.md"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/reuteras/ai-fs-proxy"
    Vendor = "reuteras"
    License = "No license stated"
    LicenseUrl = "https://github.com/reuteras/ai-fs-proxy"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "dfirws-sample-files"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("forensics", "malware-analysis")
    Notes = "Sample files to test forensics tools."
    Tips = "Safe sample files for testing parsers and tools in the sandbox; use them to confirm a tool works before pointing it at evidence."
    Usage = "Browse C:\git\dfirws-sample-files."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/reuteras/dfirws-sample-files"
    Vendor = "reuteras"
    License = "MIT"
    LicenseUrl = "https://github.com/reuteras/dfirws-sample-files/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "MSRC"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("vulnerability", "windows")
    Notes = "Data from Microsoft patch tuesdays."
    Tips = "Snapshots of Microsoft patch Tuesday data. Used by PatchaPalooza for offline lookups of CVEs and affected products."
    Usage = "Browse C:\git\MSRC."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/reuteras/MSRC"
    Vendor = "reuteras"
    License = "No license stated"
    LicenseUrl = "https://github.com/reuteras/MSRC"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "cutter-jupyter"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("reverse-engineering", "plugins")
    Notes = "Jupyter Plugin for Cutter."
    Tips = "Copy the plugin into the Cutter plugins directory to get a Jupyter console inside Cutter. Requires JupyterLab from the Python tools."
    Usage = "Install as a Cutter plugin from C:\git\cutter-jupyter."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/rizinorg/cutter-jupyter"
    Vendor = "rizinorg"
    License = "GPL-3.0 License"
    LicenseUrl = "https://github.com/rizinorg/cutter-jupyter/blob/master/COPYING"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "EVTX-ATTACK-SAMPLES"
    Category = "Files and apps\Log"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".evtx")
    ContextMenuSkipReason = "Reference material, rules or samples used by other tools."
    Tags = @("event-log", "mitre-attack")
    Notes = "Windows Events Attack Samples."
    Tips = "Event log samples for many ATT&CK techniques. Ideal for testing Sigma rules with hayabusa, chainsaw or Zircolite and for learning what an attack looks like in the logs."
    Usage = "hayabusa.exe dfir-timeline -d C:\git\EVTX-ATTACK-SAMPLES -o samples.csv"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/sbousseaden/EVTX-ATTACK-SAMPLES"
    Vendor = "sbousseaden"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/sbousseaden/EVTX-ATTACK-SAMPLES/blob/master/LICENSE.GPL"
    PythonVersion = ""
}


$TOOL_DEFINITIONS += @{
    Name = "sigma"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("sigma", "detection-rules", "siem")
    Notes = "Main Sigma Rule Repository"
    Tips = "Main Sigma rule repository. Convert rules with sigma-cli using the installed backends (elasticsearch, loki, splunk, sqlite) and pipelines (sysmon, windows), or point hayabusa and chainsaw at the rules directory."
    Usage = "sigma convert -t <backend> -p <pipeline> C:\git\sigma\rules"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://sigmahq.io/"
    Vendor = "SigmaHQ"
    License = "Detection Rule License (DRL) 1.1"
    LicenseUrl = "https://github.com/SigmaHQ/sigma/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "Shadow-Pulse"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\Shadow-pulse (csv with information about ransomware groups).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command EZViewer.exe `${GIT_PATH}\Shadow-pulse\Ransomlist.csv"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\Shadow-Pulse\Ransomlist.csv"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("threat-intelligence", "ioc")
    Notes = "Information about ransomware groups (Ransomware Analysis Notes)"
    Tips = "Ransomware group analysis notes with TTPs, tooling and IOCs. Useful reference when attributing an incident to a known group."
    Usage = "Browse C:\git\Shadow-Pulse."
    SampleCommands = @(
        "EZViewer.exe C:\git\Shadow-pulse\Ransomlist.csv"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/StrangerealIntel/Shadow-Pulse"
    Vendor = "StrangerealIntel"
    License = "No license stated"
    LicenseUrl = "https://github.com/StrangerealIntel/Shadow-Pulse"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "PowerSponse"
    Category = "IR"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\IR\PowerSponse.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Import-Module `${GIT_PATH}\PowerSponse\PowerSponse.psd1 ; Get-Help -Name Invoke-PowerSponse"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\PowerSponse\PowerSponse.psd1"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("incident-response", "powershell")
    Notes = "PowerSponse is a PowerShell module focused on targeted containment and remediation during incident response."
    Tips = "Containment and remediation module for remote Windows hosts. It needs network access to the targets, so run it from the network sandbox or from the target environment."
    Usage = "Import-Module C:\git\PowerSponse\PowerSponse.psd1 ; Get-Help Invoke-PowerSponse"
    SampleCommands = @(
        "Import-Module C:\git\PowerSponse\PowerSponse.psd1; Get-Help Invoke-PowerSponse"
    )
    SampleFiles = @()
    Dependencies = @("online")
    Homepage = "https://github.com/swisscom/PowerSponse"
    Vendor = "swisscom"
    License = "MIT License"
    LicenseUrl = "https://github.com/swisscom/PowerSponse/blob/master/LICENSE.md"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "HiddenWave"
    Category = "Utilities\CTF"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\CTF\HiddenWave (and ExWave).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dir"
            Icon     = ""
            WorkDir  = "`${GIT_PATH}\HiddenWave"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\HiddenWave\ExWave.py"
            Expect = "text"
        }
    )
    FileExtensions = @(".wav")
    ContextMenu = @(
        foreach ($extension in @(".wav")) {
            @{
                Extension = $extension
                Name      = "HiddenWave (extract hidden message)"
                Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\git\HiddenWave\ExWave.py -f $args[0]')
            }
        }
    )
    Tags = @("steganography", "audio", "ctf")
    Notes = "Hide Your Secret Message in any Wave Audio File."
    Tips = "Hides or extracts messages in WAV files. Try ExWave.py on suspicious audio in CTF style cases; stego-lsb covers the same for PNG and WAV via LSB."
    Usage = "python C:\git\HiddenWave\ExWave.py -f <audio.wav>"
    SampleCommands = @(
        "python C:\git\HiddenWave\ExWave.py -f audio.wav"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/techchipnet/HiddenWave"
    Vendor = "techchipnet"
    License = "No license stated"
    LicenseUrl = "https://github.com/techchipnet/HiddenWave"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "deobshell"
    Category = "Programming\PowerShell"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\PowerShell\deobshell (main.py).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command .\main.py -h"
            Icon     = ""
            WorkDir  = "`${GIT_PATH}\deobshell"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\deobshell\main.py"
            Expect = "text"
        }
    )
    FileExtensions = @(".ps1")
    ContextMenuSkipReason = "Takes several steps on the command line."
    Tags = @("powershell", "deobfuscation", "malware-analysis")
    Notes = "Powershell script deobfuscation using AST in Python."
    Tips = "Rebuilds obfuscated PowerShell from its AST. Use it after PowerDecode when a script relies on string concatenation and format operators; output goes to stdout so redirect it to a file."
    Usage = "DeobShell is PoC to deobfuscate Powershell using Abstract Syntax Tree (AST) manipulation in Python. The AST is extracted using a Powershell script by calling System.Management.Automation.Language.Parser and writing relevant nodes to an XML file."
    SampleCommands = @(
        "cd C:\git\deobshell; python main.py -h"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/thewhiteninja/deobshell"
    Vendor = "thewhiteninja"
    License = "MIT License"
    LicenseUrl = "https://github.com/thewhiteninja/deobshell/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "BlueTuxedo"
    Category = "OS\Windows"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("windows", "network-analysis", "dns")
    Notes = "A tiny tool built to find and fix common misconfigurations in Active Directory-integrated DNS. Licensed under the Commons Clause, which forbids selling it."
    Tips = "Finds and fixes Active Directory integrated DNS misconfigurations. It needs a domain joined session, so in the sandbox it is mainly for reviewing the checks."
    Usage = "Import-Module C:\git\BlueTuxedo\BlueTuxedo.psd1 ; Invoke-BlueTuxedo"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/jakehildreth/BlueTuxedo"
    Vendor = "jakehildreth"
    License = "Commons Clause License Condition v1.0 (no selling)"
    LicenseUrl = "https://github.com/jakehildreth/BlueTuxedo/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "LeechCore.wiki"
    Category = "Memory"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("memory-forensics", "documentation")
    Notes = "GitHub wiki for LeechCore."
    Tips = "Offline copy of the LeechCore wiki describing the memory acquisition devices and file formats supported by MemProcFS."
    Usage = "Browse C:\git\LeechCore.wiki for documentation."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/ufrisk/LeechCore/wiki"
    Vendor = "Ulf Frisk"
    License = "GPL-3.0 License"
    LicenseUrl = "https://github.com/ufrisk/LeechCore/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "MemProcFS.wiki"
    Category = "Memory"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("memory-forensics", "documentation")
    Notes = "GitHub wiki for MemProcFS"
    Tips = "Offline copy of the MemProcFS wiki. Read the pages on the virtual file system layout and forensic mode before analysing a memory image."
    Usage = "Browse C:\git\MemProcFS.wiki for documentation."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/ufrisk/MemProcFS/wiki"
    Vendor = "Ulf Frisk"
    License = "AGPL-3.0 License"
    LicenseUrl = "https://github.com/ufrisk/MemProcFS/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "gti-dev-kit"
    Category = "Signatures and information\Online tools"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("malware-detection", "threat-intelligence")
    Notes = "The Google Threat Intelligence dev kit is a collection of example code to quickly develop functional integrations with the GTI API, enabling a unified view of the threat landscape and reducing manual effort in threat analysis."
    Tips = "Example integrations for the Google Threat Intelligence API. Requires an API key and the network sandbox."
    Usage = "See the examples in C:\git\gti-dev-kit."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("online")
    Homepage = "https://github.com/VirusTotal/gti-dev-kit"
    Vendor = "VirusTotal"
    License = "No license stated"
    LicenseUrl = "https://github.com/VirusTotal/gti-dev-kit"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "one-extract"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("forensics", "office", "data-extraction")
    Notes = "Python library for extracting objects from OneNote files."
    Tips = "Extracts embedded files and images from OneNote notebooks. Compare with pyOneNote and onedump.py when one parser fails on a malformed file."
    Usage = "python -m one_extract <file.one> -o <output dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/volexity/one-extract"
    Vendor = "Volexity"
    License = "BSD-3-Clause License"
    LicenseUrl = "https://github.com/volexity/one-extract/blob/main/LICENSE.md"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "threat-intel"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("threat-intelligence", "ioc")
    Notes = "Signatures and IoCs from public Volexity blog posts."
    Tips = "YARA rules and IOCs from Volexity blog posts, organised by year. Check the matching post for context on a hit."
    Usage = "yara -r C:\git\threat-intel <dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/volexity/threat-intel"
    Vendor = "Volexity"
    License = "BSD-2-Clause License"
    LicenseUrl = "https://github.com/volexity/threat-intel/blob/main/LICENSE.txt"
    PythonVersion = ""
}

# Zircolite has its TOOL_DEFINITIONS in release.ps1.

$TOOL_DEFINITIONS += @{
    Name = "PatchaPalooza"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\PatchaPalooza.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command .\PatchaPalooza.py -h"
            Icon     = ""
            WorkDir  = "`${GIT_PATH}\PatchaPalooza"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\PatchaPalooza\PatchaPalooza.py"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("vulnerability", "windows", "binary-diffing")
    Notes = "A comprehensive tool that provides an insightful analysis of Microsoft's monthly security updates."
    Tips = "Analyses Microsoft security updates by month or CVE. Works offline against the data in C:\git\MSRC, or fetches live data when run in the network sandbox."
    Usage = "python C:\git\PatchaPalooza\PatchaPalooza.py --help"
    SampleCommands = @(
        "cd C:\git\PatchaPalooza; python PatchaPalooza.py --month Nov --year 2026"
        "cd C:\git\PatchaPalooza; python PatchaPalooza.py --detail CVE-2026-0001"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/reuteras/PatchaPalooza"
    Vendor = "reuteras"
    License = "No license (the README allows any use)"
    LicenseUrl = "https://github.com/reuteras/PatchaPalooza"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "regipy-mcp-server"
    Homepage = "https://github.com/mkorman90/regipy"
    Vendor = "mkorman90"
    License = "MIT License"
    Category = "OS\Windows\Registry"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".reg", ".dat")
    ContextMenuSkipReason = "Server launched by an MCP client."
    Tags = @("registry", "windows", "forensics", "mcp")
    Notes = "regipy repository including regipy MCP server for AI-assisted registry analysis."
    Tips = "The regipy MCP server is at C:\\git\\regipy\\regipy_mcp_server\\server.py. It can be used with opencode-ai for AI-assisted registry hive analysis."
    Usage = "Enable the regipy MCP server in opencode.json (see local\defaults\opencode.json)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    LicenseUrl = "https://github.com/mkorman90/regipy/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "TotalRecall"
    Category = "OS\Windows"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("windows", "forensics")
    Notes = "This tool extracts and displays data from the Recall feature in Windows 11, providing an easy way to access information about your PC's activity snapshots."
    Tips = "Extracts Windows Recall screenshots and the ukg.db database from a user profile. Copy the CoreAIPlatform.00 folder out of the image and point the script at it with --from_folder."
    Usage = "python C:\git\TotalRecall\totalrecall.py --from_folder <copied CoreAIPlatform.00 folder>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/xaitax/TotalRecall"
    Vendor = "xaitax"
    License = "No license stated"
    LicenseUrl = "https://github.com/xaitax/TotalRecall"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "hayabusa-rules"
    Category = "Files and apps\Log"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".evtx")
    ContextMenuSkipReason = "Reference material, rules or samples used by other tools."
    Tags = @("event-log", "detection-rules", "sigma")
    Notes = "Curated Windows event log Sigma rules used in Hayabusa and Velociraptor."
    Tips = "The curated Sigma rules used by hayabusa, also usable with other Sigma tools. Keep the checkout current since detections change often."
    Usage = "hayabusa.exe dfir-timeline -d <evtx dir> -r C:\git\hayabusa-rules -o timeline.csv"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Yamato-Security/hayabusa-rules"
    Vendor = "Yamato-Security"
    License = "Detection Rule License (DRL) 1.1"
    LicenseUrl = "https://github.com/Yamato-Security/hayabusa-rules/blob/main/LICENSE.md"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "MasterParser"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\MasterParser.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command .\MasterParser.ps1 -o Menu"
            Icon     = ""
            WorkDir  = "`${GIT_PATH}\MasterParser"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\git\MasterParser\MasterParser.ps1"
            Expect = "text"
        }
    )
    FileExtensions = @(".log")
    ContextMenuSkipReason = "Reads the logs in its own folder."
    Tags = @("log-analysis", "linux", "security-testing")
    Notes = "MasterParser is a powerful DFIR tool designed for analyzing and parsing Linux logs"
    Tips = "Parses Linux auth, secure, syslog, journal and other logs into CSV and shows a menu of investigation options. Copy the log files out of the Linux image first."
    Usage = ".\MasterParser.ps1 -o Menu (run from C:\git\MasterParser)"
    SampleCommands = @(
        "cd C:\git\MasterParser; .\MasterParser.ps1 -o Menu"
        "cd C:\git\MasterParser; .\MasterParser.ps1 -o Start"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/securityjoes/MasterParser"
    Vendor = "securityjoes"
    License = "MIT"
    LicenseUrl = "https://github.com/securityjoes/MasterParser/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "cutterref"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("reverse-engineering", "documentation", "plugins")
    Notes = "Cutter Instruction Reference Plugin"
    Tips = "Shows the instruction reference documentation for the selected instruction inside Cutter. Copy it into the Cutter plugins directory and restart."
    Usage = "Install as a Cutter plugin from C:\git\cutterref."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Cutter")
    Homepage = "https://github.com/yossizap/cutterref"
    Vendor = "yossizap"
    License = "GPL-2.0 License"
    LicenseUrl = "https://github.com/yossizap/cutterref/blob/master/LICENSE.md"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "marimo-pair"
    Homepage = "https://github.com/marimo-team/marimo-pair"
    Vendor = "marimo-team"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/marimo-team/marimo-pair/blob/main/LICENSE"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("ai", "python", "automation")
    Notes = "Agent skill that lets an AI agent such as opencode-ai run code inside a live marimo notebook session."
    Tips = "Installed as an opencode-ai skill at startup. The skill scripts need bash, curl and jq on PATH: install Git first with dfirws-install.ps1 -Git and run opencode from Git Bash. Start marimo with --no-token so the scripts can discover the server. Use a local model by configuring a provider in opencode.json; remote models only work in the network enabled sandbox."
    Usage = "marimo edit --no-token notebook.py, then ask opencode to pair on the notebook."
    SampleCommands = @("marimo edit --no-token notebook.py")
    SampleFiles = @()
    Dependencies = @("nodejs")
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "yara-rule-skill"
    Homepage = "https://github.com/YARAHQ/yara-rule-skill"
    Vendor = "YARAHQ"
    License = "Various (see the source repositories in the README)"
    LicenseUrl = "https://github.com/YARAHQ/yara-rule-skill#license"
    Category = "Malware Analysis"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yar", ".yara")
    ContextMenuSkipReason = "Reference material, rules or samples used by other tools."
    Tags = @("ai", "yara", "malware-analysis")
    Notes = "Agent skill for writing, reviewing and optimizing YARA rules, with quality checks based on yaraQA."
    Tips = "Installed as an opencode-ai skill at startup, so opencode loads it when you discuss YARA rules. It works with a local model if you configure a provider in opencode.json. The validation script C:\\git\\yara-rule-skill\\yara-rule-skill\\scripts\\validate_rule.py needs the yara-x Python package from the default venv. The repository has no license file."
    Usage = "Ask opencode to review or write a YARA rule. Validate a rule with: C:\\venv\\default\\Scripts\\python.exe C:\\git\\yara-rule-skill\\yara-rule-skill\\scripts\\validate_rule.py rule.yar"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("nodejs")
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "parseusbs"
    Category = "Files and apps\Disk"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\parseUSBs.exe (Registry parser, to extract USB connection artifacts from SYSTEM, SOFTWARE, and NTUSER.dat hives).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command parseusbs.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\parseusbs.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dat", ".hiv", ".hve")
    ContextMenuSkipReason = "Needs several registry hives or a mounted volume."
    Tags = @("forensics", "registry", "windows", "timeline", "cli")
    Notes = "parseUSBs lists the USB devices that have been connected to a Windows computer, with serial numbers, drive letters, users and times. It reads registry hives, or a whole mounted volume."
    Tips = "With -v it also reads event logs and LNK files from the mounted volume; run it in a terminal that is started as administrator. Keep the transaction logs in the same folder as the hives. -o csv writes usb-info.csv and usb-timeline.csv, so set -d to a folder in Desktop\readwrite."
    Usage = "parseusbs.exe -s <SYSTEM> -w <SOFTWARE> -u <NTUSER.DAT> -o csv -d <output folder>, or parseusbs.exe -v <drive letter>:"
    SampleCommands = @(
        "parseusbs.exe -s SYSTEM -w SOFTWARE -u NTUSER.DAT -o csv -d usb-output",
        "parseusbs.exe -v F:"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = ""
    Homepage = "https://github.com/khyrenz/parseusbs"
    Vendor = "Kathryn Hedley (Khyrenz)"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/khyrenz/parseusbs/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "PowerSiem"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\PowerSiem.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command PowerSiem.ps1"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\PowerSiem.ps1"
            Expect = "ASCII text"
        }
    )
    FileExtensions = @()
    ContextMenuSkipReason = "Shows live events and does not read files."
    Tags = @("event-log", "monitoring", "dynamic-analysis", "powershell", "windows")
    Notes = "PowerSiem shows new Sysmon events in the terminal as they happen, such as started processes, network connections and created files."
    Tips = "Useful while running malware in the sandbox. Sysmon must be running: set WSDFIR_SYSMON to Yes in local\config.txt before starting the sandbox. Stop with Ctrl+C. It only shows live events and does not read saved .evtx files."
    Usage = "PowerSiem.ps1"
    SampleCommands = @(
        "PowerSiem.ps1"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = ""
    Homepage = "https://github.com/IppSec/PowerSiem"
    Vendor = "IppSec"
    License = "No license stated"
    LicenseUrl = "https://github.com/IppSec/PowerSiem"
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "git"
