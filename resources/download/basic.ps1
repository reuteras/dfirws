# Script to download files needed in sandboxes during download.

. ".\resources\download\common.ps1"
$TOOL_DEFINITIONS = @()

# https://github.com/ip7z/7zip - 7-Zip - installed during start
Write-SynchronizedLog "Downloading 7-Zip."
$status = Get-GitHubRelease -repo "ip7z/7zip" -path "${SETUP_PATH}\7zip.msi" -match "x64\.msi$" -check "Composite Document File V2 Document"

$TOOL_DEFINITIONS += @{
    Name = "7-Zip"
    Homepage = "https://www.7-zip.org/"
    Vendor = "7-Zip"
    License = "GNU LGPL"
    LicenseUrl = "https://www.7-zip.org/license.txt"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\7-Zip.lnk"
            Target   = "`${env:ProgramFiles}\7-Zip\7zFM.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${env:ProgramFiles}\7-Zip\7zFM.exe"
            Expect = "PE32"
        }
    )
    Notes = "7-Zip is a file archive tool."
    Tips = "7-Zip is a free and open-source file archive tool."
    Usage = "7-Zip is a file archive tool with both a graphical and command-line interface."
    SampleCommands = @(
        "7z x archive.zip -oC:\ExtractedFiles",
        "7z a archive.7z C:\FilesToCompress"
        "7z x -pinfected password_protected.7z -oC:\ExtractedFiles"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("compression", "decompression", "cli")
    FileExtensions = @(".7z", ".zip", ".rar", ".tar", ".gz", ".xz", ".bz2", ".cab", ".iso", ".tgz")
    ContextMenu = @(
        foreach ($extension in @(".7z", ".zip", ".rar", ".tar", ".gz", ".xz", ".bz2", ".cab", ".iso")) {
            @{
                Extension = $extension
                Name      = "7-Zip (list contents)"
                Command   = (New-ExplorerCommand '& ''C:\Program Files\7-Zip\7z.exe'' l -spd $args[0]')
            }
            @{
                Extension = $extension
                Name      = "7-Zip (test integrity)"
                Command   = (New-ExplorerCommand '& ''C:\Program Files\7-Zip\7z.exe'' t -spd $args[0]')
            }
        }
        # List the files in the tar archive, not the tar archive in the gzip file.
        @{
            Extension = ".tgz"
            Name      = "7-Zip (list contents)"
            Command   = (New-ExplorerCommand '& ''C:\Program Files\7-Zip\7z.exe'' x -so -spd $args[0] | & ''C:\Program Files\7-Zip\7z.exe'' l -si -ttar')
        }
    )
    PythonVersion = ""
}

