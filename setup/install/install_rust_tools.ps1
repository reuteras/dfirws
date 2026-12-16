# Set default encoding to UTF8
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

. "C:\Users\WDAGUtilityAccount\Documents\tools\wscommon.ps1"
. "C:\Users\WDAGUtilityAccount\Documents\tools\shared.ps1"

$TOOL_DEFINITIONS = @()

Write-Output "Install Rust tools in Sandbox."

if (! (Test-Path "${WSDFIR_TEMP}")) {
    New-Item -ItemType Directory -Force -Path "${WSDFIR_TEMP}" | Out-Null
}
if (!(Test-Path "C:\cargo\autocomplete")) {
    New-Item -ItemType Directory -Force -Path "C:\cargo\autocomplete" | Out-Null
}

Write-Output "Get-Content C:\log\rust.txt -Wait" | Out-File -FilePath "C:\Progress.ps1" -Encoding "ascii"
Write-Output "PowerShell.exe -ExecutionPolicy Bypass -File C:\Progress.ps1" | Out-File -FilePath "$HOME\Desktop\Progress.cmd" -Encoding "ascii"

Write-DateLog "Install Git (in the background)." >> "C:\log\rust.txt"
Install-Git >> "C:\log\rust.txt"
Write-DateLog "Install Rust." >> "C:\log\rust.txt"
Install-Rust >> "C:\log\rust.txt"

$env:CC  = "C:\Tools\msys64\ucrt64\bin\gcc.exe"
$env:CXX = "C:\Tools\msys64\ucrt64\bin\g++.exe"
$env:AR  = "C:\Tools\msys64\ucrt64\bin\ar.exe"

# Set PATH to include Rust and Git
$env:PATH="${RUST_DIR}\bin;${env:ProgramFiles}\Git\bin;${env:ProgramFiles}\Git\usr\bin;${env:PATH};"
$env:Path = "C:\Tools\msys64\ucrt64\bin;C:\Tools\msys64\usr\bin;$env:Path"
$env:PATH="${env:PATH};C:\cargo\bin;" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Install Rust tools
Write-Output "Rust: Install dfir-toolkit in sandbox."
Write-DateLog "Rust: Install dfir-toolkit in sandbox." >> "C:\log\rust.txt"
cargo install --root "C:\cargo" "dfir-toolkit" 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"
Save-CargoToolMetadata -Package "dfir-toolkit" 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"

(Get-ChildItem "C:\cargo\bin").Name | ForEach-Object { & "$_" --autocomplete powershell > "C:\cargo\autocomplete\$_.ps1"} 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"

Write-Output "Rust: Install usnjrnl in sandbox."
Write-DateLog "Rust: Install usnjrnl in sandbox." >> "C:\log\rust.txt"
cargo install --root "C:\cargo" usnjrnl 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"
Save-CargoToolMetadata -Package "usnjrnl" 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"

Write-Output "Rust: Install CuTE-tui in sandbox."
Write-DateLog "Rust: Install CuTE-tui in sandbox." >> "C:\log\rust.txt"
cargo install --root "C:\cargo" CuTE-tui 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"
Save-CargoToolMetadata -Package "CuTE-tui" 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"

Write-Output "Rust: Install SSHniff in sandbox."
Write-DateLog "Rust: Install SSHniff in sandbox." >> "C:\log\rust.txt"
Set-Location "C:\tmp"
git clone https://github.com/CrzPhil/SSHniff.git 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"
Set-Location "C:\tmp\SSHniff\sshniff"
cargo build --release 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"
Copy-Item ".\target\release\sshniff.exe" "C:\cargo\bin\sshniff.exe"
# Built from git, not crates.io - record the commit hash as the version.
$SSHNIFF_COMMIT = (git -C "C:\tmp\SSHniff" rev-parse --short HEAD 2>$null | Out-String).Trim()
if ($SSHNIFF_COMMIT) {
    Save-CargoToolMetadata -Package "SSHniff" -Version $SSHNIFF_COMMIT 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"
}

