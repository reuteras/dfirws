. ".\resources\download\common.ps1"
$TOOL_DEFINITIONS = @()

# artemis
$status = Get-GitHubRelease -repo "puffyCid/artemis" -path "${SETUP_PATH}\artemis.zip" -match "x86_64-pc-windows-msvc.zip$" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\artemis.zip" -Destination "${TOOLS}" -Target "${TOOLS}\artemis" -MoveFrom "${TOOLS}\artemis-*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "artemis"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\artemis.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command artemis.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "artemis"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".evtx", ".reg")
    ContextMenuSkipReason = "Runs a collection file that describes what to collect."
    Tags = @("forensics", "artifact-extraction", "triage")
    Notes = "Artemis is a tool for extracting and analyzing Windows artifacts. It can be used for triage and forensic analysis of Windows systems, allowing investigators to quickly gather information about the system and its activity."
    Tips = "Collects and parses Windows and macOS artifacts (MFT, registry, event logs, prefetch, shimcache and more) using TOML collection files or JavaScript. Output is JSON or JSONL; use the examples in the repository as templates."
    Usage = "artemis.exe -t <collection.toml> or artemis.exe -j <script.js>"
    SampleCommands = @(
        "artemis.exe -t collection.toml"
        "artemis.exe -j script.js"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://puffycid.github.io/artemis-api"
    Vendor = "puffyCid"
    License = "MIT"
    LicenseUrl = "https://github.com/puffyCid/artemis/blob/main/LICENSE"
    PythonVersion = ""
}

# godap
if (Test-ToolIncluded -ToolName "godap") {
    $status = Get-GitHubRelease -repo "Macmod/godap" -path "${SETUP_PATH}\godap.zip" -match "windows-amd64.zip$" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\godap.zip" -Destination "${TOOLS}\godap" -Target "${TOOLS}\godap" -MoveFrom "${TOOLS}\godap-*"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "godap"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\godap (LDAP tool).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command godap --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "godap"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("windows", "network-analysis", "network")
    Notes = "godap is a tool for analyzing Active Directory LDAP data."
    Tips = "Interactive LDAP and Active Directory browser in the terminal with search, ACL and Kerberos support. Use it from the network sandbox against a lab domain controller or from a domain joined host."
    Usage = "godap <domain controller> -u <user> -p <password>"
    SampleCommands = @(
        "godap 192.0.2.10 -u user@example.com -p password"
    )
    SampleFiles = @()
    Dependencies = @("online")
    Homepage = "https://github.com/Macmod/godap"
    Vendor = "Macmod"
    License = "MIT"
    LicenseUrl = "https://github.com/Macmod/godap/blob/main/LICENSE"
    PythonVersion = ""
}

# BeaconHunter - copied to program files during startup
$status = Get-GitHubRelease -repo "3lp4tr0n/BeaconHunter" -path "${SETUP_PATH}\beaconhunter.zip" -match "BeaconHunter.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\beaconhunter.zip" -o"${TOOLS}\BeaconHunter" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "BeaconHunter"
    Category = "Malware Analysis\Cobalt Strike"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\Cobalt Strike\BeaconHunter.lnk"
            Target   = "`${env:ProgramFiles}\BeaconHunter\BeaconHunter.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "${env:ProgramFiles}\BeaconHunter\BeaconHunter.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dmp", ".exe", ".dll")
    ContextMenuSkipReason = "Watches running processes."
    Tags = @("malware-analysis", "cobalt-strike", "memory-forensics")
    Notes = "Detect and respond to Cobalt Strike beacons using ETW."
    Tips = "Uses ETW to spot Cobalt Strike beacon behaviour on a live system. In dfirws it is only useful when you detonate a sample inside the sandbox itself."
    Usage = "GUI: start from the desktop shortcut on a system with suspected beacons."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/3lp4tr0n/BeaconHunter"
    Vendor = "3lp4tr0n"
    License = "No license stated"
    LicenseUrl = "https://github.com/3lp4tr0n/BeaconHunter"
    PythonVersion = ""
}

# 4n4lDetector - installed in sandbox during startup
if (Test-ToolIncluded -ToolName "4n4lDetector") {
    $status =  Get-GitHubRelease -repo "4n0nym0us/4n4lDetector" -path "${SETUP_PATH}\4n4lDetector.zip" -match "4n4lDetector" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "4n4lDetector"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\4n4lDetector.lnk"
            Target   = "`${env:ProgramFiles}\4n4lDetector\4N4LDetector.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "${env:ProgramFiles}\4N4LDetector\4N4LDetector.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll")
    ContextMenuSkipReason = "Has no documented way to open a file from the command line."
    Tags = @("malware-analysis", "pe-analysis", "detection")
    Notes = "Advanced static analysis tool. The free version is for personal and research use only."
    Tips = "4n4lDetector is a powerful static analysis tool focused on Microsoft Windows executables, libraries, drivers, and memory dumps, while its integrated modules can analyze virtually any file type with reliable performance and accurate detection.

    It performs deep inspection of Portable Executable (PE) structures, sections, headers, and resources to identify anomalies, obfuscation layers, and embedded malicious components. Beyond standard PE analysis, its specialized modules extract and classify strings, metadata, and embedded code from non-PE files, extending its scope to a wide range of binary formats."
    Usage = "GUI: start from the desktop shortcut and drop a PE file on the window."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/4n0nym0us/4n4lDetector"
    Vendor = "4n0nym0us"
    License = "Freeware (personal and research use only)"
    LicenseUrl = "https://github.com/4n0nym0us/4n4lDetector#license-of-use"
    PythonVersion = ""
}

# aLEAPP
# Since 2026 the Windows release is one portable program, aleapp.exe: the command
# line when given arguments and the window without them. There is no separate
# aleappGUI.exe any more. The old "*Windows.zip" pattern only matched old releases.
$status = Get-GitHubRelease -repo "abrignoni/aLEAPP" -path "${SETUP_PATH}\aleapp.zip" -match "ALEAPP-[^/]*-windows-x64-portable\.zip$" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\aleapp.zip" -Destination "${TOOLS}\aleapp" -Target "${TOOLS}\aleapp"
    Copy-Item ${TOOLS}\aleapp\aleapp.exe ${TOOLS}\bin\
    Remove-Item "${TOOLS}\aleapp" -Recurse -Force
}
# Remove the GUI build and archive left by older updates.
Remove-Item "${TOOLS}\bin\aleappGUI.exe", "${SETUP_PATH}\aleappGUI.zip" -Force -ErrorAction SilentlyContinue

$TOOL_DEFINITIONS += @{
    Name = "aLEAPP"
    Category = "Files and apps\Mobile"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\aleapp (Android Logs, Events, and Protobuf Parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command aleapp.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\aleappGUI.lnk"
            Target   = "`${TOOLS}\bin\aleapp.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "aleapp"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".tar", ".zip")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Mobile forensics"
            Name      = "aLEAPP (Android filesystem)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\aleapp.exe -t fs -i $args[0] -o (New-Item -ItemType Directory -Path aleapp-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName')
        }
    )
    Tags = @("mobile-forensics", "android", "artifact-extraction")
    Notes = "ALEAPP is a tool for parsing and analyzing Android logs, events, and protobuf files. It can be used to extract artifacts from Android devices and analyze them in a structured way."
    Tips = "Accepts tar, zip or extracted folders from Android devices. aleapp.exe opens the window when started without arguments (the aleappGUI shortcut); reports are HTML under the output folder. It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Artifact support changes fast, so keep it updated."
    Usage = "aleapp.exe -t fs -i <extraction folder> -o <output dir>"
    SampleCommands = @(
        "aleapp.exe -t zip -i android.zip -o output"
        "aleapp.exe -t fs -i extracted -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/abrignoni/ALEAPP"
    Vendor = "abrignoni"
    License = "MIT"
    LicenseUrl = "https://github.com/abrignoni/ALEAPP/blob/main/LICENSE"
    PythonVersion = ""
}

# iLEAPP
# Since 2026 the Windows release is one portable program, ileapp.exe: the command
# line when given arguments and the window without them. There is no separate
# ileappGUI.exe any more. The old "*Windows.zip" pattern only matched old releases.
$status = Get-GitHubRelease -repo "abrignoni/iLEAPP" -path "${SETUP_PATH}\ileapp.zip" -match "iLEAPP-[^/]*-windows-x64-portable\.zip$" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\ileapp.zip" -Destination "${TOOLS}\ileapp" -Target "${TOOLS}\ileapp"
    Copy-Item ${TOOLS}\ileapp\ileapp.exe ${TOOLS}\bin\
    Remove-Item "${TOOLS}\ileapp" -Recurse -Force
}
# Remove the GUI build and archive left by older updates.
Remove-Item "${TOOLS}\bin\ileappGUI.exe", "${SETUP_PATH}\ileappGUI.zip" -Force -ErrorAction SilentlyContinue

$TOOL_DEFINITIONS += @{
    Name = "iLEAPP"
    Category = "Files and apps\Mobile"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\ileapp (iOS Logs, Events, And Plists Parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ileapp.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\iLEAPPGUI.lnk"
            Target   = "`${TOOLS}\bin\ileapp.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "ileapp"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".tar", ".zip")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Mobile forensics"
            Name      = "iLEAPP (iOS filesystem)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\ileapp.exe -t fs -i $args[0] -o (New-Item -ItemType Directory -Path ileapp-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName')
        }
    )
    Tags = @("mobile-forensics", "artifact-extraction")
    Notes = "iLEAPP is a tool for parsing and analyzing iOS logs, events, and plists. It can be used to extract artifacts from iOS devices and analyze them in a structured way."
    Tips = "Works on iTunes backups, full file system extractions and sysdiagnose archives. ileapp.exe opens the window when started without arguments (the iLEAPPGUI shortcut). It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Use --itunes_password for an encrypted iTunes backup, and pair with iShutdown for shutdown.log analysis."
    Usage = "ileapp.exe -t fs -i <extraction folder> -o <output dir>"
    SampleCommands = @(
        "ileapp.exe -t zip -i ios.zip -o output"
        "ileapp.exe -t fs -i extracted -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/abrignoni/iLEAPP"
    Vendor = "abrignoni"
    License = "MIT"
    LicenseUrl = "https://github.com/abrignoni/iLEAPP/blob/main/LICENSE"
    PythonVersion = ""
}

# RLEAPP
# One portable program like ALEAPP and iLEAPP: the command line when given
# arguments and the window without them.
if (Test-ToolIncluded -ToolName "RLEAPP") {
    $status = Get-GitHubRelease -repo "abrignoni/RLEAPP" -path "${SETUP_PATH}\rleapp.zip" -match "RLEAPP-[^/]*-windows-x64-portable\.zip$" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\rleapp.zip" -Destination "${TOOLS}\rleapp" -Target "${TOOLS}\rleapp"
        Copy-Item ${TOOLS}\rleapp\rleapp.exe ${TOOLS}\bin\
        Remove-Item "${TOOLS}\rleapp" -Recurse -Force
    }
}

$TOOL_DEFINITIONS += @{
    Name = "RLEAPP"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\rleapp (Returns Logs Events And Properties Parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rleapp.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\RLEAPP (GUI).lnk"
            Target   = "`${TOOLS}\bin\rleapp.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "rleapp"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("forensics", "artifact-extraction", "parsing")
    Notes = "RLEAPP parses returns from service providers, such as the data that Google, Meta, Apple, Snapchat and others hand over for a legal request, into a browsable HTML report and a LAVA file."
    Tips = "Point it at the folder or zip received from the provider and write the report to Desktop\readwrite. rleapp.exe opens the window when started without arguments (the RLEAPP (GUI) shortcut). It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Batch LEAPP can run it over a folder of inputs."
    Usage = "rleapp.exe -t <fs|zip|tar|file> -i <input> -o <output dir>"
    SampleCommands = @(
        "rleapp.exe -t zip -i return.zip -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/abrignoni/RLEAPP"
    Vendor = "abrignoni"
    License = "MIT"
    LicenseUrl = "https://github.com/abrignoni/RLEAPP/blob/main/LICENSE"
    PythonVersion = ""
}

# VLEAPP
# One portable program like ALEAPP and iLEAPP: the command line when given
# arguments and the window without them.
if (Test-ToolIncluded -ToolName "VLEAPP") {
    $status = Get-GitHubRelease -repo "abrignoni/VLEAPP" -path "${SETUP_PATH}\vleapp.zip" -match "VLEAPP-[^/]*-windows-x64-portable\.zip$" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\vleapp.zip" -Destination "${TOOLS}\vleapp" -Target "${TOOLS}\vleapp"
        Copy-Item ${TOOLS}\vleapp\vleapp.exe ${TOOLS}\bin\
        Remove-Item "${TOOLS}\vleapp" -Recurse -Force
    }
}

$TOOL_DEFINITIONS += @{
    Name = "VLEAPP"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\vleapp (Vehicle Logs Events And Properties Parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command vleapp.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\VLEAPP (GUI).lnk"
            Target   = "`${TOOLS}\bin\vleapp.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "vleapp"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("forensics", "artifact-extraction", "parsing")
    Notes = "VLEAPP parses vehicle infotainment and telematics extractions into a browsable HTML report and a LAVA file."
    Tips = "Accepts folders, zip and tar extractions from vehicle systems and write the report to Desktop\readwrite. vleapp.exe opens the window when started without arguments (the VLEAPP (GUI) shortcut). It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Batch LEAPP can run it over a folder of inputs."
    Usage = "vleapp.exe -t <fs|zip|tar|file> -i <input> -o <output dir>"
    SampleCommands = @(
        "vleapp.exe -t zip -i vehicle.zip -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/abrignoni/VLEAPP"
    Vendor = "abrignoni"
    License = "MIT"
    LicenseUrl = "https://github.com/abrignoni/VLEAPP/blob/main/LICENSE"
    PythonVersion = ""
}

# DLEAPP
# One portable program like ALEAPP and iLEAPP: the command line when given
# arguments and the window without them.
if (Test-ToolIncluded -ToolName "DLEAPP") {
    $status = Get-GitHubRelease -repo "abrignoni/DLEAPP" -path "${SETUP_PATH}\dleapp.zip" -match "DLEAPP-[^/]*-windows-x64-portable\.zip$" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\dleapp.zip" -Destination "${TOOLS}\dleapp" -Target "${TOOLS}\dleapp"
        Copy-Item ${TOOLS}\dleapp\dleapp.exe ${TOOLS}\bin\
        Remove-Item "${TOOLS}\dleapp" -Recurse -Force
    }
}

$TOOL_DEFINITIONS += @{
    Name = "DLEAPP"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\dleapp (Desktop Logs Events And Protobuf Parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dleapp.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\DLEAPP (GUI).lnk"
            Target   = "`${TOOLS}\bin\dleapp.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "dleapp"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("forensics", "artifact-extraction", "browser-forensics")
    Notes = "DLEAPP triages desktop application artifacts, mainly Electron and Chromium based applications, into a browsable HTML report and a LAVA file."
    Tips = "Point it at a collected user profile or application folder and write the report to Desktop\readwrite. dleapp.exe opens the window when started without arguments (the DLEAPP (GUI) shortcut). It unpacks itself to a temporary folder on every start, so it takes a few seconds to start, and it exits 1 when a run fails. Batch LEAPP can run it over a folder of inputs."
    Usage = "dleapp.exe -t <fs|zip|tar|file> -i <input> -o <output dir>"
    SampleCommands = @(
        "dleapp.exe -t zip -i collection.zip -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/abrignoni/DLEAPP"
    Vendor = "abrignoni"
    License = "MIT"
    LicenseUrl = "https://github.com/abrignoni/DLEAPP/blob/main/LICENSE"
    PythonVersion = ""
}

# Batch LEAPP
$status = Get-GitHubRelease -repo "abrignoni/batch-leapp" -path "${SETUP_PATH}\batch-leapp.zip" -match "Batch-LEAPP-windows-x64\.zip$" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\batch-leapp.zip" -Destination "${TOOLS}\batch-leapp" -Target "${TOOLS}\batch-leapp"
}

$TOOL_DEFINITIONS += @{
    Name = "Batch LEAPP"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\batch-leapp (run a LEAPP over a folder of extractions).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${TOOLS}\batch-leapp\batch-leapp.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\Batch LEAPP.lnk"
            Target   = "`${TOOLS}\batch-leapp\Batch LEAPP.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\batch-leapp\batch-leapp.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("forensics", "mobile-forensics", "automation", "triage")
    Notes = "Batch LEAPP finds every extraction archive and disk image under a folder and runs ALEAPP, iLEAPP, RLEAPP, VLEAPP or DLEAPP on each one. It writes one report folder per input, a SHA-256 manifest and a master index.html that links all reports."
    Tips = "Point the LEAPP tool field at C:\Tools\bin\aleapp.exe, ileapp.exe, rleapp.exe, vleapp.exe or dleapp.exe and the output folder at Desktop\readwrite. It refuses tools with gui in the name. Use --dry-run to see the commands first and -j to run several inputs in parallel."
    Usage = "batch-leapp.exe <input dir> <output dir> --leapp C:\Tools\bin\ileapp.exe"
    SampleCommands = @(
        "C:\Tools\batch-leapp\batch-leapp.exe extractions output --leapp C:\Tools\bin\ileapp.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/abrignoni/batch-leapp"
    Vendor = "abrignoni"
    License = "MIT"
    LicenseUrl = "https://github.com/abrignoni/batch-leapp/blob/main/LICENSE"
    PythonVersion = ""
}

# LAVA
# An electron-builder (NSIS) installer, not a portable zip, so it is
# installed on demand with dfirws-install.ps1 -Lava. Freeware EULA:
# downloaded from upstream on the host, never redistributed.
if (Test-ToolIncluded -ToolName "LAVA") {
    $status = Get-GitHubRelease -repo "leapps-org/LAVA-releases" -path "${SETUP_PATH}\lava.exe" -match "LAVA-[^/]*-Windows_x64-Setup\.exe$" -check "PE32"
}

$TOOL_DEFINITIONS += @{
    Name = "LAVA"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\LAVA (runs dfirws-install -Lava).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Lava"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Lava"
    Verify = @(
        @{
            Type = "command"
            Name = "LAVA"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".lava")
    ContextMenuSkipReason = "The case is opened in the program."
    Tags = @("forensics", "mobile-forensics", "timeline", "viewer", "gui")
    Notes = "LAVA (LEAPP Artifact Viewer App) opens the _lava_data.lava file that ALEAPP, iLEAPP, RLEAPP, VLEAPP, DLEAPP and GLEAPP write next to their HTML report. It adds case-wide timelines, filtering, tagging and exports across one or more reports."
    Tips = "Install on demand with dfirws-install.ps1 -Lava. Run a LEAPP first with the report in Desktop\readwrite, then open the _lava_data.lava file from the report folder. Batch LEAPP links the .lava file of every report from its master index.html."
    Usage = "dfirws-install.ps1 -Lava"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://leapps.org"
    Vendor = "LEAPPs"
    License = "Freeware EULA"
    LicenseUrl = "https://github.com/leapps-org/LAVA-releases/blob/main/LICENSE"
    PythonVersion = ""
}

# GLEAPP
$status = Get-GitHubRelease -repo "abrignoni/GLEAPP" -path "${SETUP_PATH}\gleapp.zip" -match "GLEAPP-.*-windows-x64-portable.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\gleapp.zip" -Destination "${TOOLS}\gleapp" -Target "${TOOLS}\gleapp"
    Copy-Item ${TOOLS}\gleapp\GLEAPP.exe ${TOOLS}\bin\
    Remove-Item "${TOOLS}\gleapp" -Recurse -Force
}

$TOOL_DEFINITIONS += @{
    Name = "GLEAPP"
    Category = "Utilities\Media"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Media\GLEAPP.lnk"
            Target   = "`${TOOLS}\bin\GLEAPP.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Media\GLEAPP (browser).lnk"
            Target   = "`${TOOLS}\bin\GLEAPP.exe"
            Args     = "web"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "GLEAPP"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".E01", ".vhd", ".vhdx", ".vmdk", ".tar", ".zip")
    ContextMenuSkipReason = "The case is created in the program."
    Tags = @("triage", "metadata", "hashing")
    Notes = "GLEAPP is a triage toolkit for large sets of images and video. It hashes and de-duplicates media, reads metadata, extracts video key frames, matches known-hash lists and opens a local review gallery with find-similar."
    Tips = "Accepts folders, extraction archives and disk images. Create cases under Desktop\readwrite since other folders in the sandbox are lost when it closes. Use the browser shortcut if the GLEAPP window fails to open, it does not need WebView2. No known-hash lists are included."
    Usage = "Start GLEAPP from the shortcut and create a case in the launcher. The Windows build has no command line, only GLEAPP.exe and GLEAPP.exe web. Starting it takes a while since it unpacks itself to a temporary folder."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/abrignoni/GLEAPP"
    Vendor = "abrignoni"
    License = "MIT"
    LicenseUrl = "https://github.com/abrignoni/GLEAPP/blob/main/LICENSE"
    PythonVersion = ""
}

# Zircolite - the release binary includes the Cython flattening kernel, which a
# source install can only build with MSVC.
$status = Get-GitHubRelease -repo "wagga40/Zircolite" -path "${SETUP_PATH}\zircolite.zip" -match "Zircolite-.*-windows-x64.zip$" -check "Zip archive data"
if ($status) {
    if (Test-Path "${TOOLS}\zircolite") {
        Remove-Item "${TOOLS}\zircolite" -Recurse -Force
    }
    Get-ChildItem "${TOOLS}" -Directory -Filter "Zircolite-*-windows-x64" | Remove-Item -Recurse -Force
    Install-ToolFromArchive -Archive "${SETUP_PATH}\zircolite.zip" -Destination "${TOOLS}"
    Get-ChildItem "${TOOLS}" -Directory -Filter "Zircolite-*-windows-x64" | Select-Object -First 1 | Move-Item -Destination "${TOOLS}\zircolite"
}

$TOOL_DEFINITIONS += @{
    Name = "Zircolite"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\zircolite (Standalone SIGMA-based detection tool for EVTX, Auditd, Sysmon for linux, XML or JSONL,NDJSON Logs).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Zircolite.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "Zircolite"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx", ".json", ".xml", ".jsonl")
    ContextMenu = @(
        @{
            Extension = ".evtx"
            Name      = "Zircolite (SIGMA detection)"
            Command   = (New-ExplorerCommand 'Set-Location (New-Item -ItemType Directory -Path zircolite-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop) && C:\Tools\zircolite\Zircolite.exe --events $args[0] --ruleset C:\Tools\zircolite\rules\rules_windows_generic.json')
        }
    )
    Tags = @("log-analysis", "sigma", "detection", "incident-response")
    Notes = "Zircolite is a standalone SIGMA-based detection tool for EVTX, Auditd, Sysmon for linux, XML or JSONL,NDJSON Logs"
    Tips = "Run Zircolite.exe from Desktop\readwrite. The rulesets in C:\Tools\zircolite\rules are from the release. C:\Tools is read-only, so Zircolite.exe -U writes updated rules to .\rules in the current folder, which needs network access. The binary only includes the sysmon, windows-logsources and windows-audit pySigma pipelines (list them with -pl)."
    Usage = "Zircolite.exe --events <evtx folder> --ruleset C:\Tools\zircolite\rules\rules_windows_generic.json"
    SampleCommands = @(
        "Zircolite.exe --events C:\git\EVTX-ATTACK-SAMPLES --ruleset C:\Tools\zircolite\rules\rules_windows_generic.json -o Desktop\readwrite\detected_events.json"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/wagga40/Zircolite"
    Vendor = "wagga40"
    License = "GNU Lesser General Public License v3.0"
    LicenseUrl = "https://github.com/wagga40/Zircolite/blob/master/LICENSE"
    PythonVersion = ""
}

# lessmsi
$status = Get-GitHubRelease -repo "activescott/lessmsi" -path "${SETUP_PATH}\lessmsi.zip" -match "lessmsi-v" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\lessmsi.zip" -Destination "${TOOLS}\lessmsi" -Target "${TOOLS}\lessmsi"
}

$TOOL_DEFINITIONS += @{
    Name = "lessmsi"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\lessmsi (A tool to view and extract the contents of a Windows Installer (.msi) file).lnk"
            Target   = "`${TOOLS}\lessmsi\lessmsi-gui.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "lessmsi"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".msi")
    ContextMenu = @(
        @{
            Extension = ".msi"
            Name      = "lessmsi (list files)"
            Command   = (New-ExplorerCommand 'C:\Tools\lessmsi\lessmsi.exe l -t File $args[0]')
        }
        @{
            Extension = ".msi"
            Name      = "lessmsi (extract to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\lessmsi\lessmsi.exe x $args[0] ((New-Item -ItemType Directory -Path C:\Users\WDAGUtilityAccount\Desktop\readwrite\lessmsi-$(Get-Date -Format yyyyMMdd-HHmmss) -ErrorAction Stop).FullName + [IO.Path]::DirectorySeparatorChar)')
        }
        @{
            Extension = ".msi"
            Name      = "lessmsi-gui"
            Command   = "`"C:\Tools\lessmsi\lessmsi-gui.exe`" `"%1`""
            Icon      = "C:\Tools\lessmsi\lessmsi-gui.exe"
        }
    )
    Tags = @("windows", "data-extraction")
    Notes = "lessmsi is a tool to view and extract the contents of a Windows Installer (.msi) file."
    Tips = "Use lessmsi-gui to browse tables and streams or 'lessmsi l -t Property' to list properties. For malicious MSIs also run msidump, which flags suspicious custom actions and runs YARA on embedded files."
    Usage = "lessmsi x <file.msi> <output dir>\"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://lessmsi.activescott.com"
    Vendor = "activescott"
    License = "MIT"
    LicenseUrl = "https://github.com/activescott/lessmsi/blob/master/LICENSE"
    PythonVersion = ""
}

# Autopsy - available for installation via dfirws-install.ps1
$status = Get-GitHubRelease -repo "sleuthkit/autopsy" -path "${SETUP_PATH}\autopsy.msi" -match "64bit.msi$" -check "Composite Document File V2 Document"
$TOOL_DEFINITIONS += @{
    Name = "Autopsy"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\Autopsy (runs dfirws-install -Autopsy).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Autopsy"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Autopsy"
    Verify = @()
    FileExtensions = @(".dd", ".raw", ".E01", ".img", ".vmdk")
    ContextMenuSkipReason = "The image is added as a data source in a case."
    Tags = @("disk-forensics", "forensics", "gui", "artifact-extraction")
    Notes = "Autopsy is a digital forensics platform that allows users to analyze disk images and extract artifacts from them. It provides a graphical user interface for examining file systems, recovering deleted files, and analyzing network traffic."
    Tips = "Install on demand since it is large. Create the case in the readwrite folder so it survives closing the sandbox, and add modules from autopsy_addon_modules if you need them."
    Usage = "dfirws-install.ps1 -Autopsy"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "http://www.sleuthkit.org/autopsy/"
    Vendor = "sleuthkit"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/sleuthkit/autopsy/blob/develop/LICENSE-2.0.txt"
    PythonVersion = ""
}

# fx
$status = Get-GitHubRelease -repo "antonmedv/fx" -path "${SETUP_PATH}\fx.exe" -match "fx_windows_amd64.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\fx.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "fx"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\fx (Terminal JSON viewer and processor).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command fx -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "fx"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".json", ".jsonl")
    ContextMenu = @(
        @{
            Extension = ".json"
            Name      = "fx (interactive JSON viewer)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\fx.exe $args[0]')
        }
    )
    Tags = @("json", "data-processing", "visualization")
    Notes = "fx is a terminal JSON viewer and processor."
    Tips = "Interactive JSON viewer: use the arrow keys to expand, / to search and JavaScript expressions to filter, for example fx data.json '.items.map(x => x.name)'."
    Usage = "fx file.json"
    SampleCommands = @(
        "fx file.json"
        "fx file.json .field"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://fx.wtf"
    Vendor = "antonmedv"
    License = "MIT"
    LicenseUrl = "https://github.com/antonmedv/fx/blob/master/LICENSE"
    PythonVersion = ""
}

# CobaltStrikeScan
$status = Get-GitHubRelease -repo "Apr4h/CobaltStrikeScan" -path "${SETUP_PATH}\CobaltStrikeScan.exe" -match "CobaltStrikeScan" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\CobaltStrikeScan.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "CobaltStrikeScan"
    Category = "Malware Analysis\Cobalt Strike"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\Cobalt Strike\CobaltStrikeScan.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command CobaltStrikeScan.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "CobaltStrikeScan"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".dmp", ".bin")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".bin", ".dmp")) {
            @{
                Extension = $extension
                Group     = "Code and behavior"
                Name      = "CobaltStrikeScan (beacon configuration)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\CobaltStrikeScan.exe -f $args[0]')
            }
        }
    )
    Tags = @("malware-analysis", "cobalt-strike", "detection")
    Notes = "Scan files or process memory for CobaltStrike beacons and parse their configuration"
    Tips = "Scans files and process memory for Cobalt Strike beacons and prints the parsed configuration. Use -p for a live process or -d for a directory of samples; 1768.py is the Python alternative."
    Usage = "CobaltStrikeScan.exe -f <file or memory dump>"
    SampleCommands = @(
        "CobaltStrikeScan.exe -f sample.bin"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Apr4h/CobaltStrikeScan"
    Vendor = "Apr4h"
    License = "MIT"
    LicenseUrl = "https://github.com/Apr4h/CobaltStrikeScan/blob/master/LICENSE"
    PythonVersion = ""
}