# git - installed during start
$status = Get-GitHubRelease -repo "git-for-windows/git" -path "${SETUP_PATH}\git.exe" -match "64-bit.exe" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "git"
    Homepage = "https://gitforwindows.org/"
    Vendor = "git-for-windows"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/git-for-windows/build-extra/blob/main/LICENSE.txt"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\git.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command git --help"
            Icon     = "`${env:ProgramFiles}\Git\cmd\git-gui.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\bash (Git-version).lnk"
            Target   = "`${env:ProgramFiles}\Git\bin\bash.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Git"
    Verify = @(
        @{
            Type = "command"
            Name = "`${env:ProgramFiles}\Git\cmd\git.exe"
            Expect = "PE32"
        }
    )
    Notes = "A fork of Git containing Windows-specific patches."
    Tips = "Git for Windows also provides the Unix utilities under Program Files\Git\usr\bin (file.exe, bash, sed) that the verify scripts and several tools rely on. The analysis sandbox is offline, so clone what you need on the host and put it in the readwrite folder."
    Usage = "git clone <repository url>"
    SampleCommands = @(
        "git clone https://github.com/reuteras/dfirws.git"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("cli", "shell")
    FileExtensions = @()
    PythonVersion = ""
}
#
# Packages used in freshclam sandbox
if ($all -or $Basic -or $Freshclam) {
    # ClamAV - installed during start
    if (Test-ToolIncluded -ToolName "ClamAV") {
        $status = Get-GitHubRelease -repo "Cisco-Talos/clamav" -path "${SETUP_PATH}\clamav.msi" -match "win.x64.msi$" -check "Composite Document File V2 Document"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "ClamAV"
    Homepage = "https://www.clamav.net/"
    Vendor = "Cisco Talos"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/Cisco-Talos/clamav?tab=GPL-2.0-1-ov-file"
    Category = "Malware Analysis"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\clamav (runs dfirws-install -ClamAV).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -ClamAV"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -ClamAV"
    Verify = @(
        @{
            Type = "command"
            Name = "clamscan"
            Expect = "PE32"
        }
    )
    ContextMenu = @(
        @{
            Extension       = "*"
            Group     = "Scan"
            Name            = "ClamAV (scan file)"
            Command         = (New-ExplorerCommand '& ''C:\Program Files\ClamAV\clamscan.exe'' --database=C:\Tools\ClamAV\db $args[0]')
            RequiresInstall = "ClamAV"
        }
        @{
            Extension       = "directory"
            Group     = "Scan"
            Name            = "ClamAV (recursive scan)"
            Command         = (New-ExplorerCommand '& ''C:\Program Files\ClamAV\clamscan.exe'' --database=C:\Tools\ClamAV\db --recursive=yes $args[0]')
            RequiresInstall = "ClamAV"
        }
    )
    Notes = "ClamAV is an open-source antivirus engine for detecting malware."
    Tips = "ClamAV is a free and open-source antivirus engine for detecting malware, viruses, trojans, and other malicious software."
    Usage = "ClamAV is an antivirus engine that can be used to scan files and directories for malware."
    SampleCommands = @(
        "clamscan -r C:\FilesToScan",
        "clamscan --infected --remove C:\FilesToScan"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("malware-detection", "ioc-scanner", "cli")
    FileExtensions = @()
    PythonVersion = ""
}

#
# Packages used in NodeJS sandbox
if ($all -or $Basic -or $Node) {
    $NodeJSVersion = (Get-DownloadUrlFromPage -url "https://nodejs.org/en/download/prebuilt-binaries" -RegEx 'https://nodejs.org/dist/(v[^/]+)').split('/')[4]

    # nodejs - installed via sandbox during download and setup of tools for dfirws
    $status = Get-FileFromUri -uri "https://nodejs.org/dist/${NodeJSVersion}/node-${NodeJSVersion}-win-x64.zip" -FilePath ".\downloads\nodejs.zip" -CheckURL "Yes" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "NodeJS"
    Homepage = "https://nodejs.org/"
    Vendor = "Cisco-Talos"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/nodejs/node/blob/main/LICENSE"
    Category = "Programming\Node"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Node\Node (runs dfirws-install -Node).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Node"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Node\node.lnk"
            Target   = "`${TOOLS}\node\node.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Node"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Users\WDAGUtilityAccount\Desktop\node\node.exe"
            Expect = "PE32"
        }
    )
    Notes = "Node.js is a JavaScript runtime built on Chrome's V8 JavaScript engine."
    Tips = "Node.js is not on PATH by default; install it on demand with dfirws-install.ps1 -Node. The npm tools built in the Node sandbox (box-js, synchrony, jsdom, marp) live under C:\Tools\node and have their own wrappers."
    Usage = "Node.js is used for building server-side applications, command-line tools, and for running JavaScript code outside of a web browser."
    SampleCommands = @(
        "node -v",
        "npm init -y",
        "npm install express"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("javascript", "nodejs")
    FileExtensions = @(".js")
    ContextMenuSkipReason = "Do not execute selected evidence as a script."
}

#
# Packages used in Python sandbox
if ($all -or $Basic -or $Python) {
    # https://www.python.org/downloads/ - Python - installed during start
    Write-SynchronizedLog "winget: Downloading Python."
    $status = Get-WinGet "Python.Python.3.11" "Python*.exe" "python3.exe" -check "PE32"
    $status = Get-WinGet "Python.Python.3.13" "Python*.exe" "python3.13.exe" -check "PE32"

    # uv - available for installation via dfirws-install.ps1
    Write-SynchronizedLog "winget: Downloading uv."
    $status = Get-WinGet "astral-sh.uv" "uv*.zip" "uv" -check "data"
    # Each uv release is saved as its own uv_<version>_*.zip in downloads\uv. Only extract
    # the newest one and remove older ones; extracting them all on top of each other
    # left a corrupt uv.exe in Tools\bin.
    $uvZips = @(Get-ChildItem ".\downloads\uv\uv*.zip" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime)
    if ($uvZips.Count -gt 0) {
        $uvZips | Select-Object -SkipLast 1 | Remove-Item -Force -ErrorAction SilentlyContinue
        if ($status -or -not (Test-Path "${TOOLS}\bin\uv.exe")) {
            & $SEVENZIP x -aoa $uvZips[-1].FullName -o"${TOOLS}\bin" | Out-Null
        }
    }

    # Get Amazon Corretto - installed during start
    $status = Get-FileFromUri -uri "https://corretto.aws/downloads/latest/amazon-corretto-25-x64-windows-jdk.msi" -FilePath ".\downloads\corretto.msi" -check "Composite Document File V2 Document"

    # Ghidra - latest release
    if (Test-ToolIncluded -ToolName "Ghidra") {
        $status = Get-GitHubRelease -repo "NationalSecurityAgency/ghidra" -path "${SETUP_PATH}\ghidra.zip" -match "_PUBLIC_" -check "Zip archive data"
        if ($status) {
            if (Test-Path "${TOOLS}\ghidra") {
                Remove-Item "${TOOLS}\ghidra" -Recurse -Force
            }
            & $SEVENZIP x -aoa "${SETUP_PATH}\ghidra.zip" -o"${TOOLS}" | Out-Null
            New-Item -ItemType Directory -Force -Path "${TOOLS}\ghidra" | Out-Null
            Move-Item ${TOOLS}\ghidra_1* "${TOOLS}\ghidra\"
            Copy-Item "${TOOLS}\ghidra\*\support\ghidra.ico" "${TOOLS}\ghidra" -Recurse -Force
        }
    }

    # Tools to compile and build - version 2019
    $status = Get-FileFromUri -uri "https://aka.ms/vs/16/release/vs_BuildTools.exe" -FilePath ".\downloads\vs_BuildTools.exe" -check "PE32"
}

$TOOL_DEFINITIONS += @{
    Name = "Amazon Corretto 25"
    Homepage = "https://aws.amazon.com/corretto/"
    Vendor = "Amazon"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/NationalSecurityAgency/ghidra/blob/master/LICENSE"
    Category = "Programming\Java"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Java\Amazon Corretto 25.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command java -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "java"
            Expect = "PE32"
        }
    )
    Notes = "Amazon Corretto is a no-cost, multiplatform, production-ready distribution of the Open Java Development Kit (OpenJDK)."
    Tips = "Corretto 25 is the default Java runtime used by Ghidra, jd-gui, Recaf, bytecode-viewer, MsgViewer and other Java tools. Run 'java -version' to confirm which runtime is active on PATH."
    Usage = "java -jar tool.jar"
    SampleCommands = @(
        "java -version",
        "javac MyProgram.java"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("java", "runtime")
    FileExtensions = @(".java")
    ContextMenuSkipReason = "Do not execute selected evidence as an application."
}