if ($SUPPLY_CHAIN_SECURITY_AUDIT) {
    Write-Output "Rust: Install cargo-audit."
    Write-DateLog "Rust: Install cargo-audit." >> "C:\log\rust.txt"
    cargo install --root "C:\cargo" cargo-audit 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"
    Save-CargoToolMetadata -Package "cargo-audit" 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"

    Write-DateLog "Rust: cargo audit on installed binaries." >> "C:\log\rust.txt"
    Get-ChildItem "C:\cargo\bin\*.exe" | Where-Object { $_.Name -notin @("cargo-audit.exe") } | ForEach-Object {
        Write-DateLog "cargo audit bin: $($_.Name)" >> "C:\log\rust.txt"
        cargo audit bin $_.FullName 2>&1 | ForEach-Object { "$_" } >> "C:\log\rust.txt"
    }
} else {
    Write-DateLog "Rust: Supply chain security audit disabled - skipping cargo-audit." >> "C:\log\rust.txt"
}

Write-DateLog "Rust: Done installing Rust based tools in sandbox." >> "C:\log\rust.txt"

$TOOL_DEFINITIONS += @{
    Name = "dfir-toolkit"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\cleanhive (merges logfiles into a hive file - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command cleanhive.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\evtvenv x2bodyfile (creates bodyfile from Windows evtx files - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command evtx2bodyfile.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\evtxanalyze (crate provide functions to analyze evtx files - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command evtxanalyze.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\evtxcat (Display one or more events from an evtx file - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command evtxcat.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\evtxls (Display one or more events from an evtx file - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command evtxls.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\evtxscan (Find time skews in an evtx file - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command evtxscan.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\ipgrep (search for IP addresses in text files - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ipgrep.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\pf2bodyfile.exe (creates bodyfile from Windows Prefetch files - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pf2bodyfile.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\mactime2 (replacement for mactime - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mactime2.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\lnk2bodyfile (Parse Windows LNK files and create bodyfile output - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command lnk2bodyfile.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Registry\pol_export (Exporter for Windows Registry Policy Files - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pol_export.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Registry\regdump (parses registry hive files and prints a bodyfile - dfir-toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command regdump.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Rust"
    Verify = @(
        @{
            Type = "command"
            Name = "cleanhive"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "mft2bodyfile"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "evtx2bodyfile"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "evtxanalyze"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "evtxcat"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "evtxls"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "evtxscan"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "hivescan"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ipgrep"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "lnk2bodyfile"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "mactime2"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "pf2bodyfile"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "pol_export"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "regdump"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ts2date"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "zip2bodyfile"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx", ".reg", ".dat", ".lnk", ".pf", ".mft", ".zip")
    ContextMenu = @(
        @{
            Extension = ".pf"
            Name      = "pf2bodyfile (timeline to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\cargo\bin\pf2bodyfile.exe $args[0] > pf-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).bodyfile')
        }
        @{
            Extension = ".lnk"
            Name      = "lnk2bodyfile (timeline to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\cargo\bin\lnk2bodyfile.exe $args[0] > lnk-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).bodyfile')
        }
        @{
            Extension = ".evtx"
            Name      = "evtx2bodyfile (timeline to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\cargo\bin\evtx2bodyfile.exe $args[0] > evtx-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).bodyfile')
        }
        @{
            Extension = ".mft"
            Name      = "mft2bodyfile (timeline to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\cargo\bin\mft2bodyfile.exe $args[0] > mft-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).bodyfile')
        }
    )
    Tags = @("forensics", "timeline", "log-analysis", "event-log", "registry", "filesystem")
    Notes = "The dfir-toolkit is a collection of command-line tools for digital forensics and incident response (DFIR) tasks. It includes various utilities for analyzing log files, registry hives, MFT files, and other artifacts commonly encountered in DFIR investigations."
    Tips = "A family of small tools: mft2bodyfile, usnjrnl_dump, evtx2bodyfile, evtxanalyze, evtxscan, regdump, cleanhive, pol_export, ipgrep, ts2date, zip2bodyfile. Chain the bodyfile outputs into mactime2 for a unified timeline."
    Usage = "mft2bodyfile <MFT file> > mft.bodyfile (see each tool's --help)"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("msys2")
    Homepage = "https://codeberg.org/dfir-dd/dfir-toolkit"
    Vendor = "dfir-dd"
    License = "GPL-3.0"
    LicenseUrl = "https://crates.io/crates/dfir-toolkit"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "usnjrnl"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\usnjrnl_dump (Parses Windows UsnJrnl files - dfir-toolkit - janstarke).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command usnjrnl_dump.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Rust"
    Verify = @(
        @{
            Type = "command"
            Name = "usnjrnl_dump"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".bin")
    ContextMenu = @(
        @{
            Extension = ".bin"
            Name      = "usnjrnl (J stream to CSV)"
            Command   = (New-ExplorerCommand 'C:\Tools\cargo\bin\usnjrnl_dump.exe $args[0] | ConvertFrom-Json | Export-Csv -NoClobber -LiteralPath usn-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv')
        }
    )
    Tags = @("filesystem", "forensics", "ntfs", "windows")
    Notes = "The usnjrnl tool is a command-line utility for parsing Windows UsnJrnl files. It allows you to extract and analyze information from the USN Journal, which is a feature of the NTFS file system that tracks changes to files and directories. This tool can be useful for forensic investigations and understanding file system activity."
    Tips = "Export the J stream of the UsnJrnl from the image first (icat from Sleuthkit or MFTECmd can do it). The output includes the reason flags; filter on FILE_CREATE and RENAME_NEW_NAME to spot tool staging and cleanup."
    Usage = "usnjrnl_dump <UsnJrnl J stream> > usn.jsonl"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("msys2")
    Homepage = "https://www.github.com/janstarke/usnjrnl"
    Vendor = "janstarke"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/janstarke/usnjrnl/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "CuTE-tui"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = "dfirws-install.ps1 -Rust"
    Verify = @(
        @{
            Type = "command"
            Name = "cute"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("tui", "http", "network")
    Notes = "CuTE-tui is a terminal user interface (TUI) tool for making HTTP requests and analyzing responses. It provides a user-friendly interface for crafting and sending HTTP requests, as well as viewing and analyzing the responses. This tool can be useful for testing APIs, debugging web applications, and performing various HTTP-related tasks from the command line."
    Tips = "Terminal HTTP client for crafting requests and saving them as curl commands or collections; use it from the network sandbox when probing a suspicious endpoint."
    Usage = "cute"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("msys2")
    Homepage = "https://github.com/PThorpe92/CuTE"
    Vendor = "PThorpe92"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/PThorpe92/CuTE/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "SSHniff"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = "dfirws-install.ps1 -Rust"
    Verify = @(
        @{
            Type = "command"
            Name = "sshniff"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenu = @(
        foreach ($extension in @(".pcap", ".pcapng")) {
            @{
                Extension = $extension
                Name      = "SSHniff (SSH session metadata)"
                Command   = (New-ExplorerCommand 'C:\Tools\cargo\bin\sshniff.exe -f $args[0]')
            }
        }
    )
    Tags = @("network-analysis", "network", "pcap")
    Notes = "SSHniff is a command-line tool for capturing and analyzing SSH network traffic. It can be used to monitor and inspect SSH sessions, helping in forensic analysis of network communications."
    Tips = "Fingerprints SSH sessions in a PCAP and infers keystrokes, commands, sudo prompts and file transfers from packet sizes and timing. Works best on captures containing a single interactive session."
    Usage = "sshniff -f capture.pcap"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("msys2")
    Homepage = "https://github.com/CrzPhil/SSHniff"
    Vendor = "CrzPhil"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/CrzPhil/SSHniff/blob/main/LICENSE"
    PythonVersion = ""
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "rust"

if (Test-Path -Path "${TOOLS}\Debug") {
    Read-Host "Press Enter to continue"
}

Write-Output "" > "C:\cargo\done"