# Audacity
if (Test-ToolIncluded -ToolName "Audacity") {
    $status = Get-GitHubRelease -repo "audacity/audacity" -path "${SETUP_PATH}\audacity.zip" -match "64bit.zip" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\audacity.zip" -Destination "${TOOLS}" -Target "${TOOLS}\audacity" -MoveFrom "${TOOLS}\audacity-*"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Audacity"
    Category = "Utilities\Media"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Media\Audacity.lnk"
            Target   = "`${TOOLS}\Audacity\audacity.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\Audacity\audacity.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".wav", ".mp3", ".flac", ".ogg", ".aiff")
    ContextMenu = @(
        foreach ($extension in @(".wav", ".mp3", ".flac", ".ogg", ".aiff")) {
            @{
                Extension = $extension
                Name      = "Audacity (open audio)"
                Command   = '"C:\Tools\Audacity\audacity.exe" "%1"'
            }
        }
    )
    Tags = @("audio", "steganography")
    Notes = "Audacity is a free and open-source audio editing software."
    Tips = "Use the spectrogram view to find hidden data in audio (CTF steganography) and to review recordings. Export with File -> Export Audio."
    Usage = "GUI: start from the desktop shortcut and open an audio file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://wiki.audacityteam.org/wiki/For_Developers"
    Vendor = "audacity"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/audacity/audacity/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# Ares
$status = Get-GitHubRelease -repo "bee-san/Ares" -path "${SETUP_PATH}\ares.zip" -match "windows" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\ares.zip" -Destination "${TOOLS}\ares" -Target "${TOOLS}\ares"
    Copy-Item "${TOOLS}\ares\ares.exe" "${TOOLS}\bin\" -Force
    Remove-Item "${TOOLS}\ares" -Force -Recurse
}

$TOOL_DEFINITIONS += @{
    Name = "Ares"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\ares.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ares --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "ares"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("malware-analysis", "pe-analysis")
    Notes = "Automated decoding of encrypted text without knowing the key or ciphers used"
    Tips = "Tries many decoders and ciphers automatically and stops when readable output appears. Use -t to raise the timeout for deeper searches; chepy and CyberChef are the manual alternatives."
    Usage = "ares --text <encoded text>"
    SampleCommands = @(
        "ares --text aGVsbG8gd29ybGQ="
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/bee-san/Ares"
    Vendor = "bee-san"
    License = "MIT"
    LicenseUrl = "https://github.com/bee-san/Ares/blob/main/LICENSE"
    PythonVersion = ""
}

# Brim/Zui (Zq) - installed during start
if (Test-ToolIncluded -ToolName "Zui") {
    $status =  Get-GitHubRelease -repo "brimdata/zui" -path "${SETUP_PATH}\zui.exe" -match "exe$" -check "PE32"
}

$TOOL_DEFINITIONS += @{
    Name = "Zui"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\Zui (runs dfirws-install -Zui).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Zui"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Zui"
    Verify = @(
        @{
            Type = "command"
            Name = "zui"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap", ".pcapng", ".zng")
    ContextMenuSkipReason = "The capture is loaded into a pool in the program."
    Tags = @("network-analysis", "pcap")
    Notes = "Zui is a tool for analyzing network traffic. It can read pcap and zng files and provides a powerful query language for analyzing the data."
    Tips = "Install on demand. Loads PCAP (through Zeek), JSON and CSV and lets you query with the Zed language. Good for a first overview of a large capture."
    Usage = "dfirws-install.ps1 -Zui"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.brimdata.io/download/"
    Vendor = "brimdata"
    License = "No license stated"
    LicenseUrl = "https://github.com/brimdata/zui"
    PythonVersion = ""
}

# RDPCacheStitcher
$status = Get-GitHubRelease -repo "BSI-Bund/RdpCacheStitcher" -path "${SETUP_PATH}\RdpCacheStitcher.zip" -match "win64" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\RdpCacheStitcher.zip" -Destination "${TOOLS}" -Target "${TOOLS}\RdpCacheStitcher" -MoveFrom "${TOOLS}\RdpCacheStitcher_*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "RDPCacheStitcher"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\RdpCacheStitcher.lnk"
            Target   = "`${TOOLS}\RdpCacheStitcher\RdpCacheStitcher.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\RdpCacheStitcher\RdpCacheStitcher.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    ContextMenuSkipReason = "Select extracted bitmap tiles in the application."
    Tags = @("network", "forensics", "windows")
    Notes = "RdpCacheStitcher is a tool for analyzing RDP cache files."
    Tips = "Open a folder of extracted RDP bitmap tiles. Extract the tiles from the cache with bmc-tools first."
    Usage = "GUI: start from the desktop shortcut and open the tiles extracted with bmc-tools."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/BSI-Bund/RdpCacheStitcher"
    Vendor = "BSI-Bund"
    License = "LGPL-3.0-or-later"
    LicenseUrl = "https://github.com/BSI-Bund/RdpCacheStitcher#license"
    PythonVersion = ""
}

# ffmpeg
if (Test-ToolIncluded -ToolName "ffmpeg") {
    $status = Get-GitHubRelease -repo "BtbN/FFmpeg-Builds" -path "${SETUP_PATH}\ffmpeg.zip" -match "win64-gpl-7" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\ffmpeg.zip" -Destination "${TOOLS}" -Target "${TOOLS}\ffmpeg" -MoveFrom "${TOOLS}\ffmpeg-*"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "ffmpeg"
    Category = "Utilities\Media"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Media\ffmpeg.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ffmpeg --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "ffmpeg"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".mp4", ".avi", ".mkv", ".mov", ".mp3", ".wav", ".flac", ".ogg", ".aiff", ".m4a", ".aac", ".opus", ".wma", ".amr", ".m4v", ".webm", ".3gp", ".wmv")
    ContextMenu = @(
        foreach ($extension in @(".mp4", ".avi", ".mkv", ".mov", ".mp3", ".wav", ".flac", ".ogg", ".aiff", ".m4a", ".aac", ".opus", ".wma", ".amr", ".m4v", ".webm", ".3gp", ".wmv")) {
            @{
                Extension = $extension
                Name      = "ffprobe (container and streams)"
                Command   = (New-ExplorerCommand 'C:\Tools\ffmpeg\bin\ffprobe.exe -hide_banner -show_format -show_streams $args[0]')
            }
            @{
                Extension = $extension
                Name      = "ffmpeg (sound to WAV in readwrite)"
                Command   = (New-ExplorerCommand 'C:\Tools\ffmpeg\bin\ffmpeg.exe -hide_banner -nostdin -i $args[0] -vn -rf64 auto sound-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).wav')
            }
            @{
                Extension = $extension
                Name      = "ffmpeg (spectrogram PNG to readwrite)"
                Command   = (New-ExplorerCommand 'C:\Tools\ffmpeg\bin\ffmpeg.exe -hide_banner -nostdin -i $args[0] -lavfi showspectrumpic=s=1920x1080 spectrogram-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).png')
            }
        }
    )
    Tags = @("audio", "conversion")
    Notes = "ffmpeg is a free and open-source multimedia framework for processing video and audio files. It can be used to convert between different formats, extract audio from video files, and perform various other multimedia processing tasks."
    Tips = "Convert media or extract audio and frames from video evidence (ffmpeg -i in.mp4 -vf fps=1 frame%04d.png). ffprobe prints container and stream metadata. Convert a recording to WAV to open it in Audacity. A spectrogram can show edits, silence and hidden signals."
    Usage = "ffmpeg -i input.mp4 output.wav"
    SampleCommands = @(
        "ffprobe recording.mp4"
        "ffmpeg -i recording.mp4 recording.wav"
        "ffmpeg -i video.mp4 -vf fps=1 frame-%04d.png"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/BtbN/FFmpeg-Builds"
    Vendor = "BtbN"
    License = "MIT"
    LicenseUrl = "https://github.com/FFmpeg-Builds/FFmpeg-Builds/blob/master/LICENSE"
    PythonVersion = ""
}

# whisper.cpp
. ".\resources\download\whisper-models.ps1"
$whisperModels = @()
if (Test-ToolIncluded -ToolName "whisper.cpp") {
    if (-not (Test-Path variable:WHISPER_MODELS)) { $WHISPER_MODELS = $WHISPER_DEFAULT_MODELS }
    # The newest release can be without files for Windows. An earlier one is used then.
    $status = Get-GitHubRelease -repo "ggml-org/whisper.cpp" -path "${SETUP_PATH}\whisper.zip" -match "/whisper-bin-x64\.zip$" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\whisper.zip" -Destination "${TOOLS}" -Target "${TOOLS}\whisper" -MoveFrom "${TOOLS}\Release"
    }
    $whisperModels = @(Update-WhisperModel -Selected $WHISPER_MODELS)
}

$TOOL_DEFINITIONS += @{
    Name = "whisper.cpp"
    Category = "Utilities\Media"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Media\whisper-cli (speech to text).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command C:\Tools\whisper\whisper-cli.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\whisper\whisper-cli.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".wav", ".mp3", ".flac", ".ogg", ".aiff", ".m4a", ".aac", ".opus", ".wma", ".amr", ".mp4", ".avi", ".mkv", ".mov", ".m4v", ".webm", ".3gp", ".wmv")
    ContextMenu = @(
        foreach ($extension in @(".wav", ".mp3", ".flac", ".ogg", ".aiff", ".m4a", ".aac", ".opus", ".wma", ".amr", ".mp4", ".avi", ".mkv", ".mov", ".m4v", ".webm", ".3gp", ".wmv")) {
            if ($whisperModels) {
                @{
                    Extension = $extension
                    Name      = "Whisper (transcribe Swedish)"
                    Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Invoke-Transcription.ps1 sv $args[0]')
                }
            }
            # The kb- models are only for Swedish.
            if ($whisperModels -notlike "kb-*") {
                @{
                    Extension = $extension
                    Name      = "Whisper (transcribe English)"
                    Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Invoke-Transcription.ps1 en $args[0]')
                }
                @{
                    Extension = $extension
                    Name      = "Whisper (transcribe, detect language)"
                    Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Invoke-Transcription.ps1 auto $args[0]')
                }
            }
        }
    )
    Tags = @("audio", "conversion")
    Notes = "Speech to text that runs offline. Uses the models selected with WHISPER_MODELS in dfirws-config.ps1."
    Tips = "The transcript is a lead, not evidence. Whisper can miss speech and add words that were never said, so listen to the important parts. Models are in C:\Tools\whisper-models. Names with kb- are trained for Swedish by the National Library of Sweden."
    Usage = "Invoke-Transcription.ps1 sv <file> (or en, auto, or another language code)"
    SampleCommands = @(
        "Invoke-Transcription.ps1 sv recording.m4a"
        "Invoke-Transcription.ps1 auto recording.m4a"
    )
    SampleFiles = @()
    Dependencies = @("ffmpeg")
    Homepage = "https://github.com/ggml-org/whisper.cpp"
    Vendor = "ggml-org"
    License = "MIT License"
    LicenseUrl = "https://github.com/ggml-org/whisper.cpp/blob/master/LICENSE"
    PythonVersion = ""
}

# ripgrep
$status = Get-GitHubRelease -repo "BurntSushi/ripgrep" -path "${SETUP_PATH}\ripgrep.zip" -match "x86_64-pc-windows-msvc.zip$" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\ripgrep.zip" -Destination "${TOOLS}" -Target "${TOOLS}\ripgrep" -MoveFrom "${TOOLS}\ripgrep-*"
}

$TOOL_DEFINITIONS += @{
    Name = "ripgrep"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\ripgrep (rg).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rg -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "rg"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("search", "cli")
    Notes = "ripgrep is a fast, modern, and user-friendly command-line search tool."
    Tips = "Very fast recursive search that skips binaries and gitignored paths by default. Use -a to search binaries, -z for compressed files, --hidden to include hidden files and -l to list matching files only."
    Usage = "rg -i '<pattern>' <dir>"
    SampleCommands = @(
        "rg -i password C:\case"
        "rg -l --hidden 192.0.2.10 C:\case"
        "rg -a -o `"https?://[^ ]+`" memory.dmp"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/BurntSushi/ripgrep"
    Vendor = "BurntSushi"
    License = "Unlicense"
    LicenseUrl = "https://github.com/BurntSushi/ripgrep/blob/master/UNLICENSE"
    PythonVersion = ""
}

# binlex
$status = Get-GitHubRelease -repo "c3rb3ru5d3d53c/binlex" -path "${SETUP_PATH}\binlex.zip" -match "windows-amd64\.zip$" -check "Zip archive data"
if ($status) {
    # v2 is only published as release candidates; the zip holds binlex.exe and the bl*.exe helpers in a subfolder.
    & $SEVENZIP e -aoa "${SETUP_PATH}\binlex.zip" -o"${TOOLS}\bin" "*.exe" -r | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "binlex"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\binlex (A Binary Genetic Traits Lexer).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command binlex.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\blyara.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command blyara -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "binlex"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf", ".bin")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".elf")) {
            @{
                Extension = $extension
                Group     = "Details"
                Name      = "binlex (code traits to readwrite)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\binlex.exe -i $args[0] -o binlex-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).json')
            }
        }
    )
    Tags = @("malware-analysis", "binary-analysis", "binary-diffing")
    Notes = "binlex is a binary genetic traits lexer for malware analysis. Version 2 also installs the helpers blelfsym, blhash, blimage, blmachosym, blpdb, blrizin and blyara."
    Tips = "Extracts genetic traits (byte and instruction patterns) from PE and ELF code for similarity analysis. Compare traits between samples to cluster a malware family or write YARA rules."
    Usage = "binlex -i <file> -o traits.json"
    SampleCommands = @(
        "binlex.exe -i sample.exe -o traits.json"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/c3rb3ru5d3d53c/binlex"
    Vendor = "c3rb3ru5d3d53c"
    License = "MIT"
    LicenseUrl = "https://github.com/c3rb3ru5d3d53c/binlex/blob/master/LICENSE"
    PythonVersion = ""
}

# cmder - installed during start
if (Test-ToolIncluded -ToolName "cmder") {
    $status =  Get-GitHubRelease -repo "cmderdev/cmder" -path "${SETUP_PATH}\cmder.7z" -match "cmder.7z" -check "7-zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "cmder"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\cmder (runs dfirws-install -Cmder).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Cmder"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -CMDer"
    Verify = @(
        @{
            Type = "command"
            Name = "Cmder"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("terminal", "shell")
    Notes = "Cmder is a console emulator for Windows."
    Tips = "Alternative console emulator. Windows Terminal is the default in dfirws, so Cmder is optional."
    Usage = "Start Cmder from the Tools folder."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://cmder.app"
    Vendor = "cmderdev"
    License = "MIT"
    LicenseUrl = "https://github.com/cmderdev/cmder/blob/master/LICENSE"
    PythonVersion = ""
}

# Recaf
if (Test-ToolIncluded -ToolName "Recaf") {
    $status = Get-GitHubRelease -repo "Col-E/Recaf" -path "${SETUP_PATH}\recaf.jar" -match "jar-with-dependencies.jar" -check "Java archive data \(JAR\)"
    if ($status) {
        Copy-Item ${SETUP_PATH}\recaf.jar ${TOOLS}\lib\recaf.jar
        Set-Content -Encoding Ascii -Path "${TOOLS}\bin\recaf.bat" "@echo off`njava --module-path ${SANDBOX_TOOLS}\javafx-sdk\lib --add-modules javafx.controls -jar C:\Tools\lib\recaf.jar"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Recaf"
    Category = "Programming\Java"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Java\recaf (The modern Java bytecode editor).lnk"
            Target   = "`${TOOLS}\bin\recaf.bat"
            Args     = "`${CLI_TOOL_ARGS} -command recaf.bat"
            Icon     = "`${TOOLS}\lib\recaf.jar"
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\bin\recaf.bat"
            Expect = "DOS batch"
        }
        @{
            Type = "command"
            Name = "C:\Tools\lib\recaf.jar"
            Expect = "Java archive"
        }
    )
    FileExtensions = @(".class", ".jar")
    ContextMenu = @(
        foreach ($extension in @(".class", ".jar")) {
            @{
                Extension = $extension
                Name      = "Recaf (open bytecode)"
                Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Open-JavaViewer.ps1 Recaf $args[0]')
            }
        }
    )
    Tags = @("reverse-engineering", "java", "decompiler", "deobfuscation")
    Notes = "Recaf is a modern Java bytecode editor."
    Tips = "Modern Java bytecode editor and decompiler. Open a JAR or class file and switch the decompiler in the configuration if one fails on obfuscated code."
    Usage = "recaf.bat"
    SampleCommands = @(
        "recaf.bat"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://recaf.coley.software"
    Vendor = "Col-E"
    License = "MIT"
    LicenseUrl = "https://github.com/Col-E/Recaf/blob/master/LICENSE"
    PythonVersion = ""
}

# DBeaver
if (Test-ToolIncluded -ToolName "DBeaver") {
    $status = Get-GitHubRelease -repo "dbeaver/dbeaver" -path "${SETUP_PATH}\dbeaver.zip" -match "win32.win32.x86_64.zip" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\dbeaver.zip" -Destination "${TOOLS}" -Target "${TOOLS}\dbeaver"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "DBeaver"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\dbeaver (runs dfirws-install -DBeaver).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -DBeaver"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Dbeaver"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Program Files\dbeaver\dbeaver.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db", ".sqlite", ".sqlite3", ".sql")
    ContextMenuSkipReason = "Needs a database connection, which is created in the program."
    Tags = @("database", "gui")
    Notes = "DBeaver is a database management tool."
    Tips = "Install on demand for querying SQLite, H2 and other databases with a full GUI. Open evidence databases read-only and work on copies."
    Usage = "dfirws-install.ps1 -DBeaver"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://dbeaver.io"
    Vendor = "dbeaver"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/dbeaver/dbeaver/blob/devel/LICENSE.md"
    PythonVersion = ""
}

# Dumpbin from Visual Studio
$status = Get-GitHubRelease -repo "Delphier/dumpbin" -path "${SETUP_PATH}\dumpbin.zip" -match "dumpbin" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\dumpbin.zip" -Destination "${TOOLS}\dumpbin" -Target "${TOOLS}\dumpbin"
}

$TOOL_DEFINITIONS += @{
    Name = "Dumpbin"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\dumpbin (Microsoft COFF Binary File Dumper).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dumpbin.exe"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "dumpbin"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".obj", ".lib")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".obj", ".lib")) {
            @{
                Extension = $extension
                Group     = "Details"
                Name      = "dumpbin (headers)"
                Command   = (New-ExplorerCommand 'C:\Tools\dumpbin\dumpbin.exe /headers $args[0]')
            }
        }
        foreach ($extension in @(".exe", ".dll", ".obj", ".lib")) {
            @{
                Extension = $extension
                Group     = "Details"
                Name      = "dumpbin (imports and exports)"
                Command   = (New-ExplorerCommand 'C:\Tools\dumpbin\dumpbin.exe /imports /exports $args[0]')
            }
        }
    )
    Tags = @("pe-analysis", "reverse-engineering")
    Notes = "Microsoft COFF Binary File Dumper: Extract from Visual Studio MSVC Tools"
    Tips = "Microsoft's PE dumper from the MSVC tools: /dependents and /imports for DLL imports, /exports for exports, /disasm for a quick disassembly and /rawdata for section bytes."
    Usage = "dumpbin.exe /headers /imports <file.exe>"
    SampleCommands = @(
        "dumpbin.exe /headers sample.exe"
        "dumpbin.exe /imports sample.exe"
        "dumpbin.exe /exports sample.dll"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://learn.microsoft.com/en-us/cpp/build/reference/dumpbin-options"
    Vendor = "Delphier"
    License = "Proprietary (Microsoft Visual Studio)"
    LicenseUrl = "https://visualstudio.microsoft.com/license-terms/"
    PythonVersion = ""
}

# MaldocTrace
$status = Get-GitHubRelease -repo "debugactiveprocess/MaldocTrace" -path "${SETUP_PATH}\maldocTrace.zip" -match "maldocTrace_.*_windows_amd64.zip$" -check "Zip archive data"
if ($status) {
    & $SEVENZIP e -aoa "${SETUP_PATH}\maldocTrace.zip" -o"${TOOLS}\bin" "maldocTrace.exe" -r | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "MaldocTrace"
    Category = "Files and apps\Office"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\maldocTrace (analyze Office documents).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command maldocTrace.exe"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "maldocTrace"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".doc", ".docm", ".docx", ".xls", ".xlsm", ".xlsb", ".xlsx", ".ppt", ".pptm", ".pptx", ".rtf", ".one", ".eml", ".msg", ".dot", ".dotm", ".dotx", ".xlt", ".xltm", ".xltx", ".pot", ".potm", ".potx", ".ppsx", ".ppsm", ".pps")
    ContextMenu = @(
        foreach ($maldocExtension in @(".doc", ".docm", ".docx", ".dot", ".dotm", ".dotx", ".xls", ".xlsb", ".xlsm", ".xlsx", ".xlt", ".xltm", ".xltx", ".ppt", ".pptm", ".pptx", ".pot", ".potm", ".potx", ".ppsx", ".ppsm", ".pps", ".rtf", ".one", ".eml", ".msg")) {
            @{
                Extension = $maldocExtension
                Name      = "maldocTrace (analyze)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\maldocTrace.exe analyze $args[0]')
            }
        }
    )
    Tags = @("office", "vba", "malware-analysis", "emulation", "static-analysis", "ioc")
    Notes = "MaldocTrace analyzes malicious Office documents without running them. It emulates VBA and Excel 4.0 macros, rebuilds stomped macros from p-code, detects Equation Editor and CVE-2017-0199 exploits and triages RTF, OneNote, emails and archives into a verdict and IOCs."
    Tips = "Archives are read in memory with the passwords infected, malware and virus. For the dfirws samples add --password dfirwsTesting. Use --format json for the full report, --dump-payloads <dir> to save decoded payloads and analyze <dir> --recursive --format jsonl for a folder."
    Usage = "maldocTrace analyze <file> [--format json|text|jsonl] [--password PW] [--dump-payloads DIR]"
    SampleCommands = @(
        "maldocTrace analyze C:\git\dfirws-sample-files\DOCM\IcedID\2c60ce4900f8a5f108c58fc05a7705c27a62eed29e1fc230df86d652ef0b45ac.zip --password dfirwsTesting"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/debugactiveprocess/MaldocTrace"
    Vendor = "debugactiveprocess"
    License = "Apache License 2.0"
    LicenseUrl = "https://github.com/debugactiveprocess/MaldocTrace/blob/main/LICENSE"
    PythonVersion = ""
}

# dnSpy 32-bit and 64-bit
$status = Get-GitHubRelease -repo "dnSpyEx/dnSpy" -path "${SETUP_PATH}\dnSpy32.zip" -match "win32" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\dnSpy32.zip" -Destination "${TOOLS}\dnSpy32" -Target "${TOOLS}\dnSpy32"
}
$status = Get-GitHubRelease -repo "dnSpyEx/dnSpy" -path "${SETUP_PATH}\dnSpy64.zip" -match "win64" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\dnSpy64.zip" -Destination "${TOOLS}\dnSpy64" -Target "${TOOLS}\dnSpy64"
}

$TOOL_DEFINITIONS += @{
    Name = "dnSpy"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\dnSpy32.lnk"
            Target   = "`${TOOLS}\dnSpy32\dnSpy.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\dnSpy64.lnk"
            Target   = "`${TOOLS}\dnSpy64\dnSpy.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\dnSpy64\bin\dnSpy.dll"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".scr", ".com")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".scr", ".com")) {
            @{
                Extension = $extension
                Group     = "Code and behavior"
                Name      = "dnSpy (.NET)"
                Command   = "`"C:\Tools\dnSpy64\dnSpy.exe`" `"%1`""
                Icon      = "C:\Tools\dnSpy64\dnSpy.exe"
            }
        }
    )
    Tags = @("dotnet", "debugging", "reverse-engineering")
    Notes = "dnSpy is a .NET debugger and decompiler. It can be used to analyze and debug .NET applications, including malware."
    Tips = "Decompile, edit and debug .NET assemblies. Use the 32 bit build for x86 assemblies when debugging; for obfuscated code run de4dot first or compare with ILSpy output."
    Usage = "GUI: start dnSpy (32 or 64 bit) and open a .NET assembly."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/dnSpyEx/dnSpy"
    Vendor = "dnSpyEx"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/dnSpyEx/dnSpy/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# Dokany - available for manual installation