$TOOL_DEFINITIONS += @{
    Name = "Python 3.11"
    Homepage = "https://www.python.org/"
    Vendor = "Python Software Foundation"
    License = "Apache-2.0"
    LicenseUrl = "https://docs.python.org/3/license.html"
    Category = "Programming\Python"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Python\Python 3.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command python"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Python\Python (default venv).lnk"
            Target   = "C:\venv\default\Scripts\python.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "python3.exe"
            Expect = "PE32"
        }
    )
    Notes = "Python is a programming language that lets you work quickly and integrate systems more effectively."
    Tips = "Python 3.11 is the default interpreter for the uv tools and the default venv. Use venv.ps1 to switch between virtual environments and 'py -0' to list installed interpreters (3.13 is installed as well for newer tools)."
    Usage = "python script.py"
    SampleCommands = @(
        "python3",
        "python3 script.py"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("python", "runtime")
    FileExtensions = @(".py")
    ContextMenuSkipReason = "Do not execute selected evidence as a script."
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "Ghidra"
    Homepage = "https://ghidra-sre.org/"
    Vendor = "National Security Agency"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/NationalSecurityAgency/ghidra/blob/master/LICENSE"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\Ghidra.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ghidraRun.bat"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\pyGhidra.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pyghidra -g `$((Get-ChildItem C:\Tools\ghidra\*PUBLIC).FullName)"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "file"
            Name = "ghidraRun.bat"
            Expect = "Batch file"
        }
    )
    Notes = "Ghidra is a software reverse engineering (SRE) framework developed by NSA's Research Directorate."
    Tips = "Ghidra is a free and open-source software reverse engineering (SRE) framework developed by NSA's Research Directorate."
    Usage = "Ghidra is used for analyzing compiled code on a variety of platforms including Windows, macOS, and Linux."
    SampleCommands = @(
        "ghidraRun.bat"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @("corretto25")
    Tags = @("reverse-engineering", "disassembler", "decompiler", "gui")
    FileExtensions = @()
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "uv"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".py")
    ContextMenuSkipReason = "Package manager for Python environments."
    Tags = @("python", "cli")
    Notes = "uv is a fast Python package installer and manager. It can be used to create and manage virtual environments, install packages, and run Python scripts. It is designed to be a faster and more efficient alternative to pip and virtualenv."
    Tips = "uv builds all Python tools in the Python sandbox and is available in the analysis sandbox for throwaway environments (uv venv, uv pip). The analysis sandbox is offline, so only packages already in the uv cache under C:\venv\cache can be installed."
    Usage = "uv pip install <package>"
    SampleCommands = @(
        "uv --version"
        "uv pip list"
    )
    SampleFiles = @()
    Dependencies = @("python3")
    Homepage = "https://docs.astral.sh/uv/"
    Vendor = "Astral"
    License = "MIT and Apache-2"
    LicenseUrl = "https://github.com/NationalSecurityAgency/ghidra/blob/master/LICENSE"
    PythonVersion = ""
}

# DotNet 10 Desktop runtime - used in the Zimmerman sandbox (also for KAPE) and installed during startup
if ($all -or $Basic -or $Zimmerman -or $Kape) {
    Write-SynchronizedLog "winget: Downloading DotNet 10 Desktop runtime."
    $status = Get-WinGet "Microsoft.DotNet.DesktopRuntime.10" "Microsoft*.exe" "dotnet10desktop.exe" -check "PE32"
}

$TOOL_DEFINITIONS += @{
    Name = "DotNet 10 Desktop Runtime"
    Category = "Programming\dotNET"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("dotnet", "runtime")
    Notes = "The .NET Desktop Runtime enables you to run existing Windows desktop applications. This release includes the .NET Runtime; you don't need to install it separately. Version 10.0."
    Tips = "Required by the current Eric Zimmerman tools and other .NET 10 applications. Check installed runtimes with 'dotnet --list-runtimes'."
    Usage = "Installed silently during sandbox start; nothing to run."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://dotnet.microsoft.com"
    Vendor = "Microsoft Corporation"
    License = "MIT"
    LicenseUrl = "https://github.com/NationalSecurityAgency/ghidra/blob/master/LICENSE"
    PythonVersion = ""
}

# MSYS2
if ((($all -or $Basic) -and $profileMsys2Enabled) -or $MSYS2) {
    $status = Get-FileFromUri -uri "https://github.com/msys2/msys2-installer/releases/download/nightly-x86_64/msys2-base-x86_64-latest.sfx.exe" -FilePath "${SETUP_PATH}\msys2.exe" -CheckURL "No" -check "PE32"
    if ($status) {
        Copy-Item "${SETUP_PATH}\msys2.exe" "${TOOLS}\bin\msys2.exe"
    }
    # TOOL_DEFINITIONS entry for MSYS2 is added in msys2.ps1
}

#
# Packages used in Go sandbox
if ((($all -or $Basic) -and $profileGoEnabled) -or $GoLang) {
    # GoLang - available for installation via dfirws-install.ps1
    Write-SynchronizedLog "winget: Downloading GoLang."
    $status = Get-WinGet "GoLang.Go" "Go*.msi" "golang.msi" -check "Composite Document File V2 Document"
}

$TOOL_DEFINITIONS += @{
    Name = "GoLang"
    Homepage = "https://go.dev/"
    Vendor = "NationalSecurityAgency"
    License = "BSD"
    LicenseUrl = "https://github.com/NationalSecurityAgency/ghidra/blob/master/LICENSE"
    Category = "Programming\Go"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Go\GoLang (runs dfirws-install -GoLang).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -GoLang"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -GoLang"
    Verify = @(
        @{
            Type = "command"
            Name = "go.exe"
            Expect = "PE32"
        }
    )
    Notes = "Go programming language."
    Tips = "Install the Go toolchain on demand when you need to build or run Go source in the sandbox. Compiled Go DFIR tools are already installed and do not need it."
    Usage = "dfirws-install.ps1 -GoLang"
    SampleCommands = @()
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("golang", "runtime")
    FileExtensions = @()
}

#
# Packages used in Rust sandbox
if ((($all -or $Basic) -and $profileRustEnabled) -or $Rust) {
    # Rust - available for installation via dfirws-install.ps1
    Write-SynchronizedLog "winget: Downloading Rust."
    $status = Get-WinGet "Rustlang.Rust.GNU" "Rust*.msi" "rust.msi" -check "Composite Document File V2 Document"
}

$TOOL_DEFINITIONS += @{
    Name = "Rust"
    Homepage = "https://rust-lang.org/"
    Vendor = "NationalSecurityAgency"
    License = "MIT and Apache-2"
    LicenseUrl = "https://github.com/NationalSecurityAgency/ghidra/blob/master/LICENSE"
    Category = "Programming\Rust"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Rust\Rust (runs dfirws-install -Rust).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Rust"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Rust"
    Verify = @(
        @{
            Type = "command"
            Name = "rustc.exe"
            Expect = "PE32"
        }
    )
    Notes = "Rust programming language."
    Tips = "Install Rust on demand for building Rust projects inside the sandbox. Tools built with cargo in the Rust build sandbox (dfir-toolkit, usnjrnl, SSHniff and others) are already available without it."
    Usage = "dfirws-install.ps1 -Rust"
    SampleCommands = @()
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    Tags = @("rust", "runtime")
    FileExtensions = @()
}

$TOOL_DEFINITIONS += @{
    Name = "dfirws-install"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\dfirws-install.ps1 (list tools to install on demand).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -List"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("automation", "powershell", "cli")
    Notes = "dfirws-install installs the tools that are not installed when the sandbox starts."
    Tips = "Use -List to see all tools with a short description and which are installed. Everything is installed from local files, so it works offline."
    Usage = "dfirws-install.ps1 -<Tool>"
    SampleCommands = @(
        "dfirws-install.ps1 -List",
        "dfirws-install.ps1 -Wireshark"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = ""
    Homepage = "https://github.com/reuteras/dfirws"
    Vendor = "reuteras"
    License = "MIT"
    LicenseUrl = "https://github.com/reuteras/dfirws/blob/main/LICENSE"
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "basic"