if (Test-ToolIncluded -ToolName "Dokany") {
    $status =  Get-GitHubRelease -repo "dokan-dev/dokany" -path "${SETUP_PATH}\dokany.msi" -match "Dokan_x64.msi" -check "Composite Document File V2 Document"
}

$TOOL_DEFINITIONS += @{
    Name = "Dokany"
    Category = "Memory"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Memory\Dokany (runs dfirws-install -Dokany).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Dokany"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Dokany"
    Verify = @()
    FileExtensions = @()
    Tags = @("filesystem", "disk-forensics")
    Notes = "User mode file system library for windows with FUSE Wrapper"
    Tips = "User mode file system driver needed by MemProcFS to mount memory images as a drive letter. Install it before running MemProcFS with the mount option."
    Usage = "dfirws-install.ps1 -Dokany"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "http://dokan-dev.github.io"
    Vendor = "dokan-dev"
    License = "LGPL-3.0 (library, driver) and MIT (samples)"
    LicenseUrl = "https://github.com/dokan-dev/dokany#licensing"
    PythonVersion = ""
}

# mboxviewer
$status = Get-GitHubRelease -repo "eneam/mboxviewer" -path "${SETUP_PATH}\mboxviewer.zip" -match "mbox-viewer.exe"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\mboxviewer.zip" -Destination "${TOOLS}\mboxviewer" -Target "${TOOLS}\mboxviewer"
}

$TOOL_DEFINITIONS += @{
    Name = "mboxviewer"
    Category = "Files and apps\Email"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\Mbox Viewer.lnk"
            Target   = "`${TOOLS}\mboxviewer\mboxview64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\mboxviewer\mboxview64.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".mbox", ".eml")
    ContextMenu = @(
        foreach ($mailExtension in @(".mbox", ".eml")) {
            @{
                Extension = $mailExtension
                Name      = "MBox Viewer"
                Command   = "`"C:\Tools\mboxviewer\mboxview64.exe`" -MAIL_FILE=`"%1`""
                Icon      = "C:\Tools\mboxviewer\mboxview64.exe"
            }
        }
    )
    Tags = @("email", "forensics")
    Notes = "A small but powerful app for viewing MBOX files."
    Tips = "Browse, search and export messages and attachments from MBOX mail archives (Thunderbird, Google Takeout). Large archives are indexed on first open."
    Usage = "GUI: start from the desktop shortcut and open an MBOX file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/eneam/mboxviewer"
    Vendor = "eneam"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/eneam/mboxviewer/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# zstd
$status = Get-GitHubRelease -repo "facebook/zstd" -path "${SETUP_PATH}\zstd.zip" -match "win64.zip$" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa ".\downloads\zstd.zip" -o"${TOOLS}" | Out-Null
    if (Test-Path "${TOOLS}\zstd") {
        Remove-Item "${TOOLS}\zstd" -Recurse -Force
    }
    Move-Item ${TOOLS}\zstd-* "${TOOLS}\zstd" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "zstd"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\zstd.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command zstd -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "zstd"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".zst")
    ContextMenu = @(
        @{
            Extension = ".zst"
            Name      = "Zstandard (decompress to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\zstd\zstd.exe -d $args[0] -o decompressed-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).bin')
        }
        @{
            Extension = ".zst"
            Name      = "Zstandard (test integrity)"
            Command   = (New-ExplorerCommand 'C:\Tools\zstd\zstd.exe -t $args[0]')
        }
    )
    Tags = @("compression", "decompression", "cli")
    Notes = "Zstandard is a fast lossless compression algorithm."
    Tips = "Decompress Zstandard archives, used by some EDR exports and package formats. 'zstd -l' lists archive information and -T0 uses all cores."
    Usage = "zstd -d file.zst"
    SampleCommands = @(
        "zstd -d file.zst"
        "zstd -l file.zst"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "http://www.zstd.net"
    Vendor = "facebook"
    License = "BSD-3-Clause or GPL-2.0"
    LicenseUrl = "https://github.com/meta/zstd/blob/dev/LICENSE"
    PythonVersion = ""
}

# CyberChef
$status = Get-GitHubRelease -repo "gchq/CyberChef" -path "${SETUP_PATH}\CyberChef.zip" -match "CyberChef" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\CyberChef.zip" -Destination "${TOOLS}\CyberChef" -Target "${TOOLS}\CyberChef"
    if (Test-Path "${TOOLS}\CyberChef\CyberChef.html") {
        Remove-Item "${TOOLS}\CyberChef\CyberChef.html" -Force
    }
    Move-Item "${TOOLS}\CyberChef\CyberChef_*" "${TOOLS}\CyberChef\CyberChef.html"

    Add-Type -AssemblyName System.Drawing
    ConvertTo-Icon -bitmapPath "${PWD}\${TOOLS}\CyberChef\images\cyberchef-128x128.png" -iconPath "${PWD}\${TOOLS}\CyberChef\CyberChef.ico"
}

$TOOL_DEFINITIONS += @{
    Name = "CyberChef"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\CyberChef.lnk"
            Target   = "`${TOOLS}\CyberChef\CyberChef.html"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\CyberChef\CyberChef.html"
            Expect = "HTML"
        }
    )
    FileExtensions = @(".bin", ".txt", ".json", ".hex", ".vbe", ".jse")
    ContextMenuSkipReason = "A web page where the file is opened in the browser."
    Tags = @("data-processing", "encoding", "decoding", "deobfuscation", "encryption", "hashing")
    Notes = "CyberChef is a web app for data processing and analysis. It provides a wide range of operations for encoding, decoding, encrypting, decrypting, and analyzing data."
    Tips = "Runs fully offline in the browser. Use the Magic operation to guess encodings and save recipes as URLs for repeatability. Microsoft Script Decoder decodes VBE and JSE scripts. chepy offers the same operations from the command line."
    Usage = "Open CyberChef from the desktop shortcut in a browser."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://gchq.github.io/CyberChef"
    Vendor = "gchq"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/gchq/CyberChef/blob/master/LICENSE"
    PythonVersion = ""
}

# mcp-server-elasticsearch
$status = Get-GitHubRelease -repo "elastic/mcp-server-elasticsearch" -path "${SETUP_PATH}\mcp-server-elasticsearch.exe" -match "windows-x86_64.exe" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "mcp-server-elasticsearch"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\downloads\mcp-server-elasticsearch.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @("")
    Tags = @("mcp", "ai", "log-analysis")
    Notes = "MCP server to connect to elastic 8.X"
    Tips = "Lets an AI assistant query an Elasticsearch cluster through MCP. Only meaningful with network access to the cluster, so use it from the network sandbox."
    Usage = "Configure it in opencode.json with the Elasticsearch URL and API key."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("online")
    Homepage = "https://www.elastic.co/elasticsearch"
    Vendor = "Elastic"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/elastic/mcp-server-elasticsearch/blob/main/LICENSE"
    PythonVersion = ""
}

# redress
$status = Get-GitHubRelease -repo "goretk/redress" -path "${SETUP_PATH}\redress.zip" -match "windows.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\redress.zip" -o"${TOOLS}" | Out-Null
    if (Test-Path "${TOOLS}\redress") {
        Remove-Item "${TOOLS}\redress" -Recurse -Force
    }
    Move-Item ${TOOLS}\redress-* ${TOOLS}\redress
}

$TOOL_DEFINITIONS += @{
    Name = "redress"
    Category = "Programming\Go"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Go\Redress.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Redress.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "redress"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".elf")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".elf")) {
            @{
                Extension = $extension
                Group     = "Code and behavior"
                Name      = "redress (summary)"
                Command   = (New-ExplorerCommand 'C:\Tools\redress\redress.exe info $args[0]')
            }
        }
    )
    Tags = @("reverse-engineering", "golang")
    Notes = "Redress - A tool for analyzing stripped Go binaries."
    Tips = "Recovers package, type and source file information from stripped Go binaries. Use 'Redress.exe packages' and 'Redress.exe types' when Ghidra shows no symbols; GoReSym is the alternative."
    Usage = "Redress.exe info <go binary>"
    SampleCommands = @(
        "Redress.exe info sample.exe"
        "Redress.exe packages --std sample.exe"
        "Redress.exe source sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/goretk/redress"
    Vendor = "goretk"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/goretk/redress/blob/develop/LICENSE"
    PythonVersion = ""
}

# h2database - available for manual installation
if (Test-ToolIncluded -ToolName "h2database") {
    $status = Get-GitHubRelease -repo "h2database/h2database" -path "${SETUP_PATH}\h2database.zip" -match "bundle.jar" -check "Java archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\h2database.zip" -Destination "${TOOLS}\h2database" -Target "${TOOLS}\h2database"
    }
    $status = Get-GitHubRelease -repo "h2database/h2database" -path "${SETUP_PATH}\h2.pdf" -match "h2.pdf"
    if ($status) {
        Copy-Item ${SETUP_PATH}\h2.pdf ${TOOLS}\h2database
    }
}

$TOOL_DEFINITIONS += @{
    Name = "h2database"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\h2 database.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command java -cp `${TOOLS}\h2database\* org.h2.tools.Console"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\h2database\META-INF\MANIFEST.MF"
            Expect = "text"
        }
    )
    FileExtensions = @(".h2.db")
    ContextMenuSkipReason = "Needs a database URL and a user name."
    Tags = @("database", "java")
    Notes = "H2 Database is an open source Java SQL database."
    Tips = "Opens H2 database files found in Java applications. Start the console and connect with jdbc:h2:<path without .mv.db>; use DBeaver for a full GUI."
    Usage = "java -cp C:\Tools\h2database\* org.h2.tools.Console"
    SampleCommands = @(
        "java -cp C:\Tools\h2database\* org.h2.tools.Console"
        "java -cp C:\Tools\h2database\* org.h2.tools.Shell -url jdbc:h2:C:/case/database -user sa -sql `"SHOW TABLES`""
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://h2database.com"
    Vendor = "h2database"
    License = "MPL-2.0 or EPL-1.0"
    LicenseUrl = "https://github.com/h2database/h2database/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# INDXRipper
$status = Get-GitHubRelease -repo "harelsegev/INDXRipper" -path "${SETUP_PATH}\indxripper.zip" -match "amd64.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\indxripper.zip" -Destination "${TOOLS}\INDXRipper" -Target "${TOOLS}\INDXRipper"
}

$TOOL_DEFINITIONS += @{
    Name = "INDXRipper"
    Category = "Files and apps\Disk"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\INDXRipper.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command INDXRipper.exe -h"
            Icon     = "`${TOOLS}\INDXRipper\INDXRipper.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "INDXRipper"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dd", ".raw", ".img", ".001")
    ContextMenu = @(
        foreach ($extension in @(".dd", ".raw", ".img", ".001")) {
            @{
                Extension = $extension
                Name      = "INDXRipper (NTFS partition to CSV)"
                Command   = (New-ExplorerCommand 'C:\Tools\INDXRipper\INDXRipper.exe $args[0] indx-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv')
            }
        }
    )
    Tags = @("ntfs", "filesystem", "forensics", "metadata")
    Notes = "Carve file metadata from NTFS index (`$I30) attributes"
    Tips = "Select an NTFS partition image. For a whole disk use the CLI and supply the partition offset with -o."
    Usage = "INDXRipper.exe ntfs.001 output.csv"
    SampleCommands = @(
        "INDXRipper.exe image.dd output.csv"
        "INDXRipper.exe -o 2048 -f bodyfile image.dd output.bodyfile"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/harelsegev/INDXRipper"
    Vendor = "harelsegev"
    License = "MIT"
    LicenseUrl = "https://github.com/harelsegev/INDXRipper/blob/main/LICENSE"
    PythonVersion = ""
}

# dll_to_exe
$status = Get-GitHubRelease -repo "hasherezade/dll_to_exe" -path "${SETUP_PATH}\dll_to_exe.exe" -match "dll_to_exe.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\dll_to_exe.exe ${TOOLS}\bin
}

$TOOL_DEFINITIONS += @{
    Name = "dll_to_exe"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\dll_to_exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dll_to_exe.exe"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "dll_to_exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dll", ".exe")
    ContextMenuSkipReason = "The result runs the DLL when it is started, so convert it from the terminal."
    Tags = @("pe-analysis", "conversion")
    Notes = "Converts a DLL into EXE"
    Tips = "Converts a DLL to an EXE with a chosen export as entry point so it can be run or debugged standalone in x64dbg."
    Usage = "dll_to_exe.exe <input.dll> <output.exe>"
    SampleCommands = @(
        "dll_to_exe.exe sample.dll sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://hshrzd.wordpress.com/2016/07/21/how-to-turn-a-dll-into-a-standalone-exe/"
    Vendor = "hasherezade"
    License = "No license stated"
    LicenseUrl = "https://github.com/hasherezade/dll_to_exe"
    PythonVersion = ""
}

# HollowsHunter
$status = Get-GitHubRelease -repo "hasherezade/hollows_hunter" -path "${SETUP_PATH}\hollows_hunter.exe" -match "hollows_hunter64.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\hollows_hunter.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "HollowsHunter"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\hollows_hunter (Scans running processes. Recognizes and dumps a variety of in-memory implants).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command hollows_hunter.exe /help"
            Icon     = "`${TOOLS}\bin\hollows_hunter.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "hollows_hunter"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".dmp")
    ContextMenuSkipReason = "Requires a live process as input."
    Tags = @("malware-analysis", "pe-analysis", "dynamic-analysis")
    Notes = "Scans running processes. Recognizes and dumps a variety of in-memory implants"
    Tips = "Scans all running processes with PE-sieve to find hollowed, injected or patched code and dumps it. Use it in the sandbox after detonating a sample; /dir sets the dump folder and /imp reconstructs imports."
    Usage = "hollows_hunter.exe /pid <pid> (or /loop to scan continuously)"
    SampleCommands = @(
        "hollows_hunter.exe"
        "hollows_hunter.exe /pid 1234"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/hasherezade/hollows_hunter/wiki"
    Vendor = "hasherezade"
    License = "BSD-2-Clause"
    LicenseUrl = "https://github.com/hasherezade/hollows_hunter/blob/master/LICENSE"
    PythonVersion = ""
}

# PE-bear
$status = Get-GitHubRelease -repo "hasherezade/pe-bear" -path "${SETUP_PATH}\pebear.zip" -match "x64_win_vs19.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\pebear.zip" -Destination "${TOOLS}\pebear" -Target "${TOOLS}\pebear"
}

$TOOL_DEFINITIONS += @{
    Name = "PE-bear"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\PE-bear.lnk"
            Target   = "`${TOOLS}\pebear\PE-bear.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "PE-bear"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".sys")
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "Binary analysis"
            Name      = "PE-bear"
            Command   = '"C:\Tools\pebear\PE-bear.exe" "%1"'
        }
    )
    Tags = @("pe-analysis", "reverse-engineering")
    Notes = "A tool for analyzing PE files"
    Tips = "Visual PE editor with hex view, imports, resources, rich header and section tables. Useful for fixing dumped PEs (section alignment, imports) before loading them in a disassembler."
    Usage = "GUI: start from the desktop shortcut and open a PE file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://hshrzd.wordpress.com/pe-bear/"
    Vendor = "hasherezade"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/hasherezade/pe-bear/blob/main/LICENSE"
    PythonVersion = ""
}

# PE-sieve
$status = Get-GitHubRelease -repo "hasherezade/pe-sieve" -path "${SETUP_PATH}\pe-sieve.exe" -match "pe-sieve64.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\pe-sieve.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "PE-sieve"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\PE-sieve (Scans a given process, recognizes and dumps a variety of in-memory implants).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pe-sieve.exe /help"
            Icon     = "`${TOOLS}\bin\pe-sieve.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "pe-sieve"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll")
    ContextMenuSkipReason = "Requires a live process as input."
    Tags = @("pe-analysis", "malware-analysis", "dynamic-analysis")
    Notes = "Scans a given process. Recognizes and dumps a variety of potentially malicious implants (replaced/injected PEs, shellcodes, hooks, in-memory patches)."
    Tips = "Scans one process for injected or hollowed modules, hooks and shellcode and dumps them. Add /imp to reconstruct imports, /shellc to include shellcode scanning and /data to scan data sections."
    Usage = "pe-sieve.exe /pid <pid>"
    SampleCommands = @(
        "pe-sieve.exe /pid 1234"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://hshrzd.wordpress.com/pe-sieve/"
    Vendor = "hasherezade"
    License = "BSD-2-Clause"
    LicenseUrl = "https://github.com/hasherezade/pe-sieve/blob/master/LICENSE"
    PythonVersion = ""
}

# PE-utils
$status = Get-GitHubRelease -repo "hasherezade/pe_utils" -path "${SETUP_PATH}\dll_load32.exe" -match "dll_load32.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\dll_load32.exe ${TOOLS}\bin\
}
$status = Get-GitHubRelease -repo "hasherezade/pe_utils" -path "${SETUP_PATH}\dll_load64.exe" -match "dll_load64.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\dll_load64.exe ${TOOLS}\bin\
}
$status = Get-GitHubRelease -repo "hasherezade/pe_utils" -path "${SETUP_PATH}\kdb_check.exe" -match "kdb_check.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\kdb_check.exe ${TOOLS}\bin\
}
$status = Get-GitHubRelease -repo "hasherezade/pe_utils" -path "${SETUP_PATH}\pe_check.exe" -match "pe_check.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\pe_check.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "PE-utils"
    Category = "Files and apps\PE"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "pe_check"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".sys")
    ContextMenuSkipReason = "Collection of separate utilities requiring a choice of operation."
    Tags = @("pe-analysis", "reverse-engineering")
    Notes = "A set of small utilities, helpers for PIN tracers."
    Tips = "Small helpers from hasherezade: pe_check verifies PE integrity, pe_unmapper converts memory dumps back to raw PE layout and pe_realign fixes headers."
    Usage = "pe_check <file>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/hasherezade/pe_utils"
    Vendor = "hasherezade"
    License = "No license stated"
    LicenseUrl = "https://github.com/hasherezade/pe_utils"
    PythonVersion = ""
}

# WinObjEx64
$status = Get-GitHubRelease -repo "hfiref0x/WinObjEx64" -path "${SETUP_PATH}\WinObjEx64.zip" -match "WinobjEx64.*[0-9].zip" -check "Zip archive data"
$plugin_status = Get-GitHubRelease -repo "hfiref0x/WinObjEx64" -path "${SETUP_PATH}\WinObjEx64_plugins.zip" -match "WinobjEx64.*plugins.zip" -check "Zip archive data"
if ($status -or $plugin_status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\WinObjEx64.zip" -Destination "${TOOLS}\WinObjEx64" -Target "${TOOLS}\WinObjEx64"
    & $SEVENZIP x -aoa "${SETUP_PATH}\WinObjEx64_plugins.zip" -o"${TOOLS}\WinObjEx64" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "WinObjEx64"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\WinObjEx64.lnk"
            Target   = "`${TOOLS}\WinObjEx64\WinObjEx64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "WinObjEx64"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("windows", "debugging")
    Notes = "WinObjEx64 is an advanced utility that lets you explore the Windows Object Manager namespace."
    Tips = "Explore the Windows object manager namespace, drivers, callbacks and more on the running sandbox. Useful when studying a driver or rootkit behaviour after loading it in the sandbox."
    Usage = "GUI: start from the desktop shortcut."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/hfiref0x/WinObjEx64"
    Vendor = "hfiref0x"
    License = "BSD-2-Clause"
    LicenseUrl = "https://github.com/hfiref0x/WinObjEx64/blob/master/LICENSE.md"
    PythonVersion = ""
}

# Detect It Easy
$status = Get-GitHubRelease -repo "horsicq/DIE-engine" -path "${SETUP_PATH}\die.zip" -match "die_win64_(qt6_[0-9]|portable)" -check "Zip archive data"
if ($status) {
    # 4.0.0 and later zips have no top-level folder, so extract straight into die.
    Install-ToolFromArchive -Archive "${SETUP_PATH}\die.zip" -Destination "${TOOLS}\die" -Target "${TOOLS}\die"
}

$TOOL_DEFINITIONS += @{
    Name = "Detect It Easy"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Detect It Easy (determining types of files).lnk"
            Target   = "`${TOOLS}\die\die.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "die"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "diec"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf", ".mach-o", ".bin")
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "Identify"
            Name      = "Detect It Easy"
            Command   = '"C:\Tools\die\die.exe" "%1"'
        }
    )
    Tags = @("pe-analysis", "file-analysis", "packer-detection")
    Notes = "Detect It Easy is a tool for identifying file types and detecting packers."
    Tips = "Identifies file type, compiler, linker, packer and protector. Use the GUI (die.exe) for entropy graphs and section views, 'diec -a' for a deep scan and -j for JSON."
    Usage = "diec <file>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/horsicq/DIE-engine"
    Vendor = "horsicq"
    License = "MIT"
    LicenseUrl = "https://github.com/horsicq/DIE-engine/blob/master/LICENSE"
    PythonVersion = ""
}

# XELFViewer
$status = Get-GitHubRelease -repo "horsicq/XELFViewer" -path "${SETUP_PATH}\XELFViewer.zip" -match "win64_portable" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\XELFViewer.zip" -Destination "${TOOLS}\XELFViewer" -Target "${TOOLS}\XELFViewer"
    if (Test-Path "${CONFIGURATION_FILES}\xelfviewer.ini") {
        Copy-Item "${CONFIGURATION_FILES}\xelfviewer.ini" "${TOOLS}\XELFViewer\xelfviewer.ini"
    } else {
        Copy-Item "${CONFIGURATION_FILES}\defaults\xelfviewer.ini" "${TOOLS}\XELFViewer\xelfviewer.ini"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "XELFViewer"
    Category = "OS\Linux"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Linux\xelfviewer.lnk"
            Target   = "`${TOOLS}\XELFViewer\xelfviewer.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\XELFViewer\xelfviewer.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".elf", ".mach-o", ".so")
    ContextMenu = @(
        foreach ($elfExtension in @(".elf", ".so")) {
            @{
                Extension = $elfExtension
                Name      = "XELFViewer"
                Command   = "`"C:\Tools\XELFViewer\xelfviewer.exe`" `"%1`""
                Icon      = "C:\Tools\XELFViewer\xelfviewer.exe"
            }
        }
    )
    Tags = @("reverse-engineering", "elf-analysis")
    Notes = "ELF file viewer/editor for Windows, Linux and MacOS."
    Tips = "Inspect ELF headers, sections, symbols and entropy on Windows. Same family as Detect It Easy; Elfparser-ng is the alternative."
    Usage = "GUI: start from the desktop shortcut and open an ELF file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "http://ntinfo.biz"
    Vendor = "horsicq"
    License = "MIT"
    LicenseUrl = "https://github.com/horsicq/XELFViewer/blob/master/LICENSE"
    PythonVersion = ""
}

# jd-gui
$status = Get-GitHubRelease -repo "java-decompiler/jd-gui" -path "${SETUP_PATH}\jd-gui.zip" -match "jd-gui-windows" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\jd-gui.zip" -Destination "${TOOLS}" -Target "${TOOLS}\jd-gui" -MoveFrom "${TOOLS}\jd-gui*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "jd-gui"
    Category = "Programming\Java"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Java\jd-gui.lnk"
            Target   = "`${TOOLS}\jd-gui\jd-gui.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "jd-gui"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".class", ".jar")
    ContextMenu = @(
        @{
            Extension = ".jar"
            Name      = "jd-gui"
            Command   = "`"C:\Tools\jd-gui\jd-gui.exe`" `"%1`""
            Icon      = "C:\Tools\jd-gui\jd-gui.exe"
        }
        @{
            Extension = ".class"
            Name      = "jd-gui"
            Command   = "`"C:\Tools\jd-gui\jd-gui.exe`" `"%1`""
            Icon      = "C:\Tools\jd-gui\jd-gui.exe"
        }
    )
    Tags = @("reverse-engineering", "java", "decompiler")
    Notes = "A standalone Java Decompiler GUI"
    Tips = "Quick Java decompiler. For obfuscated or newer bytecode try Recaf or bytecode-viewer, which bundle several decompilers."
    Usage = "GUI: start from the desktop shortcut and open a JAR or class file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/java-decompiler/jd-gui"
    Vendor = "java-decompiler"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/java-decompiler/jd-gui/blob/master/LICENSE"
    PythonVersion = ""
}

# LogBoost
if (Test-ToolIncluded -ToolName "LogBoost") {
    $status = Get-GitHubRelease -repo "joeavanzato/logboost" -path "${SETUP_PATH}\logboost.rar" -match "logboost_release" -check "RAR archive data"
    if ($status) {
        & $SEVENZIP x -aoa "${SETUP_PATH}\logboost.rar" -o"${TOOLS}\logboost" | Out-Null
    }
}

$TOOL_DEFINITIONS += @{
    Name = "LogBoost"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\logboost (runs dfirws-install -LogBoost).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -LogBoost"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -LogBoost"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\LogBoost\LogBoost.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx", ".csv", ".json")
    ContextMenuSkipReason = "The logs and the enrichment are chosen in the program."
    Tags = @("log-analysis", "event-log")
    Notes = "Convert a variety of log formats to CSV while enriching detected IPs with Geolocation, ASN, DNS, WhoIs, Shodan InternetDB and Threat Indicator matches."
    Tips = "Converts many log formats to CSV and enriches IPs with GeoIP, ASN, DNS, WhoIs and threat intel. Only downloaded with -LogBoost; the enrichment databases come from the enrichment data set. DNS, WhoIs and Shodan InternetDB lookups need the network sandbox."
    Usage = "dfirws-install.ps1 -LogBoost"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/joeavanzato/LogBoost"
    Vendor = "joeavanzato"
    License = "MIT"
    LicenseUrl = "https://github.com/joeavanzato/LogBoost/blob/main/LICENSE"
    PythonVersion = ""
}

# jq
$status = Get-GitHubRelease -repo "jqlang/jq" -path "${SETUP_PATH}\jq.exe" -match "win64" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\jq.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "jq"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\jq ( commandline JSON processor).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command jq -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "jq"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".json", ".ndjson", ".jsonl")
    ContextMenu = @(
        foreach ($extension in @(".json", ".ndjson", ".jsonl")) {
            @{
                Extension = $extension
                Name      = "jq (pretty-print)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\jq.exe . $args[0]')
            }
            @{
                Extension = $extension
                Name      = "jq (list keys)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\jq.exe keys $args[0]')
            }
        }
    )
    Tags = @("json", "data-processing", "cli")
    Notes = "jq is a powerful command-line JSON processor that allows you to parse, filter, and manipulate JSON data with ease. It supports a wide range of operations, including selecting specific fields, transforming data, and performing complex queries. With its simple syntax and extensive functionality, jq is an essential tool for anyone working with JSON data in the command line."
    Tips = "Filter and reshape JSON on the command line. Use -r for raw strings, -c for compact output and 'jq keys' to explore; gron is handy when you do not know the structure."
    Usage = "jq '.field' file.json"
    SampleCommands = @(
        "jq . file.json"
        "jq -r `".items[].name`" file.json"
        "jq -c . file.json > file.jsonl"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://jqlang.org"
    Vendor = "jqlang"
    License = "MIT"
    LicenseUrl = "https://github.com/jqlang/jq/blob/master/COPYING"
    PythonVersion = ""
}

# Jumplist Browser
$status = Get-GitHubRelease -repo "kacos2000/Jumplist-Browser" -path "${SETUP_PATH}\JumplistBrowser.exe" -match "JumplistBrowser.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\JumplistBrowser.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "Jumplist Browser"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Jumplist-Browser.lnk"
            Target   = "`${TOOLS}\bin\JumplistBrowser.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "JumplistBrowser"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".automaticDestinations-ms", ".customDestinations-ms", ".lnk")
    ContextMenuSkipReason = "Use JLECmd for direct file selection and the browser for interactive analysis."
    Tags = @("windows", "forensics", "artifact-extraction")
    Notes = "Automatic/Custom Destinations & LNK (MS-SHLLINK) Browser"
    Tips = "Parses Jump Lists and LNK files with full MS-SHLLINK detail (target, volume, MAC address, timestamps). Export to CSV for timelines; JLECmd from the Zimmerman tools is the command line alternative."
    Usage = "GUI: start from the desktop shortcut and open AutomaticDestinations or CustomDestinations files."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://kacos2000.github.io/Jumplist-Browser/"
    Vendor = "kacos2000"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/kacos2000/Jumplist-Browser/blob/master/LICENSE"
    PythonVersion = ""
}

# MFTBrowser
$status = Get-GitHubRelease -repo "kacos2000/MFT_Browser" -path "${SETUP_PATH}\MFTBrowser.exe" -match "MFTBrowser.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\MFTBrowser.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "MFTBrowser"
    Category = "Files and apps\Disk"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\MFTBrowser.lnk"
            Target   = "`${TOOLS}\bin\MFTBrowser.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "MFTBrowser"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".mft")
    ContextMenuSkipReason = "Use dfir_ntfs for direct MFT selection and the browser for interactive analysis."
    Tags = @("ntfs", "filesystem", "forensics")
    Notes = "`$MFT directory tree reconstruction & FILE record info"
    Tips = "Rebuilds the directory tree from the MFT and shows FILE record details, including STANDARD_INFORMATION and FILE_NAME timestamps for timestomping checks."
    Usage = "GUI: start from the desktop shortcut and open an MFT file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://kacos2000.github.io/MFT_Browser/"
    Vendor = "kacos2000"
    License = "MIT"
    LicenseUrl = "https://github.com/kacos2000/MFT_Browser/blob/master/LICENSE"
    PythonVersion = ""
}

# Prefetch Browser
$status = Get-GitHubRelease -repo "kacos2000/Prefetch-Browser" -path "${SETUP_PATH}\PrefetchBrowser.exe" -match "PrefetchBrowser.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\PrefetchBrowser.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "Prefetch Browser"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Prefetch-Browser.lnk"
            Target   = "`${TOOLS}\bin\PrefetchBrowser.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "PrefetchBrowser"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pf")
    ContextMenuSkipReason = "The GUI uses its own file picker. PECmd handles direct file selection."
    Tags = @("windows", "forensics", "filesystem")
    Notes = "Prefetch Browser is a tool for analyzing Windows Prefetch files, which can provide valuable information about program execution and system activity."
    Tips = "Shows run counts, last run times, volumes and referenced files for each .pf file. Compare with PECmd output from the Zimmerman tools when in doubt."
    Usage = "GUI: start from the desktop shortcut and open a Prefetch folder."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://kacos2000.github.io/Prefetch-Browser/"
    Vendor = "kacos2000"
    License = "MIT"
    LicenseUrl = "https://github.com/kacos2000/Prefetch-Browser/blob/master/LICENSE"
    PythonVersion = ""
}

# bytecode-viewer
$status = Get-GitHubRelease -repo "Konloch/bytecode-viewer" -path "${SETUP_PATH}\BCV.jar" -match "Bytecode" -check "Java archive data"
if ($status) {
    Copy-Item ${SETUP_PATH}\BCV.jar ${TOOLS}\lib
    Write-Output "java -Xmx3G -jar C:\Tools\lib\BCV.jar" | Out-File -Encoding "ascii" ${TOOLS}\bin\bcv.bat
}

$TOOL_DEFINITIONS += @{
    Name = "bytecode-viewer"
    Category = "Editors"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Editors\Bytecode Viewer.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${POWERSHELL_EXE} -w hidden -command `${TOOLS}\bin\bcv.bat"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\lib\BCV.jar"
            Expect = "Java archive"
        }
        @{
            Type = "command"
            Name = "C:\Tools\bin\bcv.bat"
            Expect = "text"
        }
    )
    FileExtensions = @(".class", ".jar", ".apk", ".dex")
    ContextMenu = @(
        foreach ($extension in @(".class", ".jar", ".apk", ".dex")) {
            @{
                Extension = $extension
                Name      = "bytecode-viewer (open bytecode)"
                Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Open-JavaViewer.ps1 BCV $args[0]')
            }
        }
    )
    Tags = @("reverse-engineering", "java", "decompiler", "deobfuscation")
    Notes = "A Java 8+ Jar & Android APK Reverse Engineering Suite (Decompiler, Editor, Debugger & More)"
    Tips = "Bundles several Java decompilers (Procyon, CFR, FernFlower) plus APK and DEX support. Switch decompiler in the View menu when the output is poor."
    Usage = "Start from the desktop shortcut (bcv.bat)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://bytecodeviewer.com"
    Vendor = "Konloch"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/Konloch/bytecode-viewer/blob/master/LICENSE"
    PythonVersion = ""
}

# gftrace
$status = Get-GitHubRelease -repo "leandrofroes/gftrace" -path "${SETUP_PATH}\gftrace.zip" -match "gftrace64" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\gftrace.zip" -Destination "${TOOLS}" -Target "${TOOLS}\gftrace64"
}

$TOOL_DEFINITIONS += @{
    Name = "gftrace"
    Category = "Programming\Go"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Go\gftrace.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command gftrace"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\gftrace64\gftrace.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe")
    ContextMenuSkipReason = "Runs the program."
    Tags = @("reverse-engineering", "api-tracing", "golang")
    Notes = "A command line Windows API tracing tool for Golang binaries."
    Tips = "Traces Windows API calls made by a Go binary at runtime. Run untrusted samples only inside the sandbox and review the output for network and file activity."
    Usage = "gftrace <go binary> [arguments]"
    SampleCommands = @(
        "gftrace sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/leandrofroes/gftrace"
    Vendor = "leandrofroes"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/leandrofroes/gftrace/blob/master/LICENSE"
    PythonVersion = ""
}

# adalanche
if (Test-ToolIncluded -ToolName "adalanche") {
    $status = Get-GitHubRelease -repo "lkarlslund/adalanche" -path "${SETUP_PATH}\adalanche.exe" -match "adalanche-windows-x64.*\.exe$" -check "PE32"
    if ($status) {
        Copy-Item ${SETUP_PATH}\adalanche.exe ${TOOLS}\bin\
    }
}

$TOOL_DEFINITIONS += @{
    Name = "adalanche"
    Category = "OS\Windows\Active Directory"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Active Directory\adalanche (Active Directory ACL Visualizer and Explorer).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command adalanche.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "adalanche"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("windows", "network-analysis", "threat-intelligence", "visualization")
    Notes = "Attack Graph Visualizer and Explorer (Active Directory) ...Who's *really* Domain Admin?"
    Tips = "Collect from a domain joined host or the network sandbox, then run analyze in the sandbox to open the attack graph UI in a browser. Excluded from the Basic profile."
    Usage = "adalanche.exe collect activedirectory --domain <domain> ; adalanche.exe analyze"
    SampleCommands = @(
        "adalanche.exe analyze --datapath C:\Users\WDAGUtilityAccount\Desktop\readwrite\data"
        "adalanche.exe collect activedirectory --domain example.com"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.netsection.com"
    Vendor = "lkarlslund"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/lkarlslund/Adalanche/blob/master/license.MD"
    PythonVersion = ""
}

# MsgViewer
$status = Get-GitHubRelease -repo "lolo101/MsgViewer" -path "${SETUP_PATH}\msgviewer.jar" -match "msgviewer.jar" -check "Java archive data"
if ($status) {
    Copy-Item ${SETUP_PATH}\msgviewer.jar ${TOOLS}\lib
}

$TOOL_DEFINITIONS += @{
    Name = "MsgViewer"
    Category = "Files and apps\Email"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\msgviewer.lnk"
            Target   = "`${TOOLS}\lib\msgviewer.jar"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\lib\msgviewer.jar"
            Expect = "Java archive"
        }
    )
    FileExtensions = @(".msg")
    ContextMenu = @(
        @{
            Extension = ".msg"
            Name      = "msgviewer"
            Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Open-JavaViewer.ps1 MsgViewer $args[0]')
        }
    )
    Tags = @("email", "forensics")
    Notes = "A tool for viewing and analyzing Outlook MSG files."
    Tips = "Views Outlook MSG files including attachments and headers without Outlook. Use extract-msg for scripted extraction of many files."
    Usage = "java -jar C:\Tools\lib\msgviewer.jar"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/lolo101/MsgViewer"
    Vendor = "lolo101"
    License = "Unlicense"
    LicenseUrl = "https://github.com/lolo101/MsgViewer/blob/master/LICENCE.md"
    PythonVersion = ""
}

# capa
$status = Get-GitHubRelease -repo "mandiant/capa" -path "${SETUP_PATH}\capa-windows.zip" -match "windows" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\capa-windows.zip" -Destination "${TOOLS}\capa" -Target "${TOOLS}\capa"
}

$TOOL_DEFINITIONS += @{
    Name = "capa"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\capa.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command capa.exe -h"
            Icon     = "`${TOOLS}\capa\capa.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "capa"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "`${TOOLS}\capa\capa.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe")
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "Binary analysis"
            Name      = "capa"
            Command   = (New-ExplorerCommand 'C:\Tools\capa\capa.exe $args[0]')
        }
    )
    Tags = @("malware-analysis", "pe-analysis", "reverse-engineering", "mitre-attack")
    Notes = "capa rules for identifying capabilities in binaries."
    Tips = "Identifies capabilities mapped to ATT&CK and MBC in PE, ELF, .NET, shellcode and sandbox reports. Use -vv for evidence, -j for JSON and the capa Explorer extension in Ghidra to navigate to the matches."
    Usage = "capa.exe <file>"
    SampleCommands = @(
        "capa.exe sample.exe"
        "capa.exe -v sample.exe"
        "capa.exe -j sample.exe > capa.json"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://mandiant.github.io/capa/"
    Vendor = "mandiant"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/mandiant/capa/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# capa-rules
$status = Get-GitHubRelease -repo "mandiant/capa-rules" -path "${SETUP_PATH}\capa-rules.zip" -match "Source" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\capa-rules.zip" -Destination "${TOOLS}" -Target "${TOOLS}\capa-rules" -MoveFrom "${TOOLS}\mandiant-capa-rules-*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "capa-rules"
    Category = "Files and apps\PE"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("detection-rules", "malware-analysis")
    Notes = "Rules for capa."
    Tips = "Rule set matching the installed capa version. Point capa at it with -r when using a custom or updated rule set."
    Usage = "capa.exe -r C:\Tools\capa-rules <file>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mandiant/capa/"
    Vendor = "mandiant"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/mandiant/capa-rules/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# Folder for Ghidra extensions
if (Test-ToolIncluded -ToolName "Ghidra") {
    if (! (Test-Path "${TOOLS}\ghidra_extensions")) {
        New-Item -Path "${TOOLS}\ghidra_extensions" -ItemType Directory | Out-Null
    }

    # GolangAnalyzerExtension for latest installed Ghidra version
    $GHIDRA_PATH = "${TOOLS}\ghidra"
    if (Test-Path $GHIDRA_PATH) {
        $GHIDRA_DIR_NAME = (Get-ChildItem $GHIDRA_PATH -ErrorAction SilentlyContinue).Name | Where-Object { $_ -match 'PUBLIC' } | Select-Object -Last 1
        if ($GHIDRA_DIR_NAME -match 'ghidra_(.+?)_PUBLIC') {
            $GHIDRA_VERSION = $Matches[1]
            $status = Get-GitHubRelease -repo "mooncat-greenpy/Ghidra_GolangAnalyzerExtension" -path "${SETUP_PATH}\GolangAnalyzerExtension_${GHIDRA_VERSION}.zip" -match "${GHIDRA_VERSION}_" -check "Zip archive data"
            if ($status -or !(Test-Path "${TOOLS}\ghidra_extensions\GolangAnalyzerExtension_${GHIDRA_VERSION}.zip")) {
                Copy-Item "${SETUP_PATH}\GolangAnalyzerExtension_${GHIDRA_VERSION}.zip" "${TOOLS}\ghidra_extensions\GolangAnalyzerExtension_${GHIDRA_VERSION}.zip"
            }
        }
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Ghidra GolangAnalyzerExtension"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".elf")
    ContextMenuSkipReason = "Extension loaded by Ghidra."
    Tags = @("reverse-engineering", "golang")
    Notes = "GoLang extension for Ghidra."
    Tips = "Recovers Go function names, types and strings in Ghidra. Install it, then re-analyse the Go binary with the analyzer enabled."
    Usage = "Install in Ghidra via File -> Install Extensions and restart."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Ghidra")
    Homepage = "https://github.com/mooncat-greenpy/Ghidra_GolangAnalyzerExtension"
    Vendor = "mooncat-greenpy"
    License = "No license stated"
    LicenseUrl = "https://github.com/mooncat-greenpy/Ghidra_GolangAnalyzerExtension"
    PythonVersion = ""
}

# Microsoft PowerShell
$status = Get-GitHubRelease -repo "PowerShell/PowerShell" -path "${SETUP_PATH}\pwsh.zip" -match "win-x64.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\pwsh.zip" -Destination "${TOOLS}\pwsh" -Target "${TOOLS}\pwsh"
}

$TOOL_DEFINITIONS += @{
    Name = "PowerShell"
    Category = "Programming\PowerShell"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\pwsh\pwsh.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".ps1", ".psm1", ".psd1")
    ContextMenuSkipReason = "Do not execute selected evidence as a script."
    Tags = @("scripting", "shell", "automation")
    Notes = "PowerShell is a task automation and configuration management framework from Microsoft."
    Tips = "Latest PowerShell release from GitHub, linked into Program Files\PowerShell\7. The Windows Terminal profile uses it by default."
    Usage = "pwsh"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://microsoft.com/PowerShell"
    Vendor = "PowerShell"
    License = "MIT"
    LicenseUrl = "https://github.com/PowerShell/PowerShell/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# Ghidra btighidra
if (Test-ToolIncluded -ToolName "Ghidra") {
    $status = Get-GitHubRelease -repo "trailofbits/BTIGhidra" -path "${SETUP_PATH}\btighidra.zip" -match "ghidra" -check "Zip archive data"
    if ($status -or !(Test-Path "${TOOLS}\ghidra_extensions\btighidra.zip")) {
        Copy-Item "${SETUP_PATH}\btighidra.zip" "${TOOLS}\ghidra_extensions\btighidra.zip"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Ghidra BTIGhidra"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".so")
    ContextMenuSkipReason = "Extension loaded by Ghidra."
    Tags = @("reverse-engineering", "disassembler", "decompiler")
    Notes = "Binary Type Inference Ghidra Plugin"
    Tips = "Binary type inference plugin that improves variable and parameter types in the decompiler. Run its analyzer after auto analysis."
    Usage = "Install in Ghidra via File -> Install Extensions and restart."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Ghidra")
    Homepage = "https://github.com/trailofbits/BTIGhidra"
    Vendor = "trailofbits"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/trailofbits/BTIGhidra/blob/main/LICENSE"
    PythonVersion = ""
}

# Ghidra Cartographer plugin
if (Test-ToolIncluded -ToolName "Ghidra") {
    $status = Get-GitHubRelease -repo "nccgroup/Cartographer" -path "${SETUP_PATH}\Cartographer.zip" -match "Cartographer.zip" -check "Zip archive data"
    if ($status -or !(Test-Path "${TOOLS}\ghidra_extensions\Cartographer.zip")) {
        Copy-Item "${SETUP_PATH}\Cartographer.zip" "${TOOLS}\ghidra_extensions\Cartographer.zip"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Ghidra Cartographer"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".so")
    ContextMenuSkipReason = "Extension loaded by Ghidra."
    Tags = @("reverse-engineering", "disassembler", "visualization")
    Notes = "Code Coverage Exploration Plugin for Ghidra."
    Tips = "Visualises code coverage data (DynamoRIO drcov, Pin) inside Ghidra so you can see which code paths a sample executed."
    Usage = "Install in Ghidra via File -> Install Extensions and restart."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Ghidra")
    Homepage = "https://github.com/nccgroup/Cartographer"
    Vendor = "nccgroup"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/nccgroup/Cartographer/blob/main/LICENSE"
    PythonVersion = ""
}

# GhidrAssistMCP - MCP server extension for Ghidra
if (Test-ToolIncluded -ToolName "Ghidra") {
    $status = Get-GitHubRelease -repo "jtang613/GhidrAssistMCP" -path "${SETUP_PATH}\GhidrAssistMCP.zip" -match "\.zip$" -check "Zip archive data"
    if ($status -or !(Test-Path "${TOOLS}\ghidra_extensions\GhidrAssistMCP.zip")) {
        Copy-Item "${SETUP_PATH}\GhidrAssistMCP.zip" "${TOOLS}\ghidra_extensions\GhidrAssistMCP.zip"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Ghidra GhidrAssistMCP"
    Homepage = "https://github.com/jtang613/GhidrAssistMCP"
    Vendor = "jtang613"
    License = "MIT License"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".so")
    ContextMenuSkipReason = "Extension loaded by Ghidra."
    Tags = @("reverse-engineering", "mcp", "ai", "plugins")
    Notes = "Ghidra extension implementing MCP server for AI-assisted reverse engineering. Enable in Ghidra via File > Configure > Configure Plugins. Server runs on localhost:8080 by default."
    Tips = "Start the MCP server from Window > GhidrAssistMCP in Ghidra. Connect opencode-ai or other MCP clients to <http://localhost:8080/sse>."
    Usage = "Install extension in Ghidra, enable plugin, start MCP server, then connect AI tools."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Ghidra")
    LicenseUrl = "https://github.com/symgraph/GhidrAssistMCP/blob/master/LICENSE"
    PythonVersion = ""
}

# Flare-Floss
$status = Get-GitHubRelease -repo "mandiant/flare-floss" -path "${SETUP_PATH}\floss.zip" -match "windows" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\floss.zip" -Destination "${TOOLS}\floss" -Target "${TOOLS}\floss"
}

$TOOL_DEFINITIONS += @{
    Name = "Flare-Floss"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\floss.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${TOOLS}\floss\floss.exe --help"
            Icon     = "`${TOOLS}\floss\floss.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "floss"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".bin", ".scr", ".ocx", ".cpl", ".com")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".scr", ".ocx", ".cpl", ".com")) {
            @{
                Extension = $extension
                Group     = "Extract"
                Name      = "FLOSS (strings, saved to readwrite)"
                Command   = (New-ExplorerCommand 'C:\Tools\floss\floss.exe $args[0] | Tee-Object -FilePath C:\Users\WDAGUtilityAccount\Desktop\readwrite\floss-$(Get-Date -Format yyyyMMdd-HHmmss).txt')
            }
        }
        @{
            Extension = ".dll"
            Group     = "Extract"
            Name      = "FLOSS (strings, saved to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\floss\floss.exe $args[0] | Tee-Object -FilePath C:\Users\WDAGUtilityAccount\Desktop\readwrite\floss-$(Get-Date -Format yyyyMMdd-HHmmss).txt')
        }
    )
    Tags = @("malware-analysis", "string-extraction", "deobfuscation")
    Notes = "Flare-Floss is a tool for extracting strings from malware samples."
    Tips = "Extracts static, stack, tight and decoded strings from malware. Use --only decoded to focus on obfuscated strings, -j for JSON and --no static to skip plain strings."
    Usage = "floss.exe <file>"
    SampleCommands = @(
        "floss.exe sample.exe"
        "floss.exe --no static -- sample.exe"
        "floss.exe -j sample.exe > floss.json"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mandiant/flare-floss"
    Vendor = "mandiant"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/mandiant/flare-floss/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# Flare-Fakenet-NG
$status = Get-GitHubRelease -repo "mandiant/flare-fakenet-ng" -path "${SETUP_PATH}\fakenet.zip" -match "fakenet" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\fakenet.zip" -Destination "${TOOLS}" -Target "${TOOLS}\fakenet" -MoveFrom "${TOOLS}\fakenet*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "Flare-Fakenet-NG"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\Fakenet.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command fakenet.exe -h"
            Icon     = "`${TOOLS}\fakenet\fakenet.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "fakenet"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap")
    ContextMenuSkipReason = "Network service configured for a running analysis session."
    Tags = @("malware-analysis", "network", "dynamic-analysis")
    Notes = "FakeNet-NG - Next Generation Dynamic Network Analysis Tool"
    Tips = "Simulates DNS, HTTP, SMTP and other services so malware detonated in the sandbox sees responses. Run as administrator and review the generated PCAP and logs afterwards."
    Usage = "fakenet.exe"
    SampleCommands = @(
        "fakenet.exe"
        "fakenet.exe -l fakenet.log"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mandiant/flare-fakenet-ng"
    Vendor = "mandiant"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/mandiant/flare-fakenet-ng/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# GoReSym
$status = Get-GitHubRelease -repo "mandiant/GoReSym" -path "${SETUP_PATH}\GoReSym.zip" -match "windows.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\GoReSym.zip" -Destination "${TOOLS}\GoReSym" -Target "${TOOLS}\GoReSym"
}

$TOOL_DEFINITIONS += @{
    Name = "GoReSym"
    Category = "Programming\Go"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Go\GoReSym.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command GoReSym.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "GoReSym"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".elf")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".elf")) {
            @{
                Extension = $extension
                Group     = "Code and behavior"
                Name      = "GoReSym (symbols to readwrite)"
                Command   = (New-ExplorerCommand 'C:\Tools\GoReSym\GoReSym.exe -t -d -p $args[0] | Out-File goresym-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).json')
            }
        }
    )
    Tags = @("reverse-engineering", "golang")
    Notes = "Go symbol recovery tool."
    Tips = "Recovers Go function names, types, file paths and build info from stripped binaries. Import the JSON into Ghidra with the bundled script or into IDA."
    Usage = "GoReSym.exe -t -d -p <go binary> > symbols.json"
    SampleCommands = @(
        "GoReSym.exe -t -d -p sample.exe > symbols.json"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mandiant/GoReSym"
    Vendor = "mandiant"
    License = "MIT"
    LicenseUrl = "https://github.com/mandiant/GoReSym/blob/master/LICENSE"
    PythonVersion = ""
}

# mmdbinspect
$status = Get-GitHubRelease -repo "maxmind/mmdbinspect" -path "${SETUP_PATH}\mmdbinspect.zip" -match "windows_amd64.zip"
if ($status) {
    if (Test-Path "${TOOLS}\mmdbinspect") {
        Remove-Item "${TOOLS}\mmdbinspect" -Recurse -Force
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\mmdbinspect.zip" -o"${TOOLS}" | Out-Null
    Move-Item "${TOOLS}\mmdbinspect_*" "${TOOLS}\mmdbinspect"
}

$TOOL_DEFINITIONS += @{
    Name = "mmdbinspect"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\mmdbinspect (Tool for GeoIP lookup).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mmdbinspect --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "mmdbinspect"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".mmdb")
    ContextMenuSkipReason = "Requires a lookup value such as an IP address."
    Tags = @("geolocation", "maxmind")
    Notes = "Tool for inspecting MaxMind GeoIP2 databases."
    Tips = "Looks up IPs in the MaxMind databases from the enrichment data set and prints JSON. Several IPs and databases can be given at once."
    Usage = "mmdbinspect -db C:\enrichment\maxmind\GeoLite2-City.mmdb 8.8.8.8"
    SampleCommands = @(
        "mmdbinspect -db C:\enrichment\maxmind\GeoLite2-City.mmdb 8.8.8.8"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/maxmind/mmdbinspect"
    Vendor = "maxmind"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/maxmind/mmdbinspect/blob/main/LICENSE-APACHE"
    PythonVersion = ""
}

# Elfparser-ng
$status = Get-GitHubRelease -repo "mentebinaria/elfparser-ng" -path "${SETUP_PATH}\elfparser-ng.zip" -match "win64" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\elfparser-ng.zip" -Destination "${TOOLS}" -Target "${TOOLS}\elfparser-ng" -MoveFrom "${TOOLS}\elfparser-ng*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "Elfparser-ng"
    Category = "OS\Linux"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Linux\elfparser-ng.lnk"
            Target   = "`${TOOLS}\elfparser-ng\Release\elfparser-ng.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\elfparser-ng\Release\elfparser-ng.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".elf", ".so")
    ContextMenuSkipReason = "Has no documented way to open a file from the command line."
    Tags = @("reverse-engineering", "elf-analysis", "linux")
    Notes = "Multiplatform CLI and GUI tool to show information about ELF files."
    Tips = "Shows ELF headers, sections, symbols and a capability score for Linux binaries. XELFViewer is the alternative."
    Usage = "GUI: start from the desktop shortcut and open an ELF file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mentebinaria/elfparser-ng"
    Vendor = "mentebinaria"
    License = "GPL-3.0-or-later"
    LicenseUrl = "https://github.com/mentebinaria/elfparser-ng/blob/master/LICENSE"
    PythonVersion = ""
}

# readpe
$status = Get-GitHubRelease -repo "mentebinaria/readpe" -path "${SETUP_PATH}\readpe.zip" -match "win.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\readpe.zip" -o"${TOOLS}" | Out-Null
    if (Test-Path "${TOOLS}\pev") {
        Remove-Item "${TOOLS}\pev" -Recurse -Force
    }
    Move-Item ${TOOLS}\pev* ${TOOLS}\pev
}

$TOOL_DEFINITIONS += @{
    Name = "readpe"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\readpe - PE Utils.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command readpe.exe --help"
            Icon     = ""
            WorkDir  = "`${TOOLS}\pev"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\pescan.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pescan.exe --help"
            Icon     = ""
            WorkDir  = "`${TOOLS}\pev"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "pescan"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".sys", ".scr", ".ocx", ".cpl", ".com")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".scr", ".ocx", ".cpl", ".com")) {
            @{
                Extension = $extension
                Group     = "Details"
                Name      = "readpe (headers)"
                Command   = (New-ExplorerCommand 'C:\Tools\pev\readpe.exe $args[0]')
            }
        }
        @{
            Extension = ".sys"
            Name      = "readpe (headers)"
            Command   = (New-ExplorerCommand 'C:\Tools\pev\readpe.exe $args[0]')
        }
    )
    Tags = @("pe-analysis", "reverse-engineering")
    Notes = "The PE file analysis toolkit"
    Tips = "The pev toolkit: readpe for headers, pescan for suspicious indicators, pehash for hashes and imphash, pestr for strings, pedis for disassembly and pesec for security features."
    Usage = "readpe <file.exe>"
    SampleCommands = @(
        "readpe.exe sample.exe"
        "readpe.exe --imports sample.exe"
        "pescan.exe -v sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mentebinaria/readpe"
    Vendor = "mentebinaria"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/mentebinaria/readpe/blob/master/LICENSE"
    PythonVersion = ""
}

# Dit explorer
$status = Get-GitHubRelease -repo "trustedsec/DitExplorer" -path "${SETUP_PATH}\DitExplorer.zip" -match "win64-release.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\DitExplorer.zip" -Destination "${TOOLS}" -Target "${TOOLS}\DitExplorer" -MoveFrom "${TOOLS}\DitExplorer-*"
}

$TOOL_DEFINITIONS += @{
    Name = "DitExplorer"
    Category = "OS\Windows\Active Directory"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Active Directory\DitExplorer (Active Directory Database Explorer).lnk"
            Target   = "`${TOOLS}\DitExplorer\DitExplorer.UI.WpfApp.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\DitExplorer\DitExplorer.UI.WpfApp.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dit")
    ContextMenuSkipReason = "Open the DIT database from the application File menu."
    Tags = @("windows", "network-analysis", "forensics")
    Notes = "Tool for viewing NTDS.dit Active Directory database files."
    Tips = "Browse users, groups, computers and attributes in an offline NTDS.dit. Copy the file from a shadow copy or image first."
    Usage = "GUI: start from the desktop shortcut and open an NTDS.dit file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/trustedsec/DitExplorer"
    Vendor = "trustedsec"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/trustedsec/DitExplorer/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# srum_dump binary
$status = Get-GitHubRelease -repo "MarkBaggett/srum-dump" -path "${SETUP_PATH}\srum_dump.exe" -match "srum_dump.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\srum_dump.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "srum_dump"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\srum-dump (Parses Windows System Resource Usage Monitor (SRUM) database).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command srum_dump.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "srum_dump"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dat")
    ContextMenuSkipReason = "srum_dump needs a wizard run first and keeps its progress window open until it is closed."
    Tags = @("windows", "forensics", "filesystem")
    Notes = "A forensics tool to convert the data in the Windows srum (System Resource Usage Monitor) database to an xlsx spreadsheet."
    Tips = "Converts SRUM to Excel with per application network usage, energy and push notification data. Provide the SOFTWARE hive to resolve names and use the dirty file option for an unclean ESE database. The first run must be the wizard (srum_dump.exe without arguments), which writes srum_dump_config.json to the output folder; -o only works with a folder that holds that file."
    Usage = "srum_dump.exe (wizard), then srum_dump.exe -i SRUDB.dat -o <folder from the wizard run> -f xls -r <SOFTWARE hive> -q"
    SampleCommands = @(
        "srum_dump.exe"
        "srum_dump.exe -h"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/MarkBaggett/srum-dump"
    Vendor = "MarkBaggett"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/MarkBaggett/srum-dump/blob/master/LICENSE"
    PythonVersion = ""
}

# jwt-cli
$status = Get-GitHubRelease -repo "mike-engel/jwt-cli" -path "${SETUP_PATH}\jwt-cli.tar.gz" -match "jwt-windows.tar.gz"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\jwt-cli.tar.gz" -o"${TOOLS}\bin" | Out-Null
    & $SEVENZIP x -aoa "${TOOLS}\bin\jwt-cli.tar" -o"${TOOLS}\bin" | Out-Null
    if (Test-Path "${TOOLS}\bin\jwt-cli.tar") {
        Remove-Item "${TOOLS}\bin\jwt-cli.tar" -Force
    }
}

$TOOL_DEFINITIONS += @{
    Name = "jwt-cli"
    Category = "Programming\Java"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Java\jwt (JWT tool).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command jwt -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "jwt"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("web", "security-testing", "decoding")
    Notes = "A super fast CLI tool to decode and encode JWTs built in Rust"
    Tips = "Decode and verify JSON Web Tokens found in logs or captures. Use --json for machine readable output and 'jwt encode' to build test tokens."
    Usage = "jwt decode <token>"
    SampleCommands = @(
        "jwt decode <token>"
        "jwt decode --json <token>"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mike-engel/jwt-cli"
    Vendor = "mike-engel"
    License = "MIT"
    LicenseUrl = "https://github.com/mike-engel/jwt-cli/blob/main/LICENSE.md"
    PythonVersion = ""
}

# dsq
$status = Get-GitHubRelease -repo "multiprocessio/dsq" -path "${SETUP_PATH}\dsq.zip" -match "dsq-win" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\dsq.zip" -o"${TOOLS}\bin" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "dsq"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\dsq (commandline SQL engine for data files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dsq -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "dsq"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".json", ".csv", ".tsv", ".parquet")
    ContextMenu = @(
        foreach ($extension in @(".json", ".csv", ".tsv", ".parquet")) {
            @{
                Extension = $extension
                Name      = "dsq (preview first 20 rows)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\dsq.exe $args[0] ''SELECT * FROM {} LIMIT 20''')
            }
        }
    )
    Tags = @("data-processing", "database", "json", "csv")
    Notes = "Commandline tool for running SQL queries against JSON, CSV, Excel, Parquet, and more."
    Tips = "Run SQL directly against CSV, JSON, Excel and Parquet files without a database. Combine files by referring to them as {0}, {1} and use -p for a pretty table."
    Usage = "dsq file.csv 'SELECT * FROM {} LIMIT 10'"
    SampleCommands = @(
        "dsq file.csv `"SELECT * FROM {} LIMIT 10`""
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/multiprocessio/dsq"
    Vendor = "multiprocessio"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/multiprocessio/dsq/blob/main/LICENSE.md"
    PythonVersion = ""
}

# MetadataPlus
$status = Get-GitHubRelease -repo "nccgroup/MetadataPlus" -path "${SETUP_PATH}\MetadataPlus.exe" -match "MetadataPlus" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\MetadataPlus.exe ${TOOLS}\bin\
}

$TOOL_DEFINITIONS += @{
    Name = "MetadataPlus"
    Category = "Files and apps\Office"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\MetadataPlus.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command MetadataPlus.exe -h"
            Icon     = "`${TOOLS}\bin\MetadataPlus.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "MetadataPlus"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".doc", ".docx", ".xls", ".xlsx", ".pdf", ".jpg", ".png")
    ContextMenuSkipReason = "Analyzes a folder, not a file."
    Tags = @("metadata", "file-analysis")
    Notes = "A tool to use novel locations to extract metadata from Office documents."
    Tips = "Extracts metadata from Office documents from places normal tools miss (embedded objects, revisions, template references). Compare with exiftool output."
    Usage = "MetadataPlus.exe -i=<folder with documents>"
    SampleCommands = @(
        "MetadataPlus.exe -i=C:\case\documents"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/nccgroup/MetadataPlus"
    Vendor = "nccgroup"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/nccgroup/MetadataPlus/blob/main/LICENSE"
    PythonVersion = ""
}

# Loki-RS - installed during start
$status =  Get-GitHubRelease -repo "Neo23x0/Loki-RS" -path "${SETUP_PATH}\loki.zip" -match "windows-x86_64-v[0-9.]+\.zip$" -check "Zip archive data"

$TOOL_DEFINITIONS += @{
    Name = "Loki"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\loki (runs dfirws-install -Loki).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Loki"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Loki"
    Verify = @(
        @{
            Type = "command"
            Name = "loki"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".bin")
    ContextMenuSkipReason = "Scans a folder. The YARA menu entries scan a single file."
    Tags = @("malware-analysis", "ioc-scanner", "yara", "detection")
    Notes = "Loki-RS is a high-performance, multi-threaded YARA and IOC scanner, the Rust successor of Loki."
    Tips = "Install on demand. Scans files and processes with the YARA Forge core rules and IOCs bundled in C:\Program Files\loki\signatures. Use --folder to scan a mounted image or folder and --no-procs to skip the sandbox processes. It writes a log, JSONL and HTML report to the current folder, so start it in Desktop\readwrite."
    Usage = "dfirws-install.ps1 -Loki"
    SampleCommands = @("loki.exe --folder C:\Users\WDAGUtilityAccount\Desktop\readwrite --no-procs")
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Neo23x0/Loki-RS"
    Vendor = "Neo23x0"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/Neo23x0/Loki-RS/blob/main/LICENSE"
    PythonVersion = ""
}

# Notepad++ - installed during start
$status =  Get-GitHubRelease -repo "notepad-plus-plus/notepad-plus-plus" -path "${SETUP_PATH}\notepad++.exe" -match "Installer.x64.exe$" -check "PE32"
#Plugins for Notepad++ - installed during start
# ComparePlus plugin for Notepad++ - installed during start
$status =  Get-GitHubRelease -repo "pnedev/comparePlus" -path "${SETUP_PATH}\comparePlus.zip" -match "x64.zip" -check "Zip archive data"
# DSpellCheck plugin for Notepad++ - installed during start
$status =  Get-GitHubRelease -repo "Predelnik/DSpellCheck" -path "${SETUP_PATH}\DSpellCheck.zip" -match "x64.zip" -check "Zip archive data"

$TOOL_DEFINITIONS += @{
    Name = "Notepad++"
    Category = "Editors"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Editors\Notepad++.lnk"
            Target   = "`${env:ProgramFiles}\Notepad++\notepad++.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "notepad++"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".txt", ".log", ".xml", ".json", ".csv", ".ps1", ".py", ".js")
    ContextMenuSkipReason = "The selected editor is already registered for all files by start_sandbox.ps1."
    Tags = @("text-editor", "code-editor")
    Notes = "Notepad++ is a free source code editor and Notepad replacement that supports several programming languages."
    Tips = "Default text editor in the sandbox with the ComparePlus and DSpellCheck plugins. Use Search -> Find in Files for a quick grep across a folder and the Language menu for syntax highlighting."
    Usage = "notepad++ <file>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://notepad-plus-plus.org/"
    Vendor = "Don Ho"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/notepad-plus-plus/notepad-plus-plus/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "ComparePlus"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\downloads\comparePlus.zip"
            Expect = "Zip archive data"
        }
    )
    FileExtensions = @()
    Tags = @("text-editor", "binary-diffing", "plugins")
    Notes = "A diff plugin for Notepad++."
    Tips = "Side by side diff of two open files in Notepad++. Handy for comparing deobfuscation stages or configuration versions."
    Usage = "Notepad++: Plugins -> ComparePlus -> Compare"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/pnedev/comparePlus"
    Vendor = "pnedev"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/pnedev/comparePlus/blob/main/license.txt"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "DSpellCheck"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\downloads\DSpellCheck.zip"
            Expect = "Zip archive data"
        }
    )
    FileExtensions = @()
    Tags = @("text-editor", "plugins")
    Notes = "A spell-checker plugin for Notepad++."
    Tips = "Spell checking for report writing in Notepad++. The dictionaries come from the LibreOffice dictionaries repository."
    Usage = "Enabled automatically in Notepad++ (Plugins -> DSpellCheck)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Predelnik/DSpellCheck"
    Vendor = "Predelnik"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/Predelnik/DSpellCheck/blob/master/License.txt"
    PythonVersion = ""
}

# IRMind and its EVTX helper, which must be next to irmind.exe
$status = Get-GitHubRelease -repo "ns2switch/irmind" -path "${SETUP_PATH}\irmind.exe" -match "irmind-windows-x86_64.exe$" -check "PE32"
if ($status) {
    Copy-Item "${SETUP_PATH}\irmind.exe" "${TOOLS}\bin" -Force
}
$status = Get-GitHubRelease -repo "ns2switch/irmind" -path "${SETUP_PATH}\irmind-evtx.exe" -match "irmind-evtx-windows-x86_64.exe$" -check "PE32"
if ($status) {
    Copy-Item "${SETUP_PATH}\irmind-evtx.exe" "${TOOLS}\bin" -Force
}

$TOOL_DEFINITIONS += @{
    Name = "IRMind"
    Category = "IR"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\IR\IRMind (offline demo).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command irmind demo"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\IR\IRMind.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command irmind"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "irmind"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "irmind-evtx"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx", ".json", ".csv")
    ContextMenuSkipReason = "The files are added to a case in the program."
    Tags = @("incident-response", "ai", "tui", "timeline", "sigma", "log-analysis")
    Notes = "IRMind is a terminal assistant for incident investigations. It ingests local evidence into a case with a timeline and entity graph, runs local Sigma rules, loads forensic skills and keeps a signed chain of custody of every step. It is pre-1.0 evaluation software."
    Tips = "Run irmind demo for an offline walkthrough without a model or API key. Ingesting evidence, searching the timeline, Sigma rules and verifying cases work offline. Asking a model needs the network sandbox and an API key, or a local model through the OpenAI-compatible module. Keep the IRMind version that created a case, since case formats change between minor versions."
    Usage = "irmind demo ; irmind (TUI: /new, /ingest, /skills, /verify, /report)"
    SampleCommands = @(
        "irmind demo",
        "irmind --help"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/ns2switch/irmind"
    Vendor = "ns2switch"
    License = "Apache License 2.0 or MIT License"
    LicenseUrl = "https://github.com/ns2switch/irmind/blob/main/LICENSE-APACHE"
    PythonVersion = ""
}

# HindSight
$status = Get-GitHubRelease -repo "obsidianforensics/hindsight" -path "${SETUP_PATH}\hindsight.exe" -match "hindsight.exe" -check "PE32"
if ($status) {
    Copy-Item "${SETUP_PATH}\hindsight.exe" "${TOOLS}\bin"
}
# Hindsight GUI
$status = Get-GitHubRelease -repo "obsidianforensics/hindsight" -path "${SETUP_PATH}\hindsight_gui.exe" -match "hindsight_gui.exe" -check "PE32"
if ($status) {
    Copy-Item "${SETUP_PATH}\hindsight_gui.exe" "${TOOLS}\bin"
}

$TOOL_DEFINITIONS += @{
    Name = "HindSight"
    Category = "Files and apps\Browser"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\hindsight (Internet history forensics for Google Chrome and Chromium).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command hindsight.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\hindsight_gui.lnk"
            Target   = "`${TOOLS}\bin\hindsight_gui.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "hindsight"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db", ".sqlite")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Browser artifacts"
            Name      = "HindSight (Chromium profile)"
            # The default log and temp folders are next to hindsight.exe, which is read-only.
            # Without --temp_dir the report is empty and the exit code is still 0.
            Command   = (New-ExplorerCommand 'Set-Location (New-Item -ItemType Directory -Path hindsight-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop) && C:\Tools\bin\hindsight.exe -i $args[0] -o hindsight -l hindsight.log --temp_dir $env:TEMP\hindsight')
        }
    )
    Tags = @("browser-forensics", "browser", "artifact-extraction")
    Notes = "Browser forensics tool for Google Chrome (and other Chromium-based browsers)."
    Tips = "Parses Chromium history, downloads, cookies, cache, autofill and more into XLSX, SQLite or JSONL. hindsight_gui starts a local web interface. See forensic-webhistory for Firefox and IE."
    Usage = "hindsight.exe -i <Chrome profile folder> -o report -l hindsight.log --temp_dir `${env:TEMP}\hindsight"
    SampleCommands = @(
        "hindsight.exe -i `"C:\case\Chrome\Default`" -o report -f xlsx"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://dfir.blog/hindsight/"
    Vendor = "RyanDFIR"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/RyanDFIR/hindsight/blob/main/LICENSE.md"
    PythonVersion = ""
}

# evtx_dump
$status = Get-GitHubRelease -repo "omerbenamram/evtx" -path "${SETUP_PATH}\evtx_dump.exe" -match "exe" -check "PE32"
if ($status) {
    Copy-Item "${SETUP_PATH}\evtx_dump.exe" "${TOOLS}\bin"
}

$TOOL_DEFINITIONS += @{
    Name = "evtx_dump"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\evtx_dump (Utility to parse EVTX files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command evtx_dump.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "evtx_dump"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx")
    ContextMenu = @(
        @{
            Extension = ".evtx"
            Name      = "evtx_dump (JSONL to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Export-EvtxRun.ps1 $args[0]')
        }
    )
    Tags = @("log-analysis", "event-log", "windows")
    Notes = "A Fast (and safe) parser for the Windows XML Event Log (EVTX) format"
    Tips = "Fast EVTX to XML or JSON converter. Use -o jsonl with --no-indent for bulk processing with jq, and -t for multi threading on large files."
    Usage = "evtx_dump.exe -o jsonl <file.evtx> > out.jsonl"
    SampleCommands = @(
        "evtx_dump.exe -o jsonl System.evtx > System.jsonl"
        "evtx_dump.exe System.evtx"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/omerbenamram/evtx"
    Vendor = "omerbenamram"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/omerbenamram/evtx/blob/master/LICENSE-APACHE"
    PythonVersion = ""
}

# Visual Studio Code powershell extension
$status =  Get-GitHubRelease -repo "PowerShell/vscode-powershell" -path "${SETUP_PATH}\vscode\vscode-powershell.vsix" -match "vsix" -check "Zip archive data"
# vscode-shellcheck
if (Test-ToolIncluded -ToolName "vscode-shellcheck") {
    $status =  Get-GitHubRelease -repo "vscode-shellcheck/vscode-shellcheck" -path "${SETUP_PATH}\vscode\vscode-shellcheck.vsix" -match "vsix" -check "Zip archive data"
}
# Visual Studio Code spell checker extension
if (Test-ToolIncluded -ToolName "vscode-spell-checker") {
    $status =  Get-GitHubRelease -repo "streetsidesoftware/vscode-spell-checker" -path "${SETUP_PATH}\vscode\vscode-spell-checker.vsix" -match "vsix" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "VS Code PowerShell Extension"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".ps1", ".psm1", ".psd1")
    ContextMenuSkipReason = "Extension loaded by Visual Studio Code."
    Tags = @("text-editor", "powershell", "plugins")
    Notes = "Visual Studio Code PowerShell extension."
    Tips = "Provides PowerShell IntelliSense, linting and debugging in VS Code."
    Usage = "Installed into VS Code automatically."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/PowerShell/vscode-powershell"
    Vendor = "Microsoft"
    License = "MIT"
    LicenseUrl = "https://github.com/PowerShell/vscode-powershell/blob/main/LICENSE.txt"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "vscode-shellcheck"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("text-editor", "scripting", "plugins")
    Notes = "Shellcheck extension for VS Code."
    Tips = "Lints shell scripts in VS Code using shellcheck. Excluded from the Basic profile."
    Usage = "Installed into VS Code automatically."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://streetsidesoftware.github.io/vscode-spell-checker/"
    Vendor = "streetsidesoftware"
    License = "MIT"
    LicenseUrl = "https://github.com/vscode-shellcheck/vscode-shellcheck/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "VS Code Spell Checker"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("text-editor", "plugins")
    Notes = "Visual Studio Code Spell Checker extension."
    Tips = "Spell checking for Markdown, comments and strings in VS Code. Excluded from the Basic profile."
    Usage = "Installed into VS Code automatically."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://streetsidesoftware.github.io/vscode-spell-checker/"
    Vendor = "streetsidesoftware"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/streetsidesoftware/vscode-spell-checker/blob/main/LICENSE"
    PythonVersion = ""
}

# qpdf
$status = Get-GitHubRelease -repo "qpdf/qpdf" -path "${SETUP_PATH}\qpdf.zip" -match "msvc64.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\qpdf.zip" -Destination "${TOOLS}" -Target "${TOOLS}\qpdf" -MoveFrom "${TOOLS}\qpdf-*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "qpdf"
    Category = "Files and apps\PDF"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PDF\qpdf.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command qpdf.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "qpdf"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pdf")
    ContextMenu = @(
        @{
            Extension = ".pdf"
            Name      = "qpdf --json"
            Command   = (New-ExplorerCommand 'C:\Tools\qpdf\bin\qpdf --json $args[0] | C:\Tools\bin\fx.exe')
        }
    )
    Tags = @("pdf", "data-processing")
    Notes = "qpdf: A content-preserving PDF document transformer"
    Tips = "Use --qdf --object-streams=disable to rewrite a PDF into a readable form before inspecting objects and --decrypt to remove owner passwords. qpdf never executes PDF content, so it is safe on malicious files."
    Usage = "qpdf is a command-line tool and C++ library that performs content-preserving transformations on PDF files. It supports linearization, encryption, and numerous other features. It can also be used for splitting and merging files, creating PDF files (but you have to supply all the content yourself), and inspecting files for study or analysis. qpdf does not render PDFs or perform text extraction, and it does not contain higher-level interfaces for working with page contents. It is a low-level tool for working with the structure of PDF files and can be a valuable tool for anyone who wants to do programmatic or command-line-based manipulation of PDF files."
    SampleCommands = @(
        "qpdf.exe --check document.pdf"
        "qpdf.exe --password=secret --decrypt encrypted.pdf decrypted.pdf"
        "qpdf.exe --qdf --object-streams=disable document.pdf readable.pdf"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://qpdf.sourceforge.io/"
    Vendor = "qpdf"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/qpdf/qpdf/blob/main/LICENSE.txt"
    PythonVersion = ""
}

# Fibratus
if (Test-ToolIncluded -ToolName "Fibratus") {
    $status = Get-GitHubRelease -repo "rabbitstack/fibratus" -path "${SETUP_PATH}\fibratus.msi" -match "fibratus-[.0-9]+-amd64.msi$" -check "Composite Document File V2 Document"
}

$TOOL_DEFINITIONS += @{
    Name = "Fibratus"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\fibratus (runs dfirws-install -Fibratus).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Fibratus"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".etl")
    ContextMenuSkipReason = "Records and filters events on a running system."
    Tags = @("windows", "monitoring")
    Notes = "Adversary tradecraft detection, protection, and hunting"
    Tips = "Install on demand with dfirws-install.ps1 -Fibratus. Captures kernel events (process, file, registry, network) on the sandbox itself with YARA and rule based detections; use it to observe a detonated sample."
    Usage = "Fibratus detects, protects, and eradicates advanced adversary tradecraft by scrutinizing and asserting a wide spectrum of system events against a behavior-driven rule engine and YARA memory scanner."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.fibratus.io"
    Vendor = "rabbitstack"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/rabbitstack/fibratus/blob/master/LICENSE.MD"
    PythonVersion = ""
}

# Radare2
$radare_status = Get-GitHubRelease -repo "radareorg/radare2" -path "${SETUP_PATH}\radare2.zip" -match "w64.zip" -check "Zip archive data"
if ($radare_status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\radare2.zip" -o"${TOOLS}" | Out-Null
    if (Test-Path "${TOOLS}\radare2") {
        Remove-Item "${TOOLS}\radare2" -Recurse -Force
    }
    Move-Item ${TOOLS}\radare2-* ${TOOLS}\radare2
}

$TOOL_DEFINITIONS += @{
    Name = "Radare2"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\radare2.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command radare2 -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "radare2"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".so", ".mach-o")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".elf", ".so")) {
            @{
                Extension = $extension
                Group     = "Open in"
                Name      = "radare2 (analyze and open shell)"
                Command   = (New-ExplorerCommand 'C:\Tools\radare2\bin\radare2.exe -A $args[0]')
            }
        }
    )
    Tags = @("reverse-engineering", "disassembler", "debugging")
    Notes = "UNIX-like reverse engineering framework and command-line toolset"
    Tips = "Type ? for help. Common commands: aaa (analyse), afl (list functions), pdf @ main (disassemble), s (seek), V (visual mode), pdc (pseudo code), iz (strings)."
    Usage = "radare2 -A <file>"
    SampleCommands = @(
        "radare2 -A sample.exe"
        "rabin2 -I sample.exe"
        "rabin2 -zz sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.radare.org"
    Vendor = "radareorg"
    License = "LGPL-3.0"
    LicenseUrl = "https://github.com/radareorg/radare2/blob/master/COPYING.md"
    PythonVersion = ""
}

# radare2-mcp - MCP server for radare2
# TODO: Not working
$status = Get-GitHubRelease -repo "radareorg/radare2-mcp" -path "${SETUP_PATH}\r2mcp.zip" -match "windows.zip" -check "Zip archive data"
if ($status -or $radare_status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\r2mcp.zip" -o"${TOOLS}\radare2\bin" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "radare2-mcp"
    Homepage = "https://github.com/radareorg/radare2-mcp"
    Vendor = "radareorg"
    License = "MIT License"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\radare2\bin\r2mcp.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".so")
    ContextMenuSkipReason = "Server launched by an MCP client."
    Tags = @("reverse-engineering", "mcp", "ai")
    Notes = "MCP stdio server for radare2. Enables AI assistants to interact with radare2 for binary analysis. Known issue: Windows binary may crash with stack overflow (GitHub issue #24)."
    Tips = "Currently not working in dfirws."
    Usage = "Enable radare2-mcp in opencode.json (see local\defaults\opencode.json)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Radare2")
    LicenseUrl = "https://github.com/radareorg/radare2-mcp/blob/main/LICENSE"
    PythonVersion = ""
}

# Iaito by Radareorg
$status = Get-GitHubRelease -repo "radareorg/iaito" -path "${SETUP_PATH}\iaito.zip" -match "iaito.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\iaito.zip" -Destination "${TOOLS}" -Target "${TOOLS}\iaito"
    if (Test-Path "${TOOLS}\__MACOSX") {
        Remove-Item "${TOOLS}\__MACOSX" -Recurse -Force
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Iaito"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\iaito.lnk"
            Target   = "`${TOOLS}\iaito\iaito.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\iaito\iaito.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".so")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".elf", ".bin", ".so")) {
            @{
                Extension = $extension
                Group     = "Open in"
                Name      = "Iaito"
                Command   = '"C:\Tools\iaito\iaito.exe" "%1"'
            }
        }
    )
    Tags = @("reverse-engineering", "disassembler", "gui")
    Notes = "iaito is the official graphical interface for radare2, a libre reverse engineering framework."
    Tips = "Official radare2 GUI with graph views and the decompiler. Use it when you prefer clicking over the radare2 command line; Cutter is the Rizin based alternative."
    Usage = "GUI: start from the desktop shortcut and open a binary."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/radareorg/iaito"
    Vendor = "radareorg"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/radareorg/iaito/blob/master/COPYING"
    PythonVersion = ""
}

# hfs
$status = Get-GitHubRelease -repo "rejetto/hfs" -path "${SETUP_PATH}\hfs.zip" -match "hfs-windows-x64" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\hfs.zip" -Destination "${TOOLS}\hfs" -Target "${TOOLS}\hfs"
}

$TOOL_DEFINITIONS += @{
    Name = "hfs"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\hfs.exe.lnk"
            Target   = "`${TOOLS}\hfs\hfs.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\hfs\hfs.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("http", "network")
    Notes = "hfs is a simple HTTP file server for Windows."
    Tips = "Serves files over HTTP from the sandbox to another machine. Only useful in the network enabled sandbox."
    Usage = "GUI: start hfs and share a folder."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/rejetto/hfs"
    Vendor = "rejetto"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/rejetto/hfs/blob/main/LICENSE.txt"
    PythonVersion = ""
}

# obsidian-mitre-attack
if (Test-ToolIncluded -ToolName "obsidian-mitre-attack") {
    $status = Get-GitHubRelease -repo "reuteras/obsidian-mitre-attack" -path "${SETUP_PATH}\obsidian-mitre-attack.zip" -match "standard.zip" -check "Zip archive data"
    if ($status) {
        if (Test-Path "${TOOLS}\obsidian-mitre-attack") {
            Remove-Item "${TOOLS}\obsidian-mitre-attack" -Recurse -Force
        }
        & $SEVENZIP x -aoa "${SETUP_PATH}\obsidian-mitre-attack.zip" -o"${TOOLS}" | Out-Null
        Move-Item "${TOOLS}\MITRE" "${TOOLS}\obsidian-mitre-attack"
        Remove-Item "${TOOLS}\README.md" -Force
    }
}

$TOOL_DEFINITIONS += @{
    Name = "obsidian-mitre-attack"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "mitre-attack", "threat-intelligence")
    Notes = "A vault for Obsidian.md containing the MITRE ATT&CK framework in markdown format."
    Tips = "MITRE ATT&CK as linked Markdown notes. Copy it into your case vault to link techniques directly from your investigation notes."
    Usage = "Open the vault folder in Obsidian or copy it into your case vault."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/reuteras/obsidian-mitre-attack"
    Vendor = "reuteras"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/reuteras/obsidian-mitre-attack/blob/main/LICENSE"
    PythonVersion = ""
}

# Cutter
if (Test-ToolIncluded -ToolName "Cutter") {
    $status = Get-GitHubRelease -repo "rizinorg/cutter" -path "${SETUP_PATH}\cutter.zip" -match "Windows-x86_64.zip" -check "Zip archive data"
    if ($status) {
        & $SEVENZIP x -aoa "${SETUP_PATH}\cutter.zip" -o"${TOOLS}" | Out-Null
        if (Test-Path "${TOOLS}\cutter") {
            Remove-Item "${TOOLS}\cutter" -Recurse -Force
        }
        Move-Item ${TOOLS}\Cutter-* ${TOOLS}\cutter
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Cutter"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\Cutter.lnk"
            Target   = "`${TOOLS}\cutter\cutter.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\rizin.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rizin -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "cutter"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "rizin"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".so", ".dylib")
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "Binary analysis"
            Name      = "Cutter"
            Command   = '"C:\Tools\cutter\cutter.exe" "%1"'
        }
    )
    Tags = @("reverse-engineering", "disassembler", "decompiler", "gui")
    Notes = "Cutter is a Qt and C++ GUI powered by Rizin that provides an intuitive interface for reverse engineering and analyzing binaries across multiple platforms."
    Tips = "Rizin based GUI with decompiler, graph view and plugin support (radare2-deep-graph, cutterref, cutter-jupyter). Excluded from the Basic profile."
    Usage = "GUI: start from the desktop shortcut and open a binary."
    SampleCommands = @(
        "cutter.exe sample.exe"
        "rizin -A sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://cutter.re"
    Vendor = "rizinorg"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/rizinorg/cutter/blob/dev/COPYING"
    PythonVersion = ""
}

# Nerd fonts - installed during start
# Meslo is the default font, always downloaded
$status =  Get-GitHubRelease -repo "ryanoasis/nerd-fonts" -path "${SETUP_PATH}\Meslo.zip" -match "Meslo.zip" -check "Zip archive data"
# Additional fonts only in Full profile
if (Test-ToolIncluded -ToolName "Extra Nerd Fonts") {
    $status =  Get-GitHubRelease -repo "ryanoasis/nerd-fonts" -path "${SETUP_PATH}\JetBrainsMono.zip" -match "JetBrainsMono.zip" -check "Zip archive data"
    $status =  Get-GitHubRelease -repo "ryanoasis/nerd-fonts" -path "${SETUP_PATH}\LiberationMono.zip" -match "LiberationMono.zip" -check "Zip archive data"
    $status =  Get-GitHubRelease -repo "ryanoasis/nerd-fonts" -path "${SETUP_PATH}\Terminus.zip" -match "Terminus.zip" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "Nerd Fonts"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".ttf", ".otf")
    ContextMenuSkipReason = "Shared runtime, driver or font dependency."
    Tags = @("terminal", "shell")
    Notes = "Nerd Fonts for terminal and more."
    Tips = "Patched fonts used by Windows Terminal and oh-my-posh for icons in the prompt. Extra Nerd Fonts are excluded from the Basic profile."
    Usage = "Installed at sandbox start; nothing to run."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://NerdFonts.com"
    Vendor = "ryanoasis"
    License = "OFL-1.1 (fonts) and MIT (scripts)"
    LicenseUrl = "https://github.com/ryanoasis/nerd-fonts/blob/master/LICENSE"
    PythonVersion = ""
}

# Perl by Strawberry
if (Test-ToolIncluded -ToolName "Strawberry Perl") {
    $status = Get-GitHubRelease -repo "StrawberryPerl/Perl-Dist-Strawberry" -path "${SETUP_PATH}\perl.zip" -match "portable.zip" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\perl.zip" -Destination "${TOOLS}\perl" -Target "${TOOLS}\perl"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Strawberry Perl"
    Category = "Programming"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\perl.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command perl -v"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\perl\perl\bin\perl.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pl", ".pm")
    ContextMenuSkipReason = "Do not execute selected evidence as a script."
    Tags = @("scripting", "runtime")
    Notes = "Strawberry Perl is a Perl distribution for Windows that includes a complete Perl environment."
    Tips = "Perl runtime for Perl based tools and older forensic parsers. exiftool has its own bundled runtime and does not need it."
    Usage = "perl script.pl"
    SampleCommands = @(
        "perl script.pl"
        "perl -ne `"print if /pattern/`" file.txt"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://strawberryperl.com"
    Vendor = "StrawberryPerl"
    License = "Artistic-1.0-Perl or GPL-1.0-or-later"
    LicenseUrl = "https://github.com/StrawberryPerl/Perl-Dist-Strawberry/blob/master/LICENSE"
    PythonVersion = ""
}

# sidr
$status = Get-GitHubRelease -repo "strozfriedberg/sidr" -path "${SETUP_PATH}\sidr.exe" -match "sidr.exe" -check "PE32"
if ($status) {
    Copy-Item "${SETUP_PATH}\sidr.exe" "${TOOLS}\bin"
}

$TOOL_DEFINITIONS += @{
    Name = "sidr"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\sidr (Search Index DB Reporter - handles both ESE (.edb) and SQLite).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sidr --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "sidr"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".edb", ".db")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Windows artifacts"
            Name      = "sidr (Windows Search index)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\sidr.exe -f csv -o (New-Item -ItemType Directory -Path search-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName $args[0]')
        }
        # sidr takes the folder with the database.
        @{
            Extension = ".edb"
            Name      = "sidr (Windows Search index)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\sidr.exe -f csv -o (New-Item -ItemType Directory -Path search-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName (Split-Path -LiteralPath $args[0])')
        }
    )
    Tags = @("browser-forensics", "forensics")
    Notes = "Search Index Database Reporter"
    Tips = "Reports on the Windows Search index (files, emails, activity history) from Windows.edb or the newer SQLite based Windows.db. Copy the database from the image first."
    Usage = "sidr <folder containing Windows.edb or Windows.db> -o <output dir>"
    SampleCommands = @(
        "sidr C:\case\search -f csv -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/strozfriedberg/sidr"
    Vendor = "strozfriedberg"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/strozfriedberg/sidr/blob/main/LICENSE"
    PythonVersion = ""
}

# jadx - installed during start
if (Test-ToolIncluded -ToolName "jadx") {
    $status =  Get-GitHubRelease -repo "skylot/jadx" -path "${SETUP_PATH}\jadx.zip" -match "jadx-1" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "jadx"
    Category = "Programming\Java"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Java\Jadx (runs dfirws-install -Jadx).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Jadx"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Jadx"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Program Files\jadx\bin\jadx.bat"
            Expect = "text"
        }
    )
    FileExtensions = @(".apk", ".dex", ".jar", ".class", ".zip")
    # Added to the right-click menu by dfirws-install.ps1 -Jadx.
    ContextMenu = @(
        foreach ($androidExtension in @(".apk", ".dex")) {
            @{
                Extension       = $androidExtension
                Name            = "jadx-gui"
                Command         = "`"C:\Program Files\jadx\bin\jadx-gui.bat`" `"%1`""
                RequiresInstall = "Jadx"
            }
        }
    )
    Tags = @("reverse-engineering", "android", "decompiler", "java", "deobfuscation")
    Notes = "Dex to Java decompiler"
    Tips = "Install on demand. jadx-gui decompiles APK and DEX to Java source with resource browsing. Run apkid first to see if the app is packed or obfuscated."
    Usage = "dfirws-install.ps1 -Jadx"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/skylot/jadx"
    Vendor = "skylot"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/skylot/jadx/blob/master/LICENSE"
    PythonVersion = ""
}

# Sleuthkit
$status = Get-GitHubRelease -repo "sleuthkit/sleuthkit" -path "${SETUP_PATH}\sleuthkit.zip" -match "win32.zip$" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\sleuthkit.zip" -Destination "${TOOLS}" -Target "${TOOLS}\sleuthkit" -MoveFrom "${TOOLS}\sleuthkit-*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "Sleuthkit"
    Category = "Files and apps\Disk"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\blkcalc (Calculates where data in the unallocated space image (from blkls) exists in the original image - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command blkcalc.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\blkcat (Extracts the contents of a given data unit - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command blkcat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\blkls (Lists the details about data units and can extract the unallocated space of the file system - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command blkls.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\blkstat (Displays the statistics about a given data unit in an easy to read format - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command blkstat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\fcat - sleuthkit.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command fcat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\ffind (Finds allocated and unallocated file names that point to a given meta data structure - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ffind.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\fls (Lists allocated and deleted file names in a directory - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command fls.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\fsstat (Shows file system details and statistics including layout, sizes, and labels - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command fsstat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\hfind (Uses a binary sort algorithm to lookup hashes in the NIST NSRL, Hashkeeper, and custom hash databases created by md5sum - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command hfind.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\icat (Extracts the data units of a file, which is specified by its meta data address (instead of the file name) - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command icat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\ifind (Finds the meta data structure that has a given file name pointing to it or the meta data structure that points to a given data unit - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ifind.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\ils (Lists the meta data structures and their contents in a pipe delimited format - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ils.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\img_cat (This tool will show the raw contents of an image file - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command img_cat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\img_stat (tool will show the details of the image format - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command img_stat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\istat (Displays the statistics and details about a given meta data structure in an easy to read format - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command istat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\jcat (Display the contents of a specific journal block - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command jcat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\jls (List the entries in the file system journal - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command jls.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\mmcat (Extracts the contents of a specific volume to STDOUT - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mmcat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\mmls (Displays the layout of a disk, including the unallocated space - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mmls.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\mmstat (Display details about a volume system (typically only the type) - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mmstat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\pstat - sleuthkit.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pstat.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\tsk_comparedir (Compares a local directory hierarchy with the contents of raw device (or disk image) - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command tsk_comparedir.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\tsk_gettimes (Extracts all of the temporal data from the image to make a timeline - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command tsk_gettimes.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\tsk_imageinfo - sleuthkit.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command tsk_imageinfo.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\tsk_loaddb (Loads the metadata from an image into a SQLite database - sleuthkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command tsk_loaddb.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\tsk_recover (Extracts the unallocated (or allocated) files from a disk image to a local directory) - sleuthkit.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command tsk_recover.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "blkcalc"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dd", ".raw", ".E01", ".img", ".vmdk")
    ContextMenu = @(
        foreach ($extension in @(".dd", ".raw", ".E01", ".img", ".vmdk")) {
            @{
                Extension = $extension
                Name      = "Sleuth Kit (partition layout)"
                Command   = (New-ExplorerCommand 'C:\Tools\sleuthkit\bin\mmls.exe $args[0]')
            }
        }
    )
    Tags = @("disk-forensics", "filesystem", "forensics")
    Notes = "The Sleuth Kit® (TSK) is a library and collection of command line digital forensics tools that allow you to investigate volume and file system data. The library can be incorporated into larger digital forensics tools and the command line tools can be directly used to find evidence."
    Tips = "Command line file system tools: mmls for partitions, fls for listing files, icat to extract by inode, tsk_recover for bulk recovery, blkls for unallocated space and mactime for timelines."
    Usage = "mmls image.E01 ; fls -o <sector offset> -r image.E01"
    SampleCommands = @(
        "mmls.exe image.dd"
        "fls.exe -o 2048 -r image.dd"
        "icat.exe -o 2048 image.dd 0 > MFT"
        "tsk_recover.exe -o 2048 -e image.dd output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "http://www.sleuthkit.org/sleuthkit/"
    Vendor = "sleuthkit"
    License = "Various (IPL-1.0, CPL-1.0, GPL, Apache-2.0, MIT and BSD parts)"
    LicenseUrl = "https://github.com/sleuthkit/sleuthkit/tree/develop/licenses"
    PythonVersion = ""
}

# qrtool
$status = Get-GitHubRelease -repo "sorairolake/qrtool" -path "${SETUP_PATH}\qrtool.zip" -match "x86_64-pc-windows-msvc" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\qrtool.zip" -Destination "${TOOLS}" -Target "${TOOLS}\qrtool" -MoveFrom "${TOOLS}\qrtool-*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "qrtool"
    Category = "Files and apps"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "qrtool"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".png", ".svg", ".jpg", ".jpeg", ".bmp", ".gif")
    ContextMenu = @(
        foreach ($extension in @(".png", ".jpg", ".jpeg", ".bmp", ".gif")) {
            @{
                Extension = $extension
                Name      = "qrtool (decode QR code)"
                Command   = (New-ExplorerCommand 'C:\Tools\qrtool\qrtool.exe decode $args[0]')
            }
        }
    )
    Tags = @("encoding", "decoding")
    Notes = "Tool for decoding QR codes from images"
    Tips = "Decode QR codes from images found in phishing mails or screenshots, or encode text into a QR image with 'qrtool encode'."
    Usage = "qrtool decode image.png"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://sorairolake.github.io/qrtool/"
    Vendor = "sorairolake"
    License = "Apache-2.0 OR MIT"
    LicenseUrl = "https://github.com/sorairolake/qrtool/tree/develop/LICENSES"
    PythonVersion = ""
}

# debloat
$status = Get-GitHubRelease -repo "Squiblydoo/debloat" -path "${SETUP_PATH}\debloat.zip" -match "Windows" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\debloat.zip" -o"${TOOLS}\bin" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "debloat"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\Debloat.lnk"
            Target   = "`${TOOLS}\bin\debloat.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "debloat"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll")
    ContextMenuSkipReason = "Has no documented way to open a file from the command line."
    Tags = @("malware-analysis", "pe-analysis", "deobfuscation")
    Notes = "A GUI and CLI tool for removing bloat from executables"
    Tips = "Removes junk padding that malware uses to exceed sandbox and upload size limits so the file can be scanned and shared. Keep the original for hashing."
    Usage = "debloat.exe <bloated.exe>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Squiblydoo/debloat"
    Vendor = "Squiblydoo"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/Squiblydoo/debloat/blob/main/LICENSE"
    PythonVersion = ""
}

# Thumbcacheviewer
$status = Get-GitHubRelease -repo "thumbcacheviewer/thumbcacheviewer" -path "${SETUP_PATH}\thumbcacheviewer.zip" -match "viewer_64" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\thumbcacheviewer.zip" -Destination "${TOOLS}\thumbcacheviewer" -Target "${TOOLS}\thumbcacheviewer"
}

$TOOL_DEFINITIONS += @{
    Name = "Thumbcacheviewer"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Thumbcache Viewer.lnk"
            Target   = "`${TOOLS}\thumbcacheviewer\thumbcache_viewer.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "thumbcache_viewer"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db")
    ContextMenu = @(
        @{
            Extension = ".db"
            Name      = "Thumbcache Viewer"
            Command   = '"C:\Tools\thumbcacheviewer\thumbcache_viewer.exe" "%1"'
        }
    )
    Tags = @("windows", "forensics", "metadata")
    Notes = "Thumbcache Viewer - Extract Windows Vista, Windows 7, Windows 8, Windows 8.1, and Windows 10 thumbcache database files."
    Tips = "Extracts thumbnails from Windows thumbcache databases, which can show images that were later deleted. Map entries to file names with the Windows Search database (Windows.edb)."
    Usage = "GUI: start from the desktop shortcut and open thumbcache_*.db files."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://thumbcacheviewer.github.io/"
    Vendor = "thumbcacheviewer"
    License = "GPL-3.0-or-later"
    LicenseUrl = "https://github.com/thumbcacheviewer/thumbcacheviewer"
    PythonVersion = ""
}

# gron
$status = Get-GitHubRelease -repo "tomnomnom/gron" -path "${SETUP_PATH}\gron.zip" -match "gron-windows-amd64" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\gron.zip" -o"${TOOLS}\bin" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "gron"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\gron (Make JSON greppable).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command gron -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "gron"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".json")
    ContextMenu = @(
        @{
            Extension = ".json"
            Name      = "gron (flatten JSON)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\gron.exe $args[0]')
        }
    )
    Tags = @("json", "data-processing", "search")
    Notes = "gron makes JSON greppable by transforming it into discrete assignments that can be easily searched and filtered using standard command-line tools."
    Tips = "Turns JSON into greppable assignments. Pipe the matching lines back through 'gron --ungron' to rebuild JSON from the selection."
    Usage = "gron file.json | rg <term>"
    SampleCommands = @(
        "gron file.json | rg name"
        "gron file.json | rg name | gron --ungron"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/tomnomnom/gron"
    Vendor = "tomnomnom"
    License = "MIT"
    LicenseUrl = "https://github.com/tomnomnom/gron/blob/master/LICENSE"
    PythonVersion = ""
}

# MemProcFS
$status = Get-GitHubRelease -repo "ufrisk/MemProcFS" -path "${SETUP_PATH}\memprocfs.zip" -match "win_x64" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\memprocfs.zip" -Destination "${TOOLS}\MemProcFS" -Target "${TOOLS}\MemProcFS"
}

$TOOL_DEFINITIONS += @{
    Name = "MemProcFS"
    Category = "Memory"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Memory\MemProcFS.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command MemProcFS.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "MemProcFS"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dmp", ".raw", ".vmem", ".img", ".mem")
    # MemProcFS needs Dokany to mount the memory image, so the menu is added by
    # dfirws-install.ps1 -Dokany.
    ContextMenu = @(
        foreach ($memoryExtension in @(".vmem", ".raw", ".mem", ".dmp")) {
            @{
                Extension       = $memoryExtension
                Name            = "MemProcFS (mount as M:)"
                Command         = (New-ExplorerCommand 'C:\Tools\MemProcFS\MemProcFS.exe -device $args[0]')
                RequiresInstall = "Dokany"
            }
        }
    )
    Tags = @("memory-forensics", "filesystem")
    Notes = "MemProcFS is an easy and convenient way of viewing physical memory as files in a virtual file system."
    Tips = "To fix the problem with python from Cutter you can run this in the terminal before running MemProcFS: `$env:PATH = (`$env:PATH -split ';' | Where-Object {`$_ -notlike '*cutter*'}) -join ';'"
    Usage = "MemProcFS.exe -device <memory image> -forensic 1"
    SampleCommands = @(
        "MemProcFS.exe -device memory.dmp"
        "MemProcFS.exe -device memory.dmp -forensic 1"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/ufrisk/MemProcFS"
    Vendor = "ufrisk"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/ufrisk/MemProcFS/blob/master/LICENSE"
    PythonVersion = ""
}

# upx
$status = Get-GitHubRelease -repo "upx/upx" -path "${SETUP_PATH}\upx.zip" -match "win64" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\upx.zip" -Destination "${TOOLS}" -Target "${TOOLS}\upx" -MoveFrom "${TOOLS}\upx-*" -CleanAfterExtract
}

$TOOL_DEFINITIONS += @{
    Name = "upx"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\upx.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command upx"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "upx"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".elf")) {
            @{
                Extension = $extension
                Group     = "Extract"
                Name      = "upx (unpack to readwrite)"
                Command   = (New-ExplorerCommand 'C:\Tools\upx\upx.exe -d $args[0] -o upx-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).bin')
            }
        }
        foreach ($extension in @(".exe", ".dll", ".elf")) {
            @{
                Extension = $extension
                Group     = "Details"
                Name      = "upx (list packing)"
                Command   = (New-ExplorerCommand 'C:\Tools\upx\upx.exe -l $args[0]')
            }
        }
    )
    Tags = @("packer-detection", "pe-analysis", "compression")
    Notes = "UPX is a free, portable, extendable, high-performance executable packer."
    Tips = "Unpacks UPX packed samples. If it fails the sample uses a modified UPX header; fix the header in PE-bear or dump the unpacked image from memory instead."
    Usage = "upx -d packed.exe -o unpacked.exe"
    SampleCommands = @(
        "upx -l packed.exe"
        "upx -t packed.exe"
        "upx -d packed.exe -o unpacked.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://upx.github.io"
    Vendor = "upx"
    License = "GPL-2.0-or-later with the UPX exception"
    LicenseUrl = "https://github.com/upx/upx/blob/devel/LICENSE"
    PythonVersion = ""
}

# Velociraptor
if (Test-ToolIncluded -ToolName "Velociraptor") {
    $status = Get-GitHubRelease -repo "velocidex/velociraptor" -path "${SETUP_PATH}\velociraptor.exe" -match "windows-amd64.exe$" -check "PE32"
    if ($status) {
        Copy-Item "${SETUP_PATH}\velociraptor.exe" "${TOOLS}\bin\" -Force
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Velociraptor"
    Category = "IR"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\IR\velociraptor.exe (Velociraptor is an advanced digital forensic and incident response tool that enhances your visibility into your endpoints).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command velociraptor.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "velociraptor"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".json", ".csv")
    ContextMenuSkipReason = "Collects from a running system or an image with a configuration."
    Tags = @("incident-response", "forensics", "endpoint-detection")
    Notes = "Velociraptor is an advanced digital forensic and incident response tool that enhances your visibility into your endpoints."
    Tips = "Excluded from the Basic profile. Use 'velociraptor.exe gui' for a local instance, or run artifacts offline against a directory with 'velociraptor.exe artifacts collect' and the offline collector."
    Usage = "velociraptor.exe gui"
    SampleCommands = @(
        "velociraptor.exe gui"
        "velociraptor.exe artifacts list"
        "velociraptor.exe artifacts collect Windows.System.Pslist"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://docs.velociraptor.app/"
    Vendor = "Velocidex"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/Velocidex/velociraptor/blob/master/LICENSE"
    PythonVersion = ""
}

# Witr
$status = Get-GitHubRelease -repo "pranshuparmar/witr" -path "${SETUP_PATH}\witr.zip" -match "witr-windows-amd64.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\witr.zip" "witr.exe" -o"${TOOLS}\bin" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "Witr"
    Category = "IR"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\IR\witr (Why is this running).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command witr.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "witr"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("forensics", "triage")
    Notes = "Why is this running?"
    Tips = "Explains why a process is running by walking parent processes, services and scheduled tasks. Use it on the sandbox after detonating a sample."
    Usage = "witr <pid>"
    SampleCommands = @(
        "witr.exe --pid 1234"
        "witr.exe --port 443"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/pranshuparmar/witr"
    Vendor = "pranshuparmar"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/pranshuparmar/witr/blob/main/LICENSE"
    PythonVersion = ""
}

# fq
$status = Get-GitHubRelease -repo "wader/fq" -path "${SETUP_PATH}\fq.zip" -match "windows_amd64.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\fq.zip" -o"${TOOLS}\bin" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "fq"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\fq (jq for binary formats).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command fq -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "fq"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap", ".pcapng", ".mp4", ".mp3", ".flac", ".zip", ".tar", ".gif", ".png", ".m4a", ".m4v", ".webm", ".3gp", ".aac", ".opus")
    ContextMenu = @(
        foreach ($extension in @(".pcap", ".pcapng", ".mp4", ".mp3", ".flac", ".zip", ".tar", ".gif", ".png", ".m4a", ".m4v", ".webm", ".3gp", ".aac", ".opus")) {
            @{
                Extension = $extension
                Name      = "fq (decode binary structure)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\fq.exe d $args[0]')
            }
        }
    )
    Tags = @("data-processing", "binary-analysis", "file-analysis")
    Notes = "jq for binary formats - tool, language and decoders for working with binary and text formats"
    Tips = "jq for binary formats: decodes PE, ELF, PCAP, ZIP, PNG, MP4 and many more into a queryable tree. Use -d <format> to force a decoder and jq expressions to extract fields."
    Usage = "fq d file.bin"
    SampleCommands = @(
        "fq d file.mp4"
        "fq -d pcap . capture.pcap"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/wader/fq"
    Vendor = "wader"
    License = "MIT"
    LicenseUrl = "https://github.com/wader/fq/blob/master/LICENSE"
    PythonVersion = ""
}

# fqlite
if (Test-ToolIncluded -ToolName "fqlite") {
    $status = Get-GitHubRelease -repo "pawlaszczyk/fqlite" -path "${SETUP_PATH}\fqlite.exe" -match "windows.exe" -check "PE32"
}

$TOOL_DEFINITIONS += @{
    Name = "fqlite"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\fqlite (runs dfirws-install -FQLite).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -FQLite"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -FQLite"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Users\WDAGUtilityAccount\AppData\Local\fqlite\fqlite.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db", ".sqlite", ".sqlite3")
    ContextMenuSkipReason = "Has no documented way to open a file from the command line."
    Tags = @("database", "sqlite", "forensics")
    Notes = "FQLite - SQLite Forensic Toolkit. FQLite is a tool to find and restore deleted records in SQlite databases. It therefore examines the database for entries marked as deleted."
    Tips = "Install on demand. Recovers deleted records from SQLite databases, WAL and journal files. Open evidence copies, not originals."
    Usage = "dfirws-install.ps1 -FQLite"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.staff.hs-mittweida.de/~pawlaszc/fqlite/"
    Vendor = "pawlaszczyk"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/pawlaszczyk/fqlite/blob/master/LICENSE"
    PythonVersion = ""
}

# imhex
$status = Get-GitHubRelease -repo "WerWolv/ImHex" -path "${SETUP_PATH}\imhex.zip" -match "Portable-NoGPU-x86_64.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\imhex.zip" -Destination "${TOOLS}\imhex" -Target "${TOOLS}\imhex"
}

$TOOL_DEFINITIONS += @{
    Name = "ImHex"
    Category = "Editors"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Editors\ImHex.lnk"
            Target   = "`${TOOLS}\imhex\imhex-gui.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\ImHex.lnk"
            Target   = "`${TOOLS}\imhex\imhex-gui.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "imhex-gui"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "imhex"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".bin", ".hex", ".elf")
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "View"
            Name      = "ImHex (hex editor)"
            Command   = '"C:\Tools\imhex\imhex-gui.exe" "%1"'
        }
    )
    Tags = @("hex-editor", "binary-analysis", "reverse-engineering")
    Notes = "ImHex is a hex editor for binary analysis and pattern language."
    Tips = "Hex editor with a pattern language for parsing structures, data inspector, entropy view and diffing. Patterns for common formats are included and can be applied from the pattern store when online."
    Usage = "GUI: start from the desktop shortcut and open a file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://imhex.werwolv.net/"
    Vendor = "WerWolv"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/WerWolv/ImHex/blob/master/LICENSE"
    PythonVersion = ""
}

# chainsaw
$status = Get-GitHubRelease -repo "WithSecureLabs/chainsaw" -path "${SETUP_PATH}\chainsaw.zip" -match "x86_64-pc-windows-msvc" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\chainsaw.zip" -Destination "${TOOLS}" -Target "${TOOLS}\chainsaw"
}

$TOOL_DEFINITIONS += @{
    Name = "chainsaw"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\chainsaw (Rapidly work with Forensic Artefacts).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command chainsaw.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "chainsaw"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Event logs"
            Name      = "Chainsaw (recursive Sigma hunt to CSV)"
            Command   = (New-ExplorerCommand 'C:\Tools\chainsaw\chainsaw.exe hunt $args[0] -s C:\git\sigma\rules --mapping C:\Tools\chainsaw\mappings\sigma-event-logs-all.yml --csv --output chainsaw-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff)')
        }
        @{
            Extension = ".evtx"
            Name      = "chainsaw hunt (Sigma, CSV to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\chainsaw\chainsaw.exe hunt $args[0] -s C:\git\sigma\rules --mapping C:\Tools\chainsaw\mappings\sigma-event-logs-all.yml --csv --output C:\Users\WDAGUtilityAccount\Desktop\readwrite\chainsaw-$(Get-Date -Format yyyyMMdd-HHmmss)')
        }
    )
    Tags = @("log-analysis", "incident-response", "sigma", "detection")
    Notes = "Rapidly Search and Hunt through Windows Forensic Artefacts"
    Tips = "Fast Sigma based hunting in EVTX plus search and dump commands for other artifacts (MFT, SRUM, shimcache). Use the mappings shipped with chainsaw and add chainsaw-rules for more coverage."
    Usage = "chainsaw hunt <evtx dir> -s <sigma rules dir> --mapping <mapping.yml>"
    SampleCommands = @(
        "chainsaw.exe hunt evtx -s C:\git\sigma\rules\windows --mapping C:\Tools\chainsaw\mappings\sigma-event-logs-all.yml"
        "chainsaw.exe search -t `"Event.System.EventID: =4624`" evtx"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/WithSecureLabs/chainsaw"
    Vendor = "WithSecureLabs"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/WithSecureOpenSource/chainsaw/blob/master/LICENCE"
    PythonVersion = ""
}

# yara
$status = Get-GitHubRelease -repo "VirusTotal/yara" -path "${SETUP_PATH}\yara.zip" -match "win64" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\yara.zip" -o"${TOOLS}" | Out-Null
    if (Test-Path "${TOOLS}\bin\yara.exe") {
        Remove-Item "${TOOLS}\bin\yara.exe" -Force
    }
    if (Test-Path "${TOOLS}\bin\yarac.exe") {
        Remove-Item "${TOOLS}\bin\yarac.exe" -Force
    }
    Move-Item ${TOOLS}\yara64.exe ${TOOLS}\bin\yara.exe
    Move-Item ${TOOLS}\yarac64.exe ${TOOLS}\bin\yarac.exe
}

$TOOL_DEFINITIONS += @{
    Name = "YARA"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\yara.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command yara.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\yarac.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command yarac.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "yara"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "yarac"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".yar", ".yara", ".exe", ".dll", ".bin")
    ContextMenuSkipReason = "Existing Forge actions handle file and folder scans. Use YARA-X for rule compilation."
    Tags = @("yara", "malware-analysis", "detection", "detection-rules")
    Notes = "YARA is a tool for identifying and classifying malware."
    Tips = "Scan files with YARA rules; -s prints matching strings and -m the metadata. Compile large rule sets with yarac for reuse. yara-x is the newer engine with the same rule syntax."
    Usage = "yara -r rules.yar <file or dir>"
    SampleCommands = @(
        "yara.exe -s rules.yar sample.exe"
        "yara.exe -r rules.yar C:\case"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://virustotal.github.io/yara/"
    Vendor = "VirusTotal"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/VirusTotal/yara/blob/master/COPYING"
    PythonVersion = ""
}

# yara-x
$status = Get-GitHubRelease -repo "VirusTotal/yara-x" -path "${SETUP_PATH}\yara-x.zip" -match "x86_64-pc-windows-msvc" -check "Zip archive data"
if ($status) {
    if (Test-Path "${TOOLS}\bin\yr.exe") {
        Remove-Item "${TOOLS}\bin\yr.exe" -Recurse -Force
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\yara-x.zip" -o"${TOOLS}" | Out-Null
    Move-Item ${TOOLS}\yr.exe ${TOOLS}\bin\yr.exe
}

$TOOL_DEFINITIONS += @{
    Name = "yara-x"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\yr (yara-x).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command yr.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "yr"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".yar", ".yara", ".exe", ".dll", ".bin")
    ContextMenu = @(
        foreach ($extension in @(".yar", ".yara")) {
            @{
                Extension = $extension
                Name      = "YARA-X (validate and compile)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\yr.exe compile --output rules-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).yarc $args[0]')
            }
        }
    )
    Tags = @("yara", "malware-analysis", "detection", "detection-rules")
    Notes = "yara-x is a faster and more flexible version of YARA."
    Tips = "Use yr compile to validate rules and save a compiled ruleset. Use yr scan for matching."
    Usage = "yr scan rules.yar <file or dir>"
    SampleCommands = @(
        "yr.exe scan rules.yar sample.exe"
        "yr.exe scan -r rules.yar C:\case"
        "yr.exe check rules.yar"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://virustotal.github.io/yara-x/"
    Vendor = "VirusTotal"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/VirusTotal/yara-x/blob/main/LICENSE"
    PythonVersion = ""
}

# yq
$status = Get-GitHubRelease -repo "mikefarah/yq" -path "${SETUP_PATH}\yq.exe" -match "yq_windows_amd64.exe" -check "PE32"
if ($status) {
    Copy-Item "${SETUP_PATH}\yq.exe" "${TOOLS}\bin"
}

$TOOL_DEFINITIONS += @{
    Name = "yq"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\yq (is a portable command-line YAML, JSON, XML, CSV, TOML and properties processor).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command yq.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "yq"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".yaml", ".yml", ".json", ".xml", ".toml")
    ContextMenu = @(
        foreach ($extension in @(".yaml", ".yml", ".xml", ".toml")) {
            @{
                Extension = $extension
                Name      = "yq (display as JSON)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\yq.exe -o=json . $args[0]')
            }
        }
    )
    Tags = @("yaml", "data-processing", "cli")
    Notes = "yq is a portable command-line YAML, JSON, XML, CSV, TOML and properties processor."
    Tips = "jq style processing for YAML, JSON, XML, CSV and TOML. Use -o json to convert YAML to JSON and -p xml to read XML, for example exported event logs."
    Usage = "yq '.key' file.yaml"
    SampleCommands = @(
        "yq.exe `".key`" file.yaml"
        "yq.exe -o json file.yaml"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://mikefarah.gitbook.io/yq/"
    Vendor = "mikefarah"
    License = "MIT"
    LicenseUrl = "https://github.com/mikefarah/yq/blob/master/LICENSE"
    PythonVersion = ""
}

# Get x64dbg - installed during start
$status =  Get-GitHubRelease -repo "x64dbg/x64dbg" -path "${SETUP_PATH}\x64dbg.zip" -match "snapshot/snapshot" -check "Zip archive data"

$TOOL_DEFINITIONS += @{
    Name = "x64dbg"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\X64dbg (runs dfirws-install -X64dbg).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -X64dbg"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -X64Dbg"
    Verify = @(
        @{
            Type = "command"
            Name = "x64dbg"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll")
    ContextMenuSkipReason = "Runs the program."
    Tags = @("reverse-engineering", "debugging", "dynamic-analysis")
    Notes = "An open-source user mode debugger for Windows. Optimized for reverse engineering and malware analysis."
    Tips = "Install on demand. User mode debugger for x86 and x64; unpack samples by breaking on VirtualAlloc and VirtualProtect and dump the result with the Scylla plugin."
    Usage = "dfirws-install.ps1 -X64dbg"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "http://x64dbg.com"
    Vendor = "x64dbg"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/x64dbg/x64dbg/blob/development/LICENSE"
    PythonVersion = ""
}

# hayabusa
$status = Get-GitHubRelease -repo "Yamato-Security/hayabusa" -path "${SETUP_PATH}\hayabusa.zip" -match "win-x64.zip" -check "Zip archive data"
if ($status) {
    if (Test-Path "${TOOLS}\hayabusa") {
        Remove-Item "${TOOLS}\hayabusa" -Recurse -Force
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\hayabusa.zip" -o"${TOOLS}\hayabusa" | Out-Null
    Move-Item ${TOOLS}\hayabusa\hayabusa-* ${TOOLS}\hayabusa\hayabusa.exe
}

$TOOL_DEFINITIONS += @{
    Name = "hayabusa"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\hayabusa (is a sigma-based threat hunting and fast forensics timeline generator for Windows event logs).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command hayabusa.exe help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "hayabusa"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Event logs"
            Name      = "Hayabusa (recursive EVTX timeline to CSV)"
            Command   = (New-ExplorerCommand 'C:\Tools\hayabusa\hayabusa.exe dfir-timeline -w -d $args[0] -o hayabusa-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv')
        }
        @{
            Extension = ".evtx"
            Name      = "hayabusa dfir-timeline (to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\hayabusa\hayabusa.exe dfir-timeline -w -f $args[0] -o C:\Users\WDAGUtilityAccount\Desktop\readwrite\hayabusa-$(Get-Date -Format yyyyMMdd-HHmmss).csv')
        }
    )
    Tags = @("log-analysis", "event-log", "sigma", "detection", "timeline", "incident-response")
    Notes = "Hayabusa (隼) is a sigma-based threat hunting and fast forensics timeline generator for Windows event logs."
    Tips = "Sigma based EVTX hunting and timelining. Run update-rules from the network sandbox, then dfir-timeline (-t csv or json); analyse the output with takajo or Timeline Explorer."
    Usage = "hayabusa.exe dfir-timeline -d <evtx dir> -o timeline.csv"
    SampleCommands = @(
        "hayabusa.exe dfir-timeline -d evtx -w -o timeline.csv"
        "hayabusa.exe logon-summary -d evtx"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Yamato-Security/hayabusa"
    Vendor = "Yamato-Security"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/Yamato-Security/hayabusa/blob/main/LICENSE.txt"
    PythonVersion = ""
}

# takajo
$status = Get-GitHubRelease -repo "Yamato-Security/takajo" -path "${SETUP_PATH}\takajo.zip" -match "win-x64" -check "Zip archive data"
if ($status) {
    if (Test-Path "${TOOLS}\takajo") {
        Remove-Item "${TOOLS}\takajo" -Recurse -Force
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\takajo.zip" -o"${TOOLS}\takajo" | Out-Null
    Move-Item ${TOOLS}\takajo\takajo-* "${TOOLS}\takajo\takajo.exe"
}

$TOOL_DEFINITIONS += @{
    Name = "takajo"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\takajo (is a tool to analyze Windows event logs - hayabusa).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command takajo.exe -h"
            Icon     = ""
            WorkDir  = "`${TOOLS}\takajo"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\takajo\takajo.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".jsonl")
    ContextMenu = @(
        @{
            Extension = ".jsonl"
            Name      = "Takajo (analyze Hayabusa JSONL)"
            # Takajo only starts from its own folder, so the output needs a full path.
            Command   = (New-ExplorerCommand 'Push-Location C:\Tools\takajo && C:\Tools\takajo\takajo.exe automagic -t $args[0] -o C:\Users\WDAGUtilityAccount\Desktop\readwrite\takajo-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) && Pop-Location')
        }
    )
    Tags = @("log-analysis", "timeline")
    Notes = "Takajō (鷹匠) is a Hayabusa results analyzer."
    Tips = "Post processes hayabusa JSONL output: automagic runs every analyser, or use timeline-logon, timeline-suspicious-processes, list-domains and extract-vt individually. Run it from C:\Tools\takajo, otherwise it does not start."
    Usage = "cd C:\Tools\takajo; .\takajo.exe automagic -t <hayabusa jsonl> -o <output dir>"
    SampleCommands = @(
        "cd C:\Tools\takajo; .\takajo.exe automagic -t C:\case\timeline.jsonl -o C:\case\takajo"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://yamato-security.github.io/takajo/"
    Vendor = "Yamato-Security"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/Yamato-Security/takajo/blob/main/LICENSE.txt"
    PythonVersion = ""
}

# zaproxy - available for installation with dfirws-install.ps1
if (Test-ToolIncluded -ToolName "zaproxy") {
    $status = Get-GitHubRelease -repo "zaproxy/zaproxy" -path "${SETUP_PATH}\zaproxy.zip" -match "Crossplatform.zip" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "zaproxy"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\Zaproxy (runs dfirws-install -Zaproxy).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Zaproxy"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -ZAProxy"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Program Files\ZAP\zap.bat"
            Expect = "text"
        }
    )
    FileExtensions = @()
    Tags = @("web", "security-testing", "network")
    Notes = "The Zed Attack Proxy (ZAP) by Checkmarx is the world’s most widely used web app scanner. Free and open source. A community based GitHub Top 1000 project that anyone can contribute to."
    Tips = "Install on demand for web application testing and traffic interception from the network sandbox."
    Usage = "dfirws-install.ps1 -Zaproxy"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("corretto25", "online")
    Homepage = "https://www.zaproxy.org"
    Vendor = "zaproxy"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/zaproxy/zaproxy/blob/main/LICENSE"
    PythonVersion = ""
}

# edit
$status = Get-GitHubRelease -repo "microsoft/edit" -path "${SETUP_PATH}\edit.zip" -match "x86_64-windows.zip" -check "Zip archive data"
if ($status) {
    if (Test-Path "${TOOLS}\edit") {
        Remove-Item "${TOOLS}\edit" -Recurse -Force
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\edit.zip" -o"${TOOLS}" | Out-Null
    Move-Item ${TOOLS}\edit-* ${TOOLS}\edit
    Copy-Item "${TOOLS}\edit\edit.exe" "${TOOLS}\bin\edit.exe"
}

$TOOL_DEFINITIONS += @{
    Name = "edit"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\bin\edit.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("text-editor", "tui")
    Notes = "Edit is a simple text editor for Windows made by Microsoft."
    Tips = "Small terminal text editor from Microsoft for quick edits in the console when you do not want to open Notepad++."
    Usage = "edit <file>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/microsoft/edit"
    Vendor = "microsoft"
    License = "MIT"
    LicenseUrl = "https://github.com/microsoft/edit/blob/main/LICENSE"
    PythonVersion = ""
}

# https://download.sqlitebrowser.org/ - DB Browser for SQLite
$status = Get-GitHubRelease -repo "sqlitebrowser/sqlitebrowser" -path "${SETUP_PATH}\sqlitebrowser.zip" -match "win64.zip" -check "Zip archive data"
if ($status) {
    if (Test-Path -Path "${TOOLS}\DB Browser for SQLite") {
        Remove-Item -Recurse -Force "${TOOLS}\DB Browser for SQLite" | Out-Null 2>&1
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\sqlitebrowser.zip" -o"${TOOLS}\sqlitebrowser" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "DB Browser for SQLite"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\DB Browser for SQLite.lnk"
            Target   = "`${TOOLS}\sqlitebrowser\DB Browser for SQLite.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = ""
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\sqlitebrowser\DB Browser for SQLite.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db", ".sqlite", ".sqlite3")
    ContextMenu = @(
        foreach ($sqliteExtension in @(".db", ".sqlite", ".sqlite3")) {
            @{
                Extension = $sqliteExtension
                Name      = "DB Browser for SQLite (read-only)"
                Command   = "`"C:\Tools\sqlitebrowser\DB Browser for SQLite.exe`" -R `"%1`""
                Icon      = "C:\Tools\sqlitebrowser\DB Browser for SQLite.exe"
            }
        }
    )
    Tags = @("database", "sqlite", "gui")
    Notes = "DB Browser for SQLite is a high quality, visual, open source tool for creating, designing, and editing database files compatible with SQLite."
    Tips = "Browse and query SQLite databases from browsers, apps and phones. Open read-only to preserve evidence and use fqlite when you need deleted records."
    Usage = "GUI: start from the desktop shortcut and open a .sqlite or .db file."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://sqlitebrowser.org"
    Vendor = "sqlitebrowser"
    License = "MPL-2.0 or GPL-3.0-or-later"
    LicenseUrl = "https://github.com/sqlitebrowser/sqlitebrowser/blob/master/LICENSE"
    PythonVersion = ""
}

# NetExt
$status = Get-GitHubRelease -repo "rodneyviana/netext" -path "${SETUP_PATH}\netext.zip" -match "NetExt-.*.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\netext.zip" -Destination "${TOOLS}" -Target "${TOOLS}\NetExt" -MoveFrom "${TOOLS}\NetExt-*"
}

$TOOL_DEFINITIONS += @{
    Name = "NetExt"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\NetExt\x64\NetExt.dll"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dmp")
    ContextMenuSkipReason = "Extension loaded inside WinDbg."
    Tags = @("debugging", "memory-forensics", "dotnet", "plugins")
    Notes = "WinDbg extension for data mining managed heap. It also includes commands to list http request, wcf services, WIF tokens among others"
    Tips = "WinDbg extension for .NET heap analysis: !wheap, !wdo, !whttp, !wcookie and others. Load the DLL matching the bitness of the dump."
    Usage = "In WinDbg: .load C:\Tools\NetExt\x64\NetExt.dll"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "http://blogs.msdn.microsoft.com/rodneyviana"
    Vendor = "rodneyviana"
    License = "MIT"
    LicenseUrl = "https://github.com/rodneyviana/netext/blob/master/LICENSE.MD"
    PythonVersion = ""
}

# YAMAGoya
if (Test-ToolIncluded -ToolName "YAMAGoya") {
    $status = Get-GitHubRelease -repo "JPCERTCC/YAMAGoya" -path "${SETUP_PATH}\YAMAGoya.zip" -match "YAMAGoya.*.zip" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\YAMAGoya.zip" -Destination "${TOOLS}\YAMAGoya" -Target "${TOOLS}\YAMAGoya"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "YAMAGoya"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\YAMAGoya (Yet Another Memory Analyzer for malware detection and Guarding Operations with YARA and SIGMA).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command YAMAGoya.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\YAMAGoya\YAMAGoya.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".yar", ".yara")
    ContextMenuSkipReason = "Watches a running system."
    Tags = @("yara", "detection-rules")
    Notes = "Yet Another Memory Analyzer for malware detection and Guarding Operations with YARA and SIGMA"
    Tips = "Memory analyser that scans running processes with YARA and Sigma rules. Use it on the sandbox after detonation or on a live host. Excluded from the Basic profile."
    Usage = "YAMAGoya.exe --help"
    SampleCommands = @(
        "YAMAGoya.exe --help"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/JPCERTCC/YAMAGoya"
    Vendor = "JPCERTCC"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/JPCERTCC/YAMAGoya/blob/main/LICENSE.txt"
    PythonVersion = ""
}

# RpcView
$status = Get-GitHubRelease -repo "silverf0x/RpcView" -path "${SETUP_PATH}\rpcview.7z" -match "RpcView64.7z" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\rpcview.7z" -Destination "${TOOLS}" -Target "${TOOLS}\RpcView"
}

$TOOL_DEFINITIONS += @{
    Name = "RpcView"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\RpcView (is a tool to view RPC endpoints).lnk"
            Target   = "`${TOOLS}\RpcView64\RpcView.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\RpcView64\RpcView.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("network", "windows")
    Notes = "RpcView is a tool to view RPC endpoints."
    Tips = "Enumerates RPC interfaces and endpoints on the running system and decompiles interface definitions. Useful when analysing a driver or service that exposes RPC."
    Usage = "GUI: start from the desktop shortcut."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Microsoft Visual C++ 2019 Redistributable")
    Homepage = "https://github.com/silverf0x/RpcView"
    Vendor = "Silverf0x"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/silverf0x/RpcView/blob/master/LICENSE"
    PythonVersion = ""
}

# go-size-analyzer
$status = Get-GitHubRelease -repo "Zxilly/go-size-analyzer" -path "${SETUP_PATH}\go-size-analyzer.zip" -match "go-size-analyzer_.*_windows_amd64.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\go-size-analyzer.zip" -o"${TOOLS}\bin\" | Out-Null
    Remove-Item "${TOOLS}\bin\LICENSE" -Force -ErrorAction SilentlyContinue
    Remove-Item "${TOOLS}\bin\README.md" -Force -ErrorAction SilentlyContinue
    Remove-Item "${TOOLS}\bin\README_zh_CN.md" -Force -ErrorAction SilentlyContinue
}

$TOOL_DEFINITIONS += @{
    Name = "go-size-analyzer"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\gsa (is a tool to analyze the size of Go binaries).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command gsa.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "gsa"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll")) {
            @{
                Extension = $extension
                Group     = "Code and behavior"
                Name      = "go-size-analyzer (packages)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\gsa.exe $args[0]')
            }
        }
    )
    Tags = @("golang", "binary-analysis")
    Notes = "go-size-analyzer (gsa) is a tool to analyze the size of Go binaries."
    Tips = "Shows which packages make up a Go binary. Use --web for an interactive treemap to spot third party libraries a malware sample embeds."
    Usage = "gsa <go binary>"
    SampleCommands = @(
        "gsa.exe sample.exe"
        "gsa.exe -f json -o sizes.json sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Zxilly/go-size-analyzer"
    Vendor = "Zxilly"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/Zxilly/go-size-analyzer/blob/master/LICENSE"
    PythonVersion = ""
}

# ILSpy
$status = Get-GitHubRelease -repo "icsharpcode/ILSpy" -path "${SETUP_PATH}\ilspy.zip" -match "ILSpy_selfcontained_.*x64.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\ilspy.zip" -Destination "${TOOLS}\ILSpy" -Target "${TOOLS}\ILSpy"
}

$TOOL_DEFINITIONS += @{
    Name = "ILSpy"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\ILSpy (is a .NET assembly browser and decompiler).lnk"
            Target   = "`${TOOLS}\ILSpy\ILSpy.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\ILSpy\ILSpy.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".scr", ".com")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".scr", ".com")) {
            @{
                Extension = $extension
                Group     = "Code and behavior"
                Name      = "ILSpy (.NET)"
                Command   = "`"C:\Tools\ILSpy\ILSpy.exe`" `"%1`""
                Icon      = "C:\Tools\ILSpy\ILSpy.exe"
            }
        }
    )
    Tags = @("dotnet", "decompiler", "reverse-engineering")
    Notes = "ILSpy is a .NET assembly browser and decompiler."
    Tips = ".NET decompiler with IL view, search and project export. Use it alongside dnSpy when one produces better output for obfuscated code."
    Usage = "GUI: start from the desktop shortcut and open a .NET assembly."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/icsharpcode/ILSpy"
    Vendor = "ICSharpCode"
    License = "MIT"
    LicenseUrl = "https://github.com/icsharpcode/ILSpy/blob/master/LICENSE"
    PythonVersion = ""
}

# carina-studio/ULogViewer
$status = Get-GitHubRelease -repo "carina-studio/ULogViewer" -path "${SETUP_PATH}\ULogViewer.zip" -match "ULogViewer-[0-9.]*-win-x64.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\ULogViewer.zip" -Destination "${TOOLS}\ULogViewer" -Target "${TOOLS}\ULogViewer"
}

$TOOL_DEFINITIONS += @{
    Name = "ULogViewer"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\ULogViewer (is a log viewer for ULog files).lnk"
            Target   = "`${TOOLS}\ULogViewer\ULogViewer.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\ULogViewer\ULogViewer.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".log", ".txt")
    ContextMenuSkipReason = "The log profile is chosen in the program."
    Tags = @("log-analysis", "viewer")
    Notes = "ULogViewer displays and filters logs using a selected log profile."
    Tips = "Views and filters many log types (Windows event logs, Android logcat, iOS logs via libimobiledevice, Azure, Apache) with built in profiles. Add a custom profile for new formats."
    Usage = "GUI: start from the desktop shortcut and choose a log profile."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/carina-studio/ULogViewer"
    Vendor = "Carina Studio"
    License = "MIT"
    LicenseUrl = "https://github.com/carina-studio/ULogViewer/blob/master/LICENSE"
    PythonVersion = ""
}

# lucasg/Dependencies
$status = Get-GitHubRelease -repo "lucasg/Dependencies" -path "${SETUP_PATH}\Dependencies.zip" -match "_x64_Release.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\Dependencies.zip" -Destination "${TOOLS}\Dependencies" -Target "${TOOLS}\Dependencies"
}

$TOOL_DEFINITIONS += @{
    Name = "Dependencies"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Dependencies GUI(is a tool to view dependencies of Windows binaries).lnk"
            Target   = "`${TOOLS}\Dependencies\DependenciesGui.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Dependencies (command-line).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${TOOLS}\Dependencies\Dependencies.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\Dependencies\Dependencies.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".scr", ".ocx", ".cpl", ".com")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".scr", ".ocx", ".cpl", ".com")) {
            @{
                Extension = $extension
                Group     = "Details"
                Name      = "Dependencies (import viewer)"
                Command   = '"C:\Tools\Dependencies\DependenciesGui.exe" "%1"'
            }
        }
    )
    Tags = @("pe-analysis", "binary-analysis", "windows", "gui")
    Notes = "Dependencies is a tool to view dependencies of Windows binaries."
    Tips = "Modern Dependency Walker replacement showing DLL imports, API sets and delay loads. Use -chain from the command line to list the full dependency tree and spot missing or hijackable DLLs."
    Usage = "DependenciesGui.exe <file> or Dependencies.exe -imports <file>"
    SampleCommands = @(
        "C:\Tools\Dependencies\Dependencies.exe -imports sample.exe"
        "C:\Tools\Dependencies\Dependencies.exe -json -modules sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/lucasg/Dependencies"
    Vendor = "Lucas Gabriel"
    License = "MIT"
    LicenseUrl = "https://github.com/lucasg/Dependencies/blob/master/LICENSE"
    PythonVersion = ""
}

#
# Obsidian plugins
#

# Obsidian plugins - all gated on Obsidian inclusion
if (Test-ToolIncluded -ToolName "Obsidian") {
    # obsidian-dataview
    $status = Get-GitHubRelease -repo "blacksmithgu/obsidian-dataview" -path "${SETUP_PATH}\obsidian-plugins\obsidian-dataview\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "blacksmithgu/obsidian-dataview" -path "${SETUP_PATH}\obsidian-plugins\obsidian-dataview\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "blacksmithgu/obsidian-dataview" -path "${SETUP_PATH}\obsidian-plugins\obsidian-dataview\styles.css" -match "styles.css" -check "ASCII text"

    # obsidian-kanban
    $status = Get-GitHubRelease -repo "mgmeyers/obsidian-kanban" -path "${SETUP_PATH}\obsidian-plugins\obsidian-kanban\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "mgmeyers/obsidian-kanban" -path "${SETUP_PATH}\obsidian-plugins\obsidian-kanban\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "mgmeyers/obsidian-kanban" -path "${SETUP_PATH}\obsidian-plugins\obsidian-kanban\styles.css" -match "styles.css" -check "ASCII text"

    # quickadd
    $status = Get-GitHubRelease -repo "chhoumann/quickadd" -path "${SETUP_PATH}\obsidian-plugins\quickadd\main.js" -match "main.js"
    $status = Get-GitHubRelease -repo "chhoumann/quickadd" -path "${SETUP_PATH}\obsidian-plugins\quickadd\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "chhoumann/quickadd" -path "${SETUP_PATH}\obsidian-plugins\quickadd\styles.css" -match "styles.css" -check "ASCII text"

    # obsidian-calendar-plugin
    $status = Get-GitHubRelease -repo "liamcain/obsidian-calendar-plugin" -path "${SETUP_PATH}\obsidian-plugins\obsidian-calendar-plugin\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "liamcain/obsidian-calendar-plugin" -path "${SETUP_PATH}\obsidian-plugins\obsidian-calendar-plugin\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "liamcain/obsidian-calendar-plugin" -path "${SETUP_PATH}\obsidian-plugins\obsidian-calendar-plugin\styles.css" -match "styles.css" -check "ASCII text"

    # notebook-navigator
    $status = Get-GitHubRelease -repo "johansan/notebook-navigator" -path "${SETUP_PATH}\obsidian-plugins\notebook-navigator\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "johansan/notebook-navigator" -path "${SETUP_PATH}\obsidian-plugins\notebook-navigator\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "johansan/notebook-navigator" -path "${SETUP_PATH}\obsidian-plugins\notebook-navigator\styles.css" -match "styles.css" -check "ASCII text"

    # Templater
    $status = Get-GitHubRelease -repo "SilentVoid13/Templater" -path "${SETUP_PATH}\obsidian-plugins\Templater\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "SilentVoid13/Templater" -path "${SETUP_PATH}\obsidian-plugins\Templater\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "SilentVoid13/Templater" -path "${SETUP_PATH}\obsidian-plugins\Templater\styles.css" -match "styles.css" -check "ASCII text"

    # obsidian-tasks
    $status = Get-GitHubRelease -repo "obsidian-tasks-group/obsidian-tasks" -path "${SETUP_PATH}\obsidian-plugins\obsidian-tasks\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "obsidian-tasks-group/obsidian-tasks" -path "${SETUP_PATH}\obsidian-plugins\obsidian-tasks\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "obsidian-tasks-group/obsidian-tasks" -path "${SETUP_PATH}\obsidian-plugins\obsidian-tasks\styles.css" -match "styles.css" -check "ASCII text"

    # obsidian-excalidraw-plugin
    $status = Get-GitHubRelease -repo "zsviczian/obsidian-excalidraw-plugin" -path "${SETUP_PATH}\obsidian-plugins\obsidian-excalidraw-plugin\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "zsviczian/obsidian-excalidraw-plugin" -path "${SETUP_PATH}\obsidian-plugins\obsidian-excalidraw-plugin\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "zsviczian/obsidian-excalidraw-plugin" -path "${SETUP_PATH}\obsidian-plugins\obsidian-excalidraw-plugin\styles.css" -match "styles.css" -check "text"

    # admonitions
    $status = Get-GitHubRelease -repo "javalent/admonitions" -path "${SETUP_PATH}\obsidian-plugins\admonitions\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "javalent/admonitions" -path "${SETUP_PATH}\obsidian-plugins\admonitions\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "javalent/admonitions" -path "${SETUP_PATH}\obsidian-plugins\admonitions\styles.css" -match "styles.css" -check "ASCII text"

    # obsidian-timeline
    $status = Get-GitHubRelease -repo "George-debug/obsidian-timeline" -path "${SETUP_PATH}\obsidian-plugins\obsidian-timeline\main.js" -match "main.js" -check "JavaScript source"
    $status = Get-GitHubRelease -repo "George-debug/obsidian-timeline" -path "${SETUP_PATH}\obsidian-plugins\obsidian-timeline\manifest.json" -match "manifest.json" -check "JSON text data"
    $status = Get-GitHubRelease -repo "George-debug/obsidian-timeline" -path "${SETUP_PATH}\obsidian-plugins\obsidian-timeline\styles.css" -match "styles.css" -check "ASCII text"
}


$TOOL_DEFINITIONS += @{
    Name = "obsidian-dataview"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "data-processing", "plugins")
    Notes = "Obsidian dataview plugin."
    Tips = "Query notes like a database with dataview code blocks. Useful for IOC tables and task overviews in case vaults."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://blacksmithgu.github.io/obsidian-dataview/"
    Vendor = "blacksmithgu"
    License = "MIT"
    LicenseUrl = "https://github.com/blacksmithgu/obsidian-dataview/blob/master/LICENSE.txt"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "obsidian-kanban"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "plugins")
    Notes = "Obsidian Kanban plugin."
    Tips = "Kanban boards from Markdown lists for tracking investigation tasks."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://publish.obsidian.md/kanban/"
    Vendor = "community-archive"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/community-archive/obsidian-kanban/blob/main/LICENSE.md"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "quickadd"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "automation", "plugins")
    Notes = "Obsidian quickadd plugin."
    Tips = "Templates and macros for adding notes quickly, for example a new IOC or timeline entry."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://quickadd.obsidian.guide"
    Vendor = "chhoumann"
    License = "MIT"
    LicenseUrl = "https://github.com/chhoumann/quickadd/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "obsidian-calendar-plugin"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "plugins")
    Notes = "Obsidian calendar plugin."
    Tips = "Calendar view for daily notes; pair it with daily case logs."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/liamcain/obsidian-calendar-plugin"
    Vendor = "liamcain"
    License = "MIT"
    LicenseUrl = "https://github.com/liamcain/obsidian-calendar-plugin/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "notebook-navigator"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "plugins")
    Notes = "Obsidian plugin that replaces the file list with a two-pane view of folders, tags and notes with previews."
    Tips = "Makes large case vaults easier to browse. Pin the current case folder and use tags for hosts, users and indicators."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = ""
    Homepage = "https://github.com/johansan/notebook-navigator"
    Vendor = "johansan"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/johansan/notebook-navigator/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "Templater"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "automation", "plugins")
    Notes = "Obsidian templater plugin."
    Tips = "Advanced templates with variables and scripts for case and report notes."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://silentvoid13.github.io/Templater"
    Vendor = "SilentVoid13"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/SilentVoid13/Templater/blob/master/LICENSE.TXT"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "obsidian-tasks"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "plugins")
    Notes = "Obsidian tasks plugin."
    Tips = "Track tasks across notes with due dates and queries."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://publish.obsidian.md/tasks/"
    Vendor = "obsidian-tasks-group"
    License = "MIT"
    LicenseUrl = "https://github.com/obsidian-tasks-group/obsidian-tasks/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "obsidian-excalidraw-plugin"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "plugins")
    Notes = "Obsidian Excalidraw plugin."
    Tips = "Draw diagrams such as attack paths and network maps inside Obsidian."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/zsviczian/obsidian-excalidraw-plugin"
    Vendor = "zsviczian"
    License = "AGPL-3.0"
    LicenseUrl = "https://github.com/zsviczian/obsidian-excalidraw-plugin/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "admonitions"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "plugins")
    Notes = "Obsidian admonitions plugin."
    Tips = "Callout blocks for warnings and notes in reports."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/ebullient/obsidian-admonition"
    Vendor = "ebullient"
    License = "MIT"
    LicenseUrl = "https://github.com/ebullient/obsidian-admonition/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "obsidian-timeline"
    Category = "Editors"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("markdown", "timeline", "plugins")
    Notes = "Obsidian timeline plugin."
    Tips = "Renders timelines from notes; useful for incident timelines in the vault."
    Usage = "Install from the Tools folder in Obsidian (Settings -> Community plugins)."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/George-debug/obsidian-timeline"
    Vendor = "George-debug"
    License = "MIT"
    LicenseUrl = "https://github.com/George-debug/obsidian-timeline/blob/master/LICENSE"
    PythonVersion = ""
}

# hacksguard - TUI malware triage for PE/ELF/Mach-O with YARA and risk scoring
$status = Get-GitHubRelease -repo "Rhacknarok/hacksguard" -path "${SETUP_PATH}\hacksguard.exe" -match "x86_64-pc-windows-gnu-hacksguard.exe" -check "PE32"
if ($status) {
    Copy-Item ${SETUP_PATH}\hacksguard.exe ${TOOLS}\bin\hacksguard.exe
}

$TOOL_DEFINITIONS += @{
    Name = "hacksguard"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\hacksguard (TUI malware triage - PE, ELF and Mach-O parsing, YARA scanning and risk scoring).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command hacksguard --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "hacksguard.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".sys", ".elf", ".so", ".dylib")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".sys", ".elf", ".so", ".dylib")) {
            @{
                Extension = $extension
                Group     = "Open in"
                Name      = "hacksguard (overview in terminal)"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\hacksguard.exe $args[0]')
            }
        }
    )
    Tags = @("pe-analysis", "yara", "triage", "static-analysis", "malware-analysis")
    Notes = "hacksguard is a fast, multi-threaded terminal UI for static malware triage. It parses PE, ELF and Mach-O headers and sections, calculates entropy, imphash and Rich header data, extracts strings and Authenticode certificates, runs YARA rules and combines it all into a heuristic risk score."
    Tips = "Run it in Windows Terminal for the best TUI rendering. Use --json <file> for headless output that can be fed to other tools or a SIEM. Point --yara at the signature-base or your own rule directory to add signature matches to the score."
    Usage = "hacksguard sample.exe"
    SampleCommands = @(
        "hacksguard sample.exe",
        "hacksguard --json report.json sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Rhacknarok/hacksguard"
    Vendor = "Rhacknarok"
    License = "MIT License"
    LicenseUrl = "https://github.com/Rhacknarok/hacksguard/blob/main/LICENSE.md"
    PythonVersion = ""
}

# forensic-webhistory - cross-browser history extractor (Chromium, Firefox, IE/Edge ESE)
$status = Get-GitHubRelease -repo "acquiredsecurity/forensic-webhistory" -path "${SETUP_PATH}\forensic-webhistory.zip" -match "forensic-webhistory-windows-x86_64.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\forensic-webhistory.zip" -o"${TOOLS}\bin" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "forensic-webhistory"
    Category = "Files and apps\Browser"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\forensic-webhistory (extract history, downloads, cookies and more from Chrome, Edge, Firefox, Brave, Opera, Vivaldi and IE).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command forensic-webhistory --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "forensic-webhistory.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".sqlite", ".dat")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Browser artifacts"
            Name      = "Browser history (scan triage folder)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\forensic-webhistory.exe scan -d $args[0] -o (New-Item -ItemType Directory -Path history-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName')
        }
    )
    Tags = @("browser-forensics", "forensics", "data-extraction")
    Notes = "forensic-webhistory is a Rust command line tool that extracts browser artifacts (history, downloads, keyword searches, cookies, autofill, bookmarks, login metadata and extensions) from Chromium based browsers, Firefox, Safari and IE/Edge Legacy ESE databases, and can carve deleted history from freelist pages and WAL files."
    Tips = "Point the scan subcommand at a KAPE or Velociraptor triage folder and it finds every browser profile by itself; output is one CSV per browser, artifact and profile. Use extract for a single History or places.sqlite file and carve to recover deleted rows. Run without arguments for an interactive menu."
    Usage = "forensic-webhistory scan -d <triage folder> -o <output folder>"
    SampleCommands = @(
        "forensic-webhistory scan -d C:\Users\WDAGUtilityAccount\Desktop\readwrite\triage -o C:\Users\WDAGUtilityAccount\Desktop\readwrite\webhistory",
        "forensic-webhistory extract -i History -o history.csv --browser chrome",
        "forensic-webhistory carve -i History -o carved.csv"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/acquiredsecurity/forensic-webhistory"
    Vendor = "acquiredsecurity"
    License = "MIT License"
    LicenseUrl = "https://github.com/acquiredsecurity/forensic-webhistory/blob/main/README.md"
    PythonVersion = ""
}

# juntei - Windows forensic artifact parser from Yamato Security
$status = Get-GitHubRelease -repo "Yamato-Security/juntei" -path "${SETUP_PATH}\juntei.zip" -match "win-x64.zip" -check "Zip archive data"
if ($status) {
    if (Test-Path "${SETUP_PATH}\juntei_extract") {
        Remove-Item "${SETUP_PATH}\juntei_extract" -Recurse -Force
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\juntei.zip" -o"${SETUP_PATH}\juntei_extract" | Out-Null
    $juntei_exe = Get-ChildItem "${SETUP_PATH}\juntei_extract" -Filter "juntei*.exe" | Select-Object -First 1
    if ($juntei_exe) {
        Copy-Item $juntei_exe.FullName "${TOOLS}\bin\juntei.exe" -Force
    }
    Remove-Item "${SETUP_PATH}\juntei_extract" -Recurse -Force
}

$TOOL_DEFINITIONS += @{
    Name = "juntei"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\juntei (Windows forensic artifact parser from Yamato Security).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command juntei.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "juntei.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("forensics", "artifact-extraction", "parsing", "timeline", "triage", "windows")
    Notes = "Juntei is a Windows forensic artifact parser from Yamato Security, a sibling of Hayabusa for artifacts that are not event logs. It supports 42 artifacts (registry, Prefetch, SRUM, MFT and more) and has an auto-parse mode and a persistence hunter. The project is new (first commits in October 2026)."
    Tips = "Run auto-parse on a collection to parse every supported artifact in parallel. The parsers use temporary file copies on the output filesystem, so write the output to Desktop\readwrite with enough free space. Overlaps with the Zimmerman tools and dfir-toolkit, which makes it useful for cross-checking results."
    Usage = "juntei.exe auto-parse -d <evidence dir> -o <output dir>"
    SampleCommands = @(
        "juntei.exe auto-parse -d <evidence dir> -o <output dir>",
        "juntei.exe parse-file prefetch -d <evidence dir> -o prefetch.csv",
        "juntei.exe persistence-hunter --help"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Yamato-Security/juntei"
    Vendor = "Yamato-Security"
    License = "RPL-1.5"
    LicenseUrl = "https://github.com/Yamato-Security/juntei/blob/main/LICENSE"
    PythonVersion = ""
}

# usbhawk - USB forensics for threat hunting and incident response
$status = Get-GitHubRelease -repo "aakashraman/usbhawk" -path "${SETUP_PATH}\usbhawk.zip" -match "windows-x64.zip" -check "Zip archive data"
if ($status) {
    if (Test-Path "${TOOLS}\usbhawk") {
        Remove-Item "${TOOLS}\usbhawk" -Recurse -Force
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\usbhawk.zip" -o"${TOOLS}\usbhawk" | Out-Null
    # The zip contains one folder (usbhawk-<version>-windows-x64); move its content up one level.
    $usbhawk_dir = Get-ChildItem "${TOOLS}\usbhawk" -Directory | Select-Object -First 1
    if ($usbhawk_dir) {
        Move-Item "$($usbhawk_dir.FullName)\*" "${TOOLS}\usbhawk" -Force
        Remove-Item $usbhawk_dir.FullName -Recurse -Force
    }
}

$TOOL_DEFINITIONS += @{
    Name = "usbhawk"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\usbhawk (USB forensics for threat hunting and incident response).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${TOOLS}\usbhawk\usbhawk.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\usbhawk\usbhawk.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("forensics", "artifact-extraction", "detection-rules", "sigma", "incident-response", "windows")
    Notes = "USBHawk analyses a Windows triage collection (KAPE, Velociraptor, a mounted image or a live machine) for USB activity. It scores sessions that look like data exfiltration, detects wiped USB evidence, generates detection rules (Sigma, Elastic, Microsoft Sentinel) and builds a device graph across hosts. The project is new (first commits in November 2026)."
    Tips = "Run it from C:\Tools\usbhawk, where the demo evidence is in the examples folder. Use --triage <folder> to point it at a collection; evidence is recognised by file name. The release ships SHA256SUMS.txt for the download."
    Usage = "usbhawk.exe tamper --triage <triage folder>"
    SampleCommands = @(
        "usbhawk.exe detections run --events examples\detections\insider_timeline.jsonl",
        "usbhawk.exe tamper --triage examples\tamper\wiped-host",
        "usbhawk.exe graph --runs examples\graph\fleet"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/aakashraman/usbhawk"
    Vendor = "aakashraman"
    License = "MIT"
    LicenseUrl = "https://github.com/aakashraman/usbhawk/blob/main/LICENSE"
    PythonVersion = ""
}

# PQSee - post-quantum cryptography in TLS, SSH and DNSSEC traffic
$status = Get-GitHubRelease -repo "ncsa/pqsee" -path "${SETUP_PATH}\pqsee.exe" -match "Windows-x86_64\.exe$" -check "PE32"
if ($status) {
    Copy-Item "${SETUP_PATH}\pqsee.exe" "${TOOLS}\bin\" -Force
}

$TOOL_DEFINITIONS += @{
    Name = "PQSee"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\pqsee (post-quantum cryptography in TLS and SSH).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pqsee.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\bin\pqsee.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenu = @(
        @{
            Extension = ".pcap"
            Name      = "PQSee (post-quantum crypto, CSV to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\pqsee.exe analyze $args[0] pqsee-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) --summary')
        },
        @{
            Extension = ".pcapng"
            Name      = "PQSee (post-quantum crypto, CSV to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\pqsee.exe analyze $args[0] pqsee-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) --summary')
        }
    )
    Tags = @("network-analysis", "pcap", "cryptography", "protocol-analysis")
    Notes = "PQSee from NCSA measures post-quantum cryptography (PQC) in network traffic. It finds PQC and hybrid key exchanges and algorithms in TLS, QUIC and SSH (and DNSSEC with --extended) in packet captures, Zeek logs or live traffic, and reports which algorithms appear and how often, using a catalog of about 300 PQC identifiers. Useful for a cryptographic inventory of a capture or to see what a client or server negotiates. The project is new (first releases in December 2026)."
    Tips = "pqsee.exe analyze takes a .pcap or .pcapng file, a folder of captures, a folder of Zeek JSON logs (ssl.log, x509.log, ssh.log) or a Zeek archive, and writes CSV reports to the output folder. Add --summary for a console summary and --extended for client offers, TLS 1.2 signatures, QUIC and DNSSEC. Replay a capture in the dashboard with --live --tui (press q to quit). pqsee.exe capture writes Zeek-style ssl, ssh and x509 logs from captures. Live capture (-i auto) needs an Administrator terminal and is not useful in the offline sandbox."
    Usage = "pqsee.exe analyze <capture.pcap or Zeek log folder> <output folder> --summary"
    SampleCommands = @(
        "pqsee.exe analyze capture.pcap pqsee-results --summary",
        "pqsee.exe analyze capture.pcap --live --tui --extended",
        "pqsee.exe analyze <zeek-log-dir> adoption-report --summary",
        "pqsee.exe capture capture.pcap --output zeek-logs"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://pqsee.com"
    Vendor = "NCSA"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/ncsa/pqsee/blob/main/src/pqsee-rs/LICENSE"
    PythonVersion = ""
}

# OneDriveExplorer
if (Test-ToolIncluded -ToolName "OneDriveExplorer") {
    $odeArchive = "$SETUP_PATH\ODE.zip"
    $odeTarget = "$TOOLS\OneDriveExplorer"
    $status = Get-GitHubRelease -repo "Beercow/OneDriveExplorer" -path $odeArchive -match "/ODE\.zip$" -version "v2026.12.08" -check "Zip archive data"
    if ((Test-Path -LiteralPath $odeArchive) -and ($status -or
        -not (Test-Path -LiteralPath "$odeTarget\OneDriveExplorer.exe") -or
        -not (Test-Path -LiteralPath "$odeTarget\OneDriveExplorer_GUI.exe"))) {
        Clear-Tmp "OneDriveExplorer"
        $odeStage = ".\tmp\OneDriveExplorer"
        Install-ToolFromArchive -Archive $odeArchive -Destination $odeStage
        $odeGui = @(Get-ChildItem -LiteralPath $odeStage -Recurse -File -Filter "OneDriveExplorer_GUI.exe" -ErrorAction SilentlyContinue)
        if ($odeGui.Count -eq 1 -and (Test-Path -LiteralPath (Join-Path $odeGui[0].DirectoryName "OneDriveExplorer.exe") -PathType Leaf)) {
            if (Test-Path -LiteralPath $odeTarget) {
                Remove-Item -LiteralPath $odeTarget -Recurse -Force -ErrorAction Stop
            }
            Move-Item -LiteralPath $odeGui[0].DirectoryName -Destination $odeTarget -ErrorAction Stop
        } else {
            Write-DateLog "ERROR: ODE.zip did not contain both OneDriveExplorer executables in one directory."
        }
        Clear-Tmp "OneDriveExplorer"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "OneDriveExplorer"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\OneDriveExplorer.lnk"
            Target   = "`${TOOLS}\OneDriveExplorer\OneDriveExplorer_GUI.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\OneDriveExplorer (CLI).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command C:\Tools\OneDriveExplorer\OneDriveExplorer.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{ Type = "command"; Name = "C:\Tools\OneDriveExplorer\OneDriveExplorer.exe"; Expect = "PE32" }
        @{ Type = "command"; Name = "C:\Tools\OneDriveExplorer\OneDriveExplorer_GUI.exe"; Expect = "PE32" }
    )
    FileExtensions = @(".db")
    ContextMenuSkipReason = "Only OneDrive sync databases are accepted, and the .db extension cannot identify them."
    Tags = @("forensics", "artifact-extraction")
    Notes = "Reconstructs the OneDrive folder tree from local sync artifacts."
    Tips = "Import a collected SyncEngineDatabase.db in the GUI or use --SYNC_ENGINE in the CLI. Export to a writable case folder."
    Usage = "OneDriveExplorer.exe --SYNC_ENGINE <SyncEngineDatabase.db> --csv --json --output-dir <case folder>"
    SampleCommands = @(
        "OneDriveExplorer.exe --SYNC_ENGINE SyncEngineDatabase.db --csv --output-dir output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/Beercow/OneDriveExplorer"
    Vendor = "Beercow"
    License = "MIT"
    LicenseUrl = "https://github.com/Beercow/OneDriveExplorer/blob/v2026.12.08/LICENSE"
    PythonVersion = ""
}

# QELP
if (Test-ToolIncluded -ToolName "QELP") {
    $qelpBinary = "$SETUP_PATH\QELP.exe"
    $qelpTarget = "$TOOLS\bin\QELP.exe"
    $status = Get-GitHubRelease -repo "strozfriedberg/QELP" -path $qelpBinary -match "/QELP\.exe$" -version "v1.0.3" -check "PE32"
    if ((Test-Path -LiteralPath $qelpBinary) -and ($status -or -not (Test-Path -LiteralPath $qelpTarget))) {
        Copy-Item -LiteralPath $qelpBinary -Destination $qelpTarget -Force -ErrorAction Stop
    }
}

$TOOL_DEFINITIONS += @{
    Name = "QELP"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\QELP (ESXi Log Parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command C:\Tools\bin\QELP.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{ Type = "command"; Name = "C:\Tools\bin\QELP.exe"; Expect = "PE32" }
    )
    FileExtensions = @(".zip", ".tar", ".gz", ".tgz")
    ContextMenuSkipReason = "QELP takes a directory of ESXi support bundles, and these extensions also match unrelated archives."
    Tags = @("forensics", "log-analysis")
    Notes = "Extracts collected VMware ESXi logs and produces per-log CSVs and a timeline."
    Tips = "Give it a directory of collected ESXi bundles and a separate writable output directory. Set -l to put the run log in the case directory."
    Usage = "QELP.exe <input folder> <output folder> -l <log file>"
    SampleCommands = @(
        "QELP.exe input output"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/strozfriedberg/QELP"
    Vendor = "Stroz Friedberg"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/strozfriedberg/QELP/blob/v1.0.3/LICENSE.txt"
    PythonVersion = ""
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "release"
