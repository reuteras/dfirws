param(
    [Parameter(HelpMessage = "Don't update Visual Studio Code Extensions via http.")]
    [Switch]$NoVSCodeExtensions
)

. ".\resources\download\common.ps1"

$TOOL_DEFINITIONS = @()

if (! $NoVSCodeExtensions.IsPresent) {
    # Get URI for Visual Studio Code C++ extension - ugly
    if (Test-ToolIncluded -ToolName "vscode-cpp") {
        $vscode_cpp_string = Get-DownloadUrlFromPage -url "https://marketplace.visualstudio.com/items?itemName=ms-vscode.cpptools" -RegEx '"AssetUri":"[^"]+ms-vscode.cpptools/([^/]+)/'

        if ("$vscode_cpp_string" -ne "") {
            $vscode_tmp = $vscode_cpp_string | Select-String -Pattern '"AssetUri":"[^"]+ms-vscode.cpptools/([^/]+)/'
            if ($null -ne $vscode_tmp -and $null -ne $vscode_tmp.Matches -and $vscode_tmp.Matches.Count -gt 0) {
                $vscode_cpp_version = $vscode_tmp.Matches.Groups[1].Value
                # Visual Studio Code C++ extension
                $status = Get-FileFromUri -uri "https://marketplace.visualstudio.com/_apis/public/gallery/publishers/ms-vscode/vsextensions/cpptools/$vscode_cpp_version/vspackage?targetPlatform=win32-x64" -FilePath ".\downloads\vscode\vscode-cpp.vsix" -CheckURL "Yes" -check "Zip archive data"
            } else {
                Write-DateLog "ERROR: Could not parse version for Visual Studio Code C++ extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
            }
        } else {
            Write-DateLog "ERROR: Could not get URI for Visual Studio Code C++ extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
        }
    }

    # Get URI for Visual Studio Code python extension - ugly
    try {
        $vscode_python_string = Get-DownloadUrlFromPage -url https://marketplace.visualstudio.com/items?itemName=ms-python.python -RegEx '"AssetUri":"[^"]+python/([^/]+)/'

        if ("$vscode_python_string" -ne "") {
            $vscode_tmp = $vscode_python_string | Select-String -Pattern '"AssetUri":"[^"]+python/([^/]+)/'
            if ($null -ne $vscode_tmp -and $null -ne $vscode_tmp.Matches -and $vscode_tmp.Matches.Count -gt 0) {
                $vscode_python_version = $vscode_tmp.Matches.Groups[1].Value
                # Visual Studio Code python extension
                $status = Get-FileFromUri -uri "https://marketplace.visualstudio.com/_apis/public/gallery/publishers/ms-python/vsextensions/python/$vscode_python_version/vspackage" -FilePath ".\downloads\vscode\vscode-python.vsix" -CheckURL "Yes" -check "Zip archive data"
            } else {
                Write-DateLog "ERROR: Could not parse version for Visual Studio Code python extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
            }
        } else {
            Write-DateLog "ERROR: Could not get URI for Visual Studio Code python extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
        }
    } catch {
        Write-DateLog "ERROR: Failed to download Visual Studio Code python extension: $($_.Exception.Message)"
    }

    # Get URI for Visual Studio Code mermaid extension - ugly
    if (Test-ToolIncluded -ToolName "vscode-mermaid") {
        $vscode_mermaid_string = Get-DownloadUrlFromPage -url https://marketplace.visualstudio.com/items?itemName=bierner.markdown-mermaid -RegEx '"AssetUri":"[^"]+markdown-mermaid/([^/]+)/'

        if ("$vscode_mermaid_string" -ne "") {
            $vscode_tmp = $vscode_mermaid_string | Select-String -Pattern '"AssetUri":"[^"]+markdown-mermaid/([^/]+)/'
            if ($null -ne $vscode_tmp -and $null -ne $vscode_tmp.Matches -and $vscode_tmp.Matches.Count -gt 0) {
                $vscode_mermaid_version = $vscode_tmp.Matches.Groups[1].Value
                # Visual Studio Code mermaid extension
                $status = Get-FileFromUri -uri "https://marketplace.visualstudio.com/_apis/public/gallery/publishers/bierner/vsextensions/markdown-mermaid/$vscode_mermaid_version/vspackage" -FilePath ".\downloads\vscode\vscode-mermaid.vsix" -CheckURL "Yes" -check "Zip archive data"
            } else {
                Write-DateLog "ERROR: Could not parse version for Visual Studio Code mermaid extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
            }
        } else {
            Write-DateLog "ERROR: Could not get URI for Visual Studio Code mermaid extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
        }
    }

    # Get URI for Visual Studio Code ruff extension - ugly
    if (Test-ToolIncluded -ToolName "vscode-ruff") {
        $vscode_ruff_string = Get-DownloadUrlFromPage -url https://marketplace.visualstudio.com/items?itemName=charliermarsh.ruff -RegEx '"AssetUri":"[^"]+charliermarsh.ruff/([^/]+)/'

        if ("$vscode_ruff_string" -ne "") {
            $vscode_tmp = $vscode_ruff_string | Select-String -Pattern '"AssetUri":"[^"]+charliermarsh.ruff/([^/]+)/'
            if ($null -ne $vscode_tmp -and $null -ne $vscode_tmp.Matches -and $vscode_tmp.Matches.Count -gt 0) {
                $vscode_ruff_version = $vscode_tmp.Matches.Groups[1].Value
                # Visual Studio Code ruff extension
                $status = Get-FileFromUri -uri "https://marketplace.visualstudio.com/_apis/public/gallery/publishers/charliermarsh/vsextensions/ruff/$vscode_ruff_version/vspackage" -FilePath ".\downloads\vscode\vscode-ruff.vsix" -CheckURL "Yes" -check "Zip archive data"
            } else {
                Write-DateLog "ERROR: Could not parse version for Visual Studio Code ruff extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
            }
        } else {
            Write-DateLog "ERROR: Could not get URI for Visual Studio Code ruff extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
        }
    }

    # Get URI for Visual Studio Yara Language Server extension - ugly
    if (Test-ToolIncluded -ToolName "vscode-yara") {
        $vscode_yara_string = Get-DownloadUrlFromPage -url https://marketplace.visualstudio.com/items?itemName=VirusTotal.yara-x-ls -RegEx '"AssetUri":"[^"]+VirusTotal.yara-x-ls/([^/]+)/'

        if ("$vscode_yara_string" -ne "") {
            $vscode_tmp = $vscode_yara_string | Select-String -Pattern '"AssetUri":"[^"]+VirusTotal.yara-x-ls/([^/]+)/'
            if ($null -ne $vscode_tmp -and $null -ne $vscode_tmp.Matches -and $vscode_tmp.Matches.Count -gt 0) {
                $vscode_yara_version = $vscode_tmp.Matches.Groups[1].Value
                # Visual Studio Code Yara Language Server extension
                $status = Get-FileFromUri -uri "https://marketplace.visualstudio.com/_apis/public/gallery/publishers/VirusTotal/vsextensions/yara-x-ls/$vscode_yara_version/vspackage" -FilePath "${SETUP_PATH}\vscode\vscode-yara.vsix" -CheckURL "Yes" -check "Zip archive data"
            } else {
                Write-DateLog "ERROR: Could not parse version for Visual Studio Code Yara Language Server extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
            }
        } else {
            Write-DateLog "ERROR: Could not get URI for Visual Studio Code Yara Language Server extension. You may be blocked by Microsoft. Try running downloadFiles.ps1 with -HttpNoVSCodeExtensions to skip VSCode extension downloads."
        }
    }
}

# Get Visual Studio Code installer
$status = Get-FileFromUri -uri "https://update.code.visualstudio.com/latest/win32-x64-user/stable" -FilePath ".\downloads\vscode.exe" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "Visual Studio Code"
    Homepage = "https://code.visualstudio.com/"
    Vendor = "Microsoft"
    License = "Microsoft Software License Terms"
    LicenseUrl = "https://code.visualstudio.com/License"
    Category = "Editors"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Editors\Visual Studio code (runs dfirws-install -VSCode).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -VSCode"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -VSCode"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Users\WDAGUtilityAccount\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd"
            Expect = "DOS"
        }
    )
    FileExtensions = @(".ps1", ".py", ".js", ".ts", ".json", ".xml", ".yaml", ".md")
    ContextMenuSkipReason = "The selected editor is already registered for all files by start_sandbox.ps1."
    Tags = @("text-editor", "code-editor", "powershell")
    Notes = "Visual Studio Code is a source-code editor."
    Tips = "After installation, you can add more extensions via Visual Studio Code Marketplace."
    Usage = "Visual Studio Code is a source-code editor made by Microsoft for Windows, Linux and macOS. It includes support for debugging, embedded Git control, syntax highlighting, intelligent code completion, snippets, and code refactoring."
    SampleCommands = @(
        "code ."
        "code --install-extension ms-vscode.cpptools"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    PythonVersion = ""
}

# Get SwiftOnSecurity sysmon config - used from Sysmon
$status = Get-FileFromUri -uri "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml" -FilePath ".\downloads\sysmonconfig-export.xml" -check "ASCII text"

# Get Sysinternals Suite
$status = Get-FileFromUri -uri "https://download.sysinternals.com/files/SysinternalsSuite.zip" -FilePath ".\downloads\sysinternals.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\sysinternals.zip" -Destination "${TOOLS}\sysinternals" -Target "${TOOLS}\sysinternals"
}

$TOOL_DEFINITIONS += @{
    Name = "Sysinternals Suite"
    Homepage = "https://docs.microsoft.com/en-us/sysinternals/"
    Vendor = "Microsoft"
    License = "Sysinternals Software License Terms"
    LicenseUrl = "https://docs.microsoft.com/en-us/sysinternals/license-terms"
    Category = "Sysinternals"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\accesschk64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command accesschk64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\AccessEnum.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\AccessEnum.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ADExplorer64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\ADExplorer64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ADInsight64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\ADInsight64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\adrestore64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\adrestore64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Autologon64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\Autologon64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Autoruns64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\Autoruns64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\autorunsc64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command autorunsc64.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Bginfo64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Bginfo64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\CacheSet64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\CacheSet64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Contig64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Contig64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Coreinfo64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Coreinfo64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Ctrl2cap.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Ctrl2cap.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\CPUSTRES64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\CPUSTRES64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Dbgview.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Dbgview.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Desktops64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\Desktops64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\disk2vhd64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\disk2vhd64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\DiskExt64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command diskext64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\DiskMon64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\DiskMon64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\DiskView64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\DiskView64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\du64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command du64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\FindLinks64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command FindLinks64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Handle64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Handle64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Hex2dec64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Hex2dec64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\junction64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command junction64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ldmdump.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ldmdump.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\listdlls64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command listdlls64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\LiveKd64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command LiveKd64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\LoadOrd64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\LoadOrd64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\LoadOrdC64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command LoadOrdC64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\LogonSessions64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command LogonSessions64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\MoveFile64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command MoveFile64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\notmyfault64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\notmyfault64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\notmyfaultc64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command notmyfaultc64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ntfsinfo64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ntfsinfo64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PendMoves64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command PendMoves64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\pipelist64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pipelist64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\portmon.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command portmon.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ProcDump64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command procdump64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ProcessExplorer.lnk"
            Target   = "`${TOOLS}\sysinternals\procexp64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ProcessMonitor.lnk"
            Target   = "`${TOOLS}\sysinternals\procmon64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsExec64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command PsExec64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsFile64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command psfile64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsGetsid64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command PsGetsid64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsInfo64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command PsInfo64.exe"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\pskill64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pskill64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\pslist64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pslist64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsLoggedon64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command PsLoggedon64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsLogList64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command psloglist64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsPasswd64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pspasswd64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsPing64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command psping64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\PsService64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command PsService64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\psshutdown64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command psshutdown64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\pssuspend64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pssuspend64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\RAMMap64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command RAMMap64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\RDCMan.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\RDCMan.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\RegDelNull64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command RegDelNull64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\RegJump.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command regjump.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ru64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ru64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\SDelete64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sdelete64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ShareEnum64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\ShareEnum64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ShellRunas.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ShellRunas.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\sigcheck64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sigcheck64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\streams64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command streams64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\strings64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command strings64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Sync64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sync64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Sysmon64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Sysmon64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\tcpvcon64.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command tcpvcon64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\TCPView64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\TCPView64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Testlimit64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Testlimit64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\vmmap64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command vmmap64.exe /?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\Volumeid64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command Volumeid64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\whois64.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command whois64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\WinObj64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\Winobj64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Sysinternals\ZoomIt64.exe.lnk"
            Target   = "`${TOOLS}\sysinternals\ZoomIt64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "accesschk64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "AccessEnum.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ADExplorer64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ADInsight64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "adrestore64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Autologon64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Autoruns64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "autorunsc64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Bginfo64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "CacheSet64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Contig64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Coreinfo64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Ctrl2cap.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "CPUSTRES64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Dbgview.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Desktops64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "disk2vhd64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "DiskExt64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "DiskMon64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "DiskView64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "du64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "FindLinks64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Handle64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Hex2dec64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "junction64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ldmdump.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "listdlls64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "LiveKd64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "LoadOrd64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "LoadOrdC64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "LogonSessions64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "MoveFile64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "notmyfault64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "notmyfaultc64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ntfsinfo64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PendMoves64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "pipelist64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "portmon.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ProcDump64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "procexp64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "procmon64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsExec64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsFile64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsGetsid64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsInfo64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "pskill64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "pslist64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsLoggedon64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsLogList64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsPasswd64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsPing64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "PsService64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "psshutdown64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "pssuspend64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "RAMMap64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "RDCMan.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "RegDelNull64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "RegJump.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ru64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "SDelete64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ShareEnum64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ShellRunas.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "sigcheck64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "streams64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "strings64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Sync64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Sysmon64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "tcpvcon64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "TCPView64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Testlimit64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "vmmap64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "Volumeid64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "whois64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "WinObj64.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "ZoomIt64.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".sys", ".scr", ".ocx", ".cpl", ".com")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Scan"
            Name      = "Sigcheck (recursive signatures to CSV)"
            Command   = (New-ExplorerCommand 'C:\Tools\sysinternals\sigcheck64.exe -accepteula -nobanner -r -s -e -c $args[0] > signatures-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv')
        }
        foreach ($extension in @(".exe", ".dll", ".scr", ".ocx", ".cpl", ".com")) {
            @{
                Extension = $extension
                Group     = "Details"
                Name      = "Sigcheck (version and signature)"
                Command   = (New-ExplorerCommand 'C:\Tools\sysinternals\sigcheck64.exe -accepteula -nobanner -r -a $args[0]')
            }
        }
        @{
            Extension = ".sys"
            Name      = "Sigcheck (version and signature)"
            Command   = (New-ExplorerCommand 'C:\Tools\sysinternals\sigcheck64.exe -accepteula -nobanner -r -a $args[0]')
        }
    )
    Tags = @("windows", "debugging", "monitoring")
    Notes = "Sysinternals Suite is a collection of utilities for Windows."
    Tips = "Sysinternals Suite is installed in ${TOOLS}\sysinternals."
    Usage = "Sysinternals Suite is a collection of utilities for Windows. It includes tools for process management, file system analysis, network monitoring, and more."
    SampleCommands = @(
        "accesschk64.exe"
        "AccessEnum.exe"
        "ADExplorer64.exe"
        "ADInsight64.exe"
        "adrestore64.exe"
        "Autologon64.exe"
        "Autoruns64.exe"
        "autorunsc64.exe"
        "Bginfo64.exe"
        "CacheSet64.exe"
        "Contig64.exe"
        "Coreinfo64.exe"
        "Ctrl2cap.exe"
        "CPUSTRES64.exe"
        "Dbgview.exe"
        "Desktops64.exe"
        "disk2vhd64.exe"
        "DiskExt64.exe"
        "DiskMon64.exe"
        "DiskView64.exe"
        "du64.exe"
        "FindLinks64.exe"
        "Handle64.exe"
        "Hex2dec64.exe"
        "junction64.exe"
        "ldmdump.exe"
        "listdlls64.exe"
        "LiveKd64.exe"
        "LoadOrd64.exe"
        "LoadOrdC64.exe"
        "LogonSessions64.exe"
        "MoveFile64.exe"
        "notmyfault64.exe"
        "notmyfaultc64.exe"
        "ntfsinfo64.exe"
        "PendMoves64.exe"
        "pipelist64.exe"
        "portmon.exe"
        "ProcDump64.exe"
        "procexp64.exe"
        "Procmon64.exe"
        "PsExec64.exe"
        "PsFile64.exe"
        "PsGetsid64.exe"
        "PsInfo64.exe"
        "pskill64.exe"
        "pslist64.exe"
        "PsLoggedon64.exe"
        "PsLogList64.exe"
        "PsPasswd64.exe"
        "PsPing64.exe"
        "PsService64.exe"
        "psshutdown64.exe"
        "pssuspend64.exe"
        "RAMMap64.exe"
        "RDCMan.exe"
        "RegDelNull64.exe"
        "Reghide.exe"
        "RegJump.exe"
        "RootkitRevealer.exe"
        "ru64.exe"
        "SDelete64.exe"
        "ShareEnum64.exe"
        "ShellRunas.exe"
        "sigcheck64.exe"
        "streams64.exe"
        "strings64.exe"
        "Sync64.exe"
        "Sysmon64.exe"
        "tcpvcon64.exe"
        "TCPView64.exe"
        "Testlimit64.exe"
        "vmmap64.exe"
        "Volumeid64.exe"
        "whois64.exe"
        "WinObj64.exe"
        "ZoomIt64.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    PythonVersion = ""
}

# Get exiftool
$EXIFTOOL_URL = Get-DownloadUrlFromPage -url https://exiftool.org/index.html -RegEx 'https://[^"]+exiftool-[^zip]+_64.zip[^"]+'
$status = Get-FileFromUri -uri "$EXIFTOOL_URL" -FilePath ".\downloads\exiftool.zip" -check "Zip archive data"
if ($status) {
    if (Test-Path -Path "${TOOLS}\exiftool") {
        Remove-Item -Recurse -Force "${TOOLS}\exiftool" | Out-Null 2>&1
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\exiftool.zip" -o"${TOOLS}" | Out-Null
    Start-Sleep -Seconds 3
    Move-Item ${TOOLS}\exiftool-* "${TOOLS}\exiftool" -Force
    Copy-Item "${TOOLS}\exiftool\exiftool(-k).exe" ${TOOLS}\exiftool\exiftool.exe
    Remove-Item "${TOOLS}\exiftool\exiftool(-k).exe" -Force | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "ExifTool"
    Homepage = "https://exiftool.org/"
    Vendor = "Phil Harvey"
    License = "GNU General Public License"
    LicenseUrl = "https://exiftool.org/#license"
    Category = "Utilities"

    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\ExifTool.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command exiftool --help"
            Icon     = "`${TOOLS}\exiftool\exiftool.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "exiftool.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".jpg", ".jpeg", ".png", ".gif", ".tiff", ".pdf", ".doc", ".docx", ".mp4")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "File types and metadata"
            Name      = "Possible extension mismatches (CSV to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Export-FolderReport.ps1 mismatch $args[0]')
        }
        @{
            Extension = "directory"
            Group     = "File types and metadata"
            Name      = "File types by content (CSV to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Export-FolderReport.ps1 types $args[0]')
        }
        @{
            Extension = "directory"
            Group     = "File types and metadata"
            Name      = "ExifTool (recursive metadata to CSV)"
            Command   = (New-ExplorerCommand 'C:\Tools\exiftool\exiftool.exe -r -csv -ext * $args[0] > metadata-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv')
        }
        @{
            Extension = "*"
            Group     = "Identify"
            Name      = "ExifTool (show metadata)"
            Command   = (New-ExplorerCommand 'C:\Tools\exiftool\exiftool.exe -a -u -G1 $args[0]')
        }
    )
    Tags = @("metadata", "file-analysis")
    Notes = "ExifTool is a platform-independent Perl library plus a command-line application for reading, writing and editing meta information in a wide variety of files."
    Tips = "ExifTool is installed in ${TOOLS}\exiftool."
    Usage = "exiftool <file>"
    SampleCommands = @(
        "exiftool image.jpg"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    PythonVersion = ""
}

# Get pestudio
$status = Get-FileFromUri -uri "https://www.winitor.com/tools/pestudio/current/pestudio.zip" -FilePath ".\downloads\pestudio.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\pestudio.zip" -Destination "${TOOLS}" -Target "${TOOLS}\pestudio"
}

$TOOL_DEFINITIONS += @{
    Name = "pestudio"
    Homepage = "https://www.winitor.com/"
    Vendor = "Winitor"
    License = "Proprietary (free basic edition for private use only)"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\pestudio.lnk"
            Target   = "`${TOOLS}\pestudio\pestudio.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "pestudio.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".sys")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".sys")) {
            @{
                Extension = $extension
                Group     = "Open in"
                Name      = "pestudio"
                Command   = '"C:\Tools\pestudio\pestudio.exe" "%1"'
            }
        }
    )
    Tags = @("pe-analysis", "malware-analysis", "static-analysis")
    Notes = "pestudio is a tool for analyzing PE files. The free basic edition is for malware analysis in a private context only."
    Tips = "After installation, you can use pestudio to analyze PE files."
    Usage = "pestudio is a tool for analyzing PE files. It provides detailed information about the structure and content of Portable Executable (PE) files."
    SampleCommands = @(
        "pestudio.exe sample.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.winitor.com/download"
    PythonVersion = ""
}

# HxD is disabled: https://mh-nexus.de/downloads/HxDSetup.zip has returned
# "502 Bad Gateway" for several weeks (December 2026). When the download works
# again, remove the comment markers here and for HxD in setup/start_sandbox.ps1
# and setup/reg/right-click.reg, and add HxD back to README.md.
<#
# Get HxD
$status = Get-FileFromUri -uri "https://mh-nexus.de/downloads/HxDSetup.zip" -FilePath ".\downloads\hxd.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\hxd.zip" -Destination "${TOOLS}\hxd" -Target "${TOOLS}\hxd"
}

$TOOL_DEFINITIONS += @{
    Name = "HxD"
    Homepage = "https://mh-nexus.de/en/hxd/"
    Vendor = "Maël Hörz"
    License = "HxD License"
    LicenseUrl = "https://mh-nexus.de/en/hxd/license.php"
    Category = "Editors"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Editors\HxD.lnk"
            Target   = "`${env:ProgramFiles}\HxD\HxD.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "HxD.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".bin", ".hex")
    Tags = @("hex-editor", "binary-analysis")
    Notes = "HxD is a hex editor, disk editor, and memory editor for Windows."
    Tips = "HxD is installed in ${env:ProgramFiles}\HxD."
    Usage = "HxD is a hex editor, disk editor, and memory editor for Windows. It allows you to view and edit binary files, disks, and memory."
    SampleCommands = @(
        "HxD.exe file.bin"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    PythonVersion = ""
}
#>

# Get trid and triddefs
$status = Get-FileFromUri -uri "https://mark0.net/download/trid_w32.zip" -FilePath ".\downloads\trid.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\trid.zip" -o"${TOOLS}\trid" | Out-Null
}
$status = Get-FileFromUri -uri "https://mark0.net/download/triddefs.zip" -FilePath ".\downloads\triddefs.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\triddefs.zip" -o"${TOOLS}\trid" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "TrID"
    Homepage = "https://mark0.net/soft-trid-e.html"
    Vendor = "Marco Pontello"
    License = "Freeware (personal and non-commercial use only)"
    Category = "Files and apps"

    Shortcuts = @(
            @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\TrID (File Identifier).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command trid.exe -?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "trid.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "Identify"
            Name      = "TrID"
            Command   = (New-ExplorerCommand 'C:\Tools\trid\trid.exe $args[0]')
        }
    )
    Tags = @("file-analysis", "cli")
    Notes = "TrID is a file identifier utility. Free for personal and non-commercial use."
    Tips = "TrID is installed in ${TOOLS}\trid."
    Usage = "TrID is a file identifier utility that can identify file types based on their binary signatures."
    SampleCommands = @(
        "trid.exe sample_file.bin"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://mark0.net/soft-trid-e.html"
    PythonVersion = ""
}

# Get malcat - installed during start - 313 indicates use of Python 3.13
$status = Get-FileFromUri -uri "https://malcat.fr/latest/malcat_win313_lite.zip" -FilePath ".\downloads\malcat.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\malcat.zip" -Destination "${TOOLS}\malcat" -Target "${TOOLS}\malcat"
}

$TOOL_DEFINITIONS += @{
    Name = "Malcat Lite"
    Homepage = "https://malcat.fr/"
    Vendor = "Malcat EI"
    License = "Proprietary (free Lite edition, non-commercial use only)"
    Category = "Editors"

    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Editors\Malcat.lnk"
            Target   = "`${TOOLS}\malcat\bin\malcat.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\malcat\bin\malcat.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".sys")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".elf", ".bin", ".sys")) {
            @{
                Extension = $extension
                Group     = "Open in"
                Name      = "Malcat"
                Command   = '"C:\Tools\malcat\bin\malcat.exe" "%1"'
            }
        }
    )
    Tags = @("pe-analysis", "malware-analysis", "hex-editor", "disassembler")
    Notes = "Malcat is a malware analysis and reverse engineering tool. The free Lite edition may not be used in a commercial or professional context."
    Tips = "Beside these limitations (missing features), please not that the lite edition cannot be used in a professional environment."
    Usage = "Malcat is a malware analysis and reverse engineering tool that provides various features for analyzing binary files."
    SampleCommands = @(
        "malcat.exe sample.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://malcat.fr/"
    PythonVersion = ""
}

# Passmark OSFMount - available for installation via dfirws-install.ps1
Write-SynchronizedLog "winget: Downloading OSFMount."
$status = Get-FileFromUri -uri "https://www.osforensics.com/downloads/osfmount.exe" -FilePath ".\downloads\osfmount.exe" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "OSFMount"
    Category = "Files and apps\Disk"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\OSFMount (runs dfirws-install -OSFMount).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -OSFMount"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\downloads\osfmount.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dd", ".raw", ".E01", ".img", ".vmdk", ".iso")
    ContextMenuSkipReason = "Mounting requires deliberate device and access settings."
    Tags = @("disk-forensics", "filesystem")
    Notes = "OSFMount is a tool for mounting disk images and virtual hard disks as virtual drives. It can be used for analyzing disk images, accessing files within them, and performing forensic analysis on the mounted images."
    Tips = "Install on demand. Mounts E01, raw, VHD, VMDK and ISO images read-only as drive letters so other tools can parse the file system. Use the write cache option only when you need to boot or modify a copy."
    Usage = "dfirws-install.ps1 -OSFMount"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.osforensics.com/tools/mount-disk-images.html"
    Vendor = "PassMark Software"
    License = "Freeware"
    LicenseUrl = "https://www.osforensics.com/tools/mount-disk-images.html"
    PythonVersion = ""
}

# Get ssview
$status = Get-FileFromUri -uri "https://www.mitec.cz/files/SSView.zip" -FilePath ".\downloads\ssview.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\ssview.zip" -Destination "${TOOLS}\ssview" -Target "${TOOLS}\ssview"
}

$TOOL_DEFINITIONS += @{
    Name = "MiTeC Structured Storage Viewer"
    Homepage = "https://www.mitec.cz/mssv.html"
    Vendor = "MiTeC"
    License = "Proprietary (the vendor sells licenses; no free-use statement)"
    Category = "Files and apps\Office"

    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\Structured Storage Viewer (SSView).lnk"
            Target   = "`${TOOLS}\ssview\SSView.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "SSView.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".doc", ".xls", ".ppt", ".msg")
    ContextMenuSkipReason = "Has no documented way to open a file from the command line."
    Tags = @("office", "ole", "data-extraction")
    Notes = "Full-featured MS OLE Structured Storage based file management tool."
    Tips = "SSView is installed in ${TOOLS}\ssview."
    Usage = "This tool allows to completely manage any MS OLE Structured Storage based file. You can save and load streams, add, delete, rename and edit items and property sets. Embedded streams can be viewed as hexadecimal listing or text or interpreted as pictures, RTF or HTML."
    SampleCommands = @(
        "SSView.exe file.doc"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.mitec.cz/mssv.html"
    PythonVersion = ""
}

# FullEventLogView
$status = Get-FileFromUri -uri "https://www.nirsoft.net/utils/fulleventlogview-x64.zip" -FilePath ".\downloads\logview.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\logview.zip" -Destination "${TOOLS}\FullEventLogView" -Target "${TOOLS}\FullEventLogView"
}

$TOOL_DEFINITIONS += @{
    Name = "FullEventLogView"
    Homepage = "https://www.nirsoft.net/utils/full_event_log_view.html"
    Vendor = "NirSoft"
    License = "Freeware"
    Category = "Files and apps\Log"

    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\FullEventLogView.lnk"
            Target   = "`${TOOLS}\FullEventLogView\FullEventLogView.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "FullEventLogView.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx")
    ContextMenu = @(
        @{
            Extension = ".evtx"
            Name      = "FullEventLogView (open saved log)"
            Command   = (New-ExplorerCommand 'C:\Tools\FullEventLogView\FullEventLogView.exe /DataSource 3 /LogFolder (Split-Path -LiteralPath $args[0]) /LogFolderWildcard ([IO.Path]::GetFileName($args[0])) /TimeFilter 0')
        }
    )
    Tags = @("log-analysis", "event-log", "windows")
    Notes = "FullEventLogView is a tool for viewing Windows event logs."
    Tips = "FullEventLogView is installed in ${TOOLS}\FullEventLogView."
    Usage = "FullEventLogView allows you to view and export Windows event logs from local and remote computers."
    SampleCommands = @(
        "FullEventLogView.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.nirsoft.net/utils/full_event_log_view.html"
    PythonVersion = ""
}

# pstprobe is bundled inside dleapp.exe. Stage the identical source file for direct CLI use.
if (Test-ToolIncluded -ToolName "pstprobe") {
    $pstprobeSource = "https://raw.githubusercontent.com/abrignoni/DLEAPP/v2026.5.1/scripts/vendor"
    $null = Get-FileFromUri -Uri "$pstprobeSource/pstprobe.py" -FilePath "$TOOLS\pstprobe\pstprobe.py" -Sha256 "1484ae4c244e17e4c70416c16227d31371d27a37a9a08226d11026538f089dbc"
    $null = Get-FileFromUri -Uri "$pstprobeSource/LICENSE-pstprobe" -FilePath "$TOOLS\pstprobe\LICENSE-pstprobe" -Sha256 "b902b89b5b20561c1e7f9d5962fe424cc0b7bfdb9f8074ad7726b78f812e1a9a"
}

$TOOL_DEFINITIONS += @{
    Name = "pstprobe"
    Category = "Files and apps\Email"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\pstprobe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command C:\venv\default\Scripts\python.exe C:\Tools\pstprobe\pstprobe.py --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop\readwrite"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\pstprobe\pstprobe.py"
            Expect = "Python script"
        }
    )
    FileExtensions = @(".pst", ".ost")
    ContextMenu = @(
        @{
            Extension = ".pst"
            Name      = "pstprobe (file information)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\Tools\pstprobe\pstprobe.py info -- $args[0]')
        }
        @{
            Extension = ".pst"
            Name      = "pstprobe (verify checksums)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\Tools\pstprobe\pstprobe.py verify -- $args[0]')
        }
        @{
            Extension = ".ost"
            Name      = "pstprobe (file information)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\Tools\pstprobe\pstprobe.py info -- $args[0]')
        }
        @{
            Extension = ".ost"
            Name      = "pstprobe (verify checksums)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\Tools\pstprobe\pstprobe.py verify -- $args[0]')
        }
    )
    Tags = @("email", "forensics", "data-extraction")
    Notes = "Read-only Outlook PST and OST inspection using the same pstprobe source bundled in DLEAPP v2026.5.1."
    Tips = "Use info for format and node counts, folders for the folder tree, and verify to check the stored CRCs. The Explorer actions display results in Windows Terminal."
    Usage = "python C:\Tools\pstprobe\pstprobe.py <info|folders|verify> <file>"
    SampleCommands = @(
        "python C:\Tools\pstprobe\pstprobe.py info sample.pst"
        "python C:\Tools\pstprobe\pstprobe.py verify sample.pst"
    )
    SampleFiles = @()
    Dependencies = @("python")
    Homepage = "https://github.com/abrignoni/pstprobe"
    Vendor = "abrignoni"
    License = "MIT"
    LicenseUrl = "https://github.com/abrignoni/DLEAPP/blob/v2026.5.1/scripts/vendor/LICENSE-pstprobe"
    PythonVersion = "3.11"
}

# pstwalker
$status = Get-FileFromUri -uri "https://downloads.pstwalker.com/pstwalker-portable" -FilePath ".\downloads\pstwalker.zip" -check "Zip archive data"
if ($status) {
    if (Test-Path -Path "${TOOLS}\pstwalker") {
        Remove-Item -Recurse -Force "${TOOLS}\pstwalker" | Out-Null 2>&1
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\pstwalker.zip" -o"${TOOLS}" | Out-Null
    Start-Sleep -Seconds 3
    Move-Item ${TOOLS}\pstwalker*portable "${TOOLS}\pstwalker"
}

$TOOL_DEFINITIONS += @{
    Name = "PST Walker"
    Homepage = "https://www.pstwalker.com/"
    Vendor = "PST Walker"
    License = "Proprietary (Lite and trial licenses are non-commercial only)"
    LicenseUrl = "https://www.pstwalker.com/licensing-policy.html"
    Category = "Files and apps\Email"

    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\PST Walker.lnk"
            Target   = "`${TOOLS}\pstwalker\PSTWalker.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "PSTWalker.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pst")
    ContextMenu = @(
        @{
            Extension = ".pst"
            Name      = "pstwalker"
            Command   = (New-ExplorerCommand 'C:\Tools\pstwalker\PSTWalker.exe $args[0]')
            Icon      = "C:\Tools\pstwalker\PSTWalker.exe"
        }
    )
    Tags = @("email", "forensics")
    Notes = "PST Walker is a tool for analyzing PST files. The Lite and trial licenses may not be used for commercial purposes."
    Tips = "PST Walker is installed in ${TOOLS}\pstwalker."
    Usage = "PST Walker is a tool for analyzing PST files. It allows you to view and extract data from PST files."
    SampleCommands = @(
        "PSTWalker.exe sample.pst"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    PythonVersion = ""
}

# Win API Search
$status = Get-FileFromUri -uri "https://dennisbabkin.com/php/downloads/WinApiSearch.zip" -FilePath ".\downloads\WinApiSearch.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\WinApiSearch.zip" -Destination "${TOOLS}\WinApiSearch" -Target "${TOOLS}\WinApiSearch"
}

$TOOL_DEFINITIONS += @{
    Name = "Win API Search"
    Homepage = "https://dennisbabkin.com/winapisearch/"
    Vendor = "Dennis Babkin"
    License = "You may use this software for as long as you need it, make as many copies of the downloaded package as required, and distribute it among any people and organizations at no cost."
    LicenseUrl = "https://dennisbabkin.com/winapisearch/#lic"
    Category = "Development"

    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Development\Win API Search.lnk"
            Target   = "`${TOOLS}\WinApiSearch\WinApiSearch64.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\WinApiSearch\WinApiSearch32.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "`${TOOLS}\WinApiSearch\WinApiSearch64.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("reverse-engineering", "windows")
    Notes = "Win API Search is a tool for searching Windows API functions."
    Tips = "Win API Search is installed in ${TOOLS}\WinApiSearch."
    Usage = "Win API Search allows you to search for Windows API functions and view their documentation."
    SampleCommands = @(
        "WinApiSearch.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    PythonVersion = ""
}

# pdfstreamdumper - installed during start
$status = Get-FileFromUri -uri "https://sandsprite.com/CodeStuff/PDFStreamDumper_Setup.exe" -FilePath ".\downloads\pdfstreamdumper.exe" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "PDFStreamDumper"
    Homepage = "https://sandsprite.com/tools.php?id=17"
    Vendor = "Sandsprite"
    License = "Proprietary"
    Category = "Files and apps\PDF"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PDF\pdfstreamdumper install (runs dfirws-install -PDFStreamDumper).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -PDFStreamDumper"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -PDFStreamDumper"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Sandsprite\PDFStreamDumper\PDFStreamDumper.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pdf")
    ContextMenu = @(
        @{
            Extension = ".pdf"
            Name      = "PDFStreamDumper (extract objects)"
            Command   = (New-ExplorerCommand 'C:\Sandsprite\PDFStreamDumper\PDFStreamDumper.exe $args[0] /extract (New-Item -ItemType Directory -Path pdf-objects-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName')
            RequiresInstall = "PDFStreamDumper"
        }
    )
    Tags = @("pdf", "malware-analysis", "javascript")
    Notes = "PDFStreamDumper is a tool for inspecting PDF files."
    Tips = "After installation, the shortcut is replaced with the installed application."
    Usage = "PDFStreamDumper helps analyze PDF structure and embedded streams."
    SampleCommands = @(
        "PDFStreamDumper.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://sandsprite.com/tools.php?id=17"
    PythonVersion = ""
}

# Capa integration with Ghidra - installed during start
$status = Get-FileFromUri -uri "https://raw.githubusercontent.com/mandiant/capa/refs/heads/master/capa/ghidra/plugin/capa_explorer.py" -FilePath ".\downloads\capa_explorer.py" -check "ASCII text"

# Scripts for Cutter
$status = Get-FileFromUri -uri "https://raw.githubusercontent.com/yossizap/x64dbgcutter/master/x64dbgcutter.py" -FilePath ".\downloads\x64dbgcutter.py" -check "ASCII text"
$status = Get-FileFromUri -uri "https://raw.githubusercontent.com/malware-kitten/cutter_scripts/master/scripts/cutter_stackstrings.py" -FilePath ".\downloads\cutter_stackstrings.py" -check "ASCII text"

# Dependence different tools
# Visual Studio 2026 build. Wireshark 5.0 and Stratoshark need 14.52 or later, which the
# Visual Studio 2022 link (vs/17) doesn't have. The 14.x runtime is backward compatible.
$status = Get-FileFromUri -uri "https://aka.ms/vs/18/release/vc_redist.x64.exe" -FilePath ".\downloads\vcredist_18_x64.exe" -check "PE32"
$status = Get-FileFromUri -uri "https://aka.ms/vs/16/release/vc_redist.x86.exe" -FilePath ".\downloads\vcredist_16_x64.exe" -check "PE32"

# Artifacts Exchange for Velociraptor
$status = Get-FileFromUri -uri "https://github.com/Velocidex/velociraptor-docs/raw/gh-pages/exchange/artifact_exchange_v2.zip" -FilePath ".\downloads\artifact_exchange.zip"

$TOOL_DEFINITIONS += @{
    Name = "Velociraptor Artifact Exchange"
    Homepage = "https://github.com/Velocidex/velociraptor-docs/tree/gh-pages/exchange"
    Vendor = "Velocidex"
    Category = "Utilities"
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("forensics", "incident-response")
    Notes = "The artifact exchange is a place for sharing community contributed artifacts for Velociraptor. Simply search below for an artifact that might address your need. If you wish to contribute to the exchange, please click the button to the right. The artifacts are licensed CC BY-NC-SA 4.0, so they may only be used non-commercially."
    Tips = "Community VQL artifacts that extend Velociraptor. Review the VQL before running an artifact on endpoints; many are collection heavy."
    Usage = "Import the artifact zip into Velociraptor (Server Artifacts -> Upload)."
    SampleCommands = @()
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    License = "CC BY-NC-SA 4.0 (non-commercial)"
    LicenseUrl = "https://github.com/Velocidex/velociraptor-docs/blob/master/LICENSE"
    Shortcuts = @()
    PythonVersion = ""
}

# Mail Viewer
$status = Get-FileFromUri -uri "https://www.mitec.cz/files/MailView.zip" -FilePath ".\downloads\mailview.zip" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\mailview.zip" -Destination "${TOOLS}\MailView" -Target "${TOOLS}\MailView"
}

$TOOL_DEFINITIONS += @{
    Name = "Mail Viewer"
    Homepage = "https://www.mitec.cz/mmv.html"
    Vendor = "MiTeC"
    License = "Freeware (private, educational and non-commercial use only)"
    Category = "Files and apps\Email"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\Mail Viewer.lnk"
            Target   = "`${TOOLS}\MailView\MailView.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "MailView"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".eml", ".msg")
    ContextMenu = @(
        foreach ($extension in @(".eml", ".msg")) {
            @{
                Extension = $extension
                Name      = "Mail Viewer"
                Command   = '"C:\Tools\MailView\MailView.exe" "%1"'
            }
        }
    )
    Tags = @("email", "forensics")
    Notes = "Mail Viewer is a tool for viewing email files and mailboxes. Free for private, educational and non-commercial use."
    Tips = "Mail Viewer is installed in ${TOOLS}\MailView."
    Usage = "Use Mail Viewer to inspect emails and mail archives."
    SampleCommands = @(
        "MailView.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.mitec.cz/mmv.html"
    PythonVersion = ""
}

# Volatility Workbench 3
if (Test-ToolIncluded -ToolName "Volatility Workbench 3") {
    $status = Get-FileFromUri -uri "https://www.osforensics.com/downloads/VolatilityWorkbench.zip" -FilePath ".\downloads\volatilityworkbench.zip" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\volatilityworkbench.zip" -Destination "${TOOLS}\VolatilityWorkbench" -Target "${TOOLS}\VolatilityWorkbench"
    }
    $status = Get-FileFromUri -uri "https://downloads.volatilityfoundation.org/volatility3/symbols/linux.zip" -FilePath "${TOOLS}\VolatilityWorkbench\Symbols\linux.zip" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://downloads.volatilityfoundation.org/volatility3/symbols/mac.zip" -FilePath "${TOOLS}\VolatilityWorkbench\Symbols\mac.zip" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://downloads.volatilityfoundation.org/volatility3/symbols/windows.zip" -FilePath "${TOOLS}\VolatilityWorkbench\Symbols\windows.zip" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "Volatility Workbench 3"
    Homepage = "https://www.osforensics.com/tools/volatility-workbench.html"
    Vendor = "OSForensics"
    License = "Freeware"
    Category = "Memory"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Memory\Volatility Workbench 3.lnk"
            Target   = "`${TOOLS}\VolatilityWorkbench\VolatilityWorkbench.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\VolatilityWorkbench\VolatilityWorkbench.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dmp", ".raw", ".vmem", ".img")
    ContextMenuSkipReason = "The memory image and the platform are chosen in the program."
    Tags = @("memory-forensics", "gui")
    Notes = "Volatility Workbench is a GUI for the Volatility memory analysis framework."
    Tips = "Volatility Workbench 3 is installed in ${TOOLS}\VolatilityWorkbench."
    Usage = "Use Volatility Workbench to manage memory images and run Volatility plugins."
    SampleCommands = @(
        "VolatilityWorkbench.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.osforensics.com/tools/volatility-workbench.html"
    PythonVersion = ""
}

# Volatility Workbench 2
if (Test-ToolIncluded -ToolName "Volatility Workbench 2.1") {
    $status = Get-FileFromUri -uri "https://www.osforensics.com/downloads/VolatilityWorkbench-v2.1.zip" -FilePath ".\downloads\volatilityworkbench2.zip" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\volatilityworkbench2.zip" -Destination "${TOOLS}\VolatilityWorkbench2" -Target "${TOOLS}\VolatilityWorkbench2"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Volatility Workbench 2.1"
    Homepage = "https://www.osforensics.com/tools/volatility-workbench.html"
    Vendor = "OSForensics"
    License = "Freeware"
    Category = "Memory"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Memory\Volatility Workbench 2.1.lnk"
            Target   = "`${TOOLS}\VolatilityWorkbench2\VolatilityWorkbench.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\VolatilityWorkbench2\VolatilityWorkbench.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dmp", ".raw", ".vmem", ".img")
    ContextMenuSkipReason = "The memory image and the profile are chosen in the program."
    Tags = @("memory-forensics", "gui")
    Notes = "Volatility Workbench is a GUI for the Volatility memory analysis framework."
    Tips = "Volatility Workbench 2.1 is installed in ${TOOLS}\VolatilityWorkbench2."
    Usage = "Use Volatility Workbench to manage memory images and run Volatility plugins."
    SampleCommands = @(
        "VolatilityWorkbench.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.osforensics.com/tools/volatility-workbench.html"
    PythonVersion = ""
}

# Volatility Workbench 2 Profiles
if (Test-ToolIncluded -ToolName "Volatility Workbench 2.1") {
    $status = Get-FileFromUri -uri "https://www.osforensics.com/downloads/Collection.zip" -FilePath ".\downloads\volatilityworkbench2profiles.zip" -check "Zip archive data"
}

# Nirsoft tools
New-Item -Path "${TOOLS}\nirsoft" -ItemType Directory -Force | Out-Null
if (Test-Path -Path "${TOOLS}\ntemp") {
    Remove-Item -Recurse -Force "${TOOLS}\ntemp" | Out-Null 2>&1
}

$status = Get-FileFromUri -uri "https://www.nirsoft.net/utils/lastactivityview.zip" -FilePath ".\downloads\lastactivityview.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\lastactivityview.zip" -o"${TOOLS}\ntemp" | Out-Null
    if (Test-Path -Path ${TOOLS}\ntemp\readme.txt) {
        Copy-Item "${TOOLS}\ntemp\readme.txt" "${TOOLS}\ntemp\lastactivityview.txt"
    }
    Copy-Item ${TOOLS}\ntemp\* "${TOOLS}\nirsoft"
    Remove-Item -Recurse -Force "${TOOLS}\ntemp" | Out-Null 2>&1
}

$status = Get-FileFromUri -uri "https://www.nirsoft.net/utils/iecv.zip" -FilePath ".\downloads\iecookiesview.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\iecookiesview.zip" -o"${TOOLS}\ntemp" | Out-Null
    if (Test-Path -Path ${TOOLS}\ntemp\readme.txt) {
        Copy-Item "${TOOLS}\ntemp\readme.txt" "${TOOLS}\ntemp\iecookiesview.txt"
    }
    Copy-Item ${TOOLS}\ntemp\* "${TOOLS}\nirsoft"
    Remove-Item -Recurse -Force "${TOOLS}\ntemp" | Out-Null 2>&1
}

$status = Get-FileFromUri -uri "https://www.nirsoft.net/utils/mzcv-x64.zip" -FilePath ".\downloads\MZCookiesView.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\MZCookiesView.zip" -o"${TOOLS}\ntemp" | Out-Null
    if (Test-Path -Path "${TOOLS}\ntemp\readme.txt") {
        Copy-Item "${TOOLS}\ntemp\readme.txt" "${TOOLS}\ntemp\MZCookiesView.txt"
    }
    Copy-Item ${TOOLS}\ntemp\* "${TOOLS}\nirsoft"
    Remove-Item -Recurse -Force "${TOOLS}\ntemp" | Out-Null 2>&1
}

$status = Get-FileFromUri -uri "https://www.nirsoft.net/utils/chromecacheview.zip" -FilePath ".\downloads\chromecacheview.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\chromecacheview.zip" -o"${TOOLS}\ntemp" | Out-Null
    if (Test-Path -Path "${TOOLS}\ntemp\readme.txt") {
        Copy-Item "${TOOLS}\ntemp\readme.txt" "${TOOLS}\ntemp\chromecacheview.txt"
    }
    Copy-Item ${TOOLS}\ntemp\* "${TOOLS}\nirsoft"
Remove-Item -Recurse -Force "${TOOLS}\ntemp" | Out-Null 2>&1
}

$status = Get-FileFromUri -uri "https://www.nirsoft.net/utils/mzcacheview.zip" -FilePath ".\downloads\mzcacheview.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\mzcacheview.zip" -o"${TOOLS}\ntemp" | Out-Null
    if (Test-Path -Path ${TOOLS}\ntemp\readme.txt) {
        Copy-Item "${TOOLS}\ntemp\readme.txt" "${TOOLS}\ntemp\mzcacheview.txt"
    }
    Copy-Item ${TOOLS}\ntemp\* "${TOOLS}\nirsoft"
    Remove-Item -Recurse -Force "${TOOLS}\ntemp" | Out-Null 2>&1
}

$status = Get-FileFromUri -uri "https://www.nirsoft.net/utils/iecacheview.zip" -FilePath ".\downloads\iecacheview.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\iecacheview.zip" -o"${TOOLS}\ntemp" | Out-Null
    if (Test-Path -Path "${TOOLS}\ntemp\readme.txt") {
        Copy-Item "${TOOLS}\ntemp\readme.txt" "${TOOLS}\ntemp\iecacheview.txt"
    }
    Copy-Item ${TOOLS}\ntemp\* "${TOOLS}\nirsoft"
    Remove-Item -Recurse -Force "${TOOLS}\ntemp" | Out-Null
}

$status = Get-FileFromUri -uri "https://www.nirsoft.net/utils/browsinghistoryview-x64.zip" -FilePath ".\downloads\browsinghistoryview.zip" -check "Zip archive data"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\browsinghistoryview.zip" -o"${TOOLS}\ntemp" | Out-Null
    if (Test-Path -Path "${TOOLS}\ntemp\readme.txt") {
        Copy-Item "${TOOLS}\ntemp\readme.txt" "${TOOLS}\ntemp\browsinghistoryview.txt"
    }
    Copy-Item ${TOOLS}\ntemp\* "${TOOLS}\nirsoft"
    Remove-Item -Recurse -Force "${TOOLS}\ntemp" | Out-Null 2>&1
}

if (Test-Path -Path "${TOOLS}\nirsoft\readme.txt") {
    Remove-Item -Force "${TOOLS}\nirsoft\readme.txt" | Out-Null 2>&1
}

$TOOL_DEFINITIONS += @{
    Name = "NirSoft Browser Utilities"
    Homepage = "https://www.nirsoft.net/"
    Vendor = "NirSoft"
    License = "Freeware"
    Category = "Files and apps\Browser"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\BrowsingHistoryView.lnk"
            Target   = "`${TOOLS}\nirsoft\BrowsingHistoryView.exe"
            Args     = ""
            Icon     = "`${TOOLS}\nirsoft\BrowsingHistoryView.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\ChromeCacheView.lnk"
            Target   = "`${TOOLS}\nirsoft\ChromeCacheView.exe"
            Args     = ""
            Icon     = "`${TOOLS}\nirsoft\ChromeCacheView.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\IECacheView.lnk"
            Target   = "`${TOOLS}\nirsoft\IECacheView.exe"
            Args     = ""
            Icon     = "`${TOOLS}\nirsoft\IECacheView.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\LastActivityView.lnk"
            Target   = "`${TOOLS}\nirsoft\LastActivityView.exe"
            Args     = ""
            Icon     = "`${TOOLS}\nirsoft\LastActivityView.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\MZCacheView.lnk"
            Target   = "`${TOOLS}\nirsoft\MZCacheView.exe"
            Args     = ""
            Icon     = "`${TOOLS}\nirsoft\MZCacheView.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\MZCookiesView.lnk"
            Target   = "`${TOOLS}\nirsoft\mzcv.exe"
            Args     = ""
            Icon     = "`${TOOLS}\nirsoft\mzcv.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\nirsoft\BrowsingHistoryView.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\Tools\nirsoft\ChromeCacheView.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\Tools\nirsoft\IECacheView.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\Tools\nirsoft\iecv.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\Tools\nirsoft\LastActivityView.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\Tools\nirsoft\MZCacheView.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\Tools\nirsoft\mzcv.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db", ".sqlite")
    ContextMenuSkipReason = "Collection of separate utilities requiring a choice of operation."
    Tags = @("browser-forensics", "artifact-extraction")
    Notes = "NirSoft browser utilities for cache and history analysis."
    Tips = "Tools are installed in ${TOOLS}\nirsoft."
    Usage = "Use these utilities to inspect browser artifacts."
    SampleCommands = @(
        "N/A"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.nirsoft.net/"
    PythonVersion = ""
}

# Get winpmem
$status = Get-FileFromUri -uri "https://github.com/Velocidex/c-aff4/raw/master/tools/pmem/resources/winpmem/winpmem_64.sys" -FilePath ".\downloads\winpmem_64.sys" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "winpmem"
    Homepage = "https://github.com/Velocidex/c-aff4"
    Vendor = "Velocidex"
    License = "Apache License 2.0"
    Category = "Memory"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\downloads\winpmem_64.sys"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".raw", ".aff4")
    ContextMenuSkipReason = "Collects memory from a live machine. A memory image is output."
    Tags = @("memory-forensics", "acquisition")
    Notes = "winpmem is a Windows memory acquisition driver."
    Tips = "The driver is downloaded to C:\downloads."
    Usage = "Use winpmem with compatible acquisition tools."
    SampleCommands = @(
        "N/A"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/Velocidex/c-aff4/blob/master/LICENSE"
    PythonVersion = ""
}

# Binary Ninja - manual installation
if (Test-ToolIncluded -ToolName "Binary Ninja") {
    $status = Get-FileFromUri -uri "https://cdn.binary.ninja/installers/binaryninja_free_win64.exe" -FilePath ".\downloads\binaryninja.exe" -check "PE32"
}

$TOOL_DEFINITIONS += @{
    Name = "Binary Ninja"
    Homepage = "https://binary.ninja/"
    Vendor = "Vector 35"
    License = "Proprietary (free edition, non-commercial use only)"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\Binary Ninja (runs dfirws-install -BinaryNinja).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -BinaryNinja"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -BinaryNinja"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Users\WDAGUtilityAccount\AppData\Local\Programs\Vector35\BinaryNinja\binaryninja.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf", ".bin", ".so", ".dylib")
    ContextMenuSkipReason = "The installer registers its own file associations."
    Tags = @("reverse-engineering", "disassembler", "decompiler")
    Notes = "Binary Ninja is a reverse engineering platform. The free edition is licensed for non-commercial purposes only."
    Tips = "After installation, the shortcut is replaced with the installed application."
    Usage = "Use Binary Ninja to analyze binaries."
    SampleCommands = @(
        "binaryninja.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://docs.binary.ninja/about/license/free.html"
    PythonVersion = ""
}

# gpg4win
$status = Get-FileFromUri -uri "https://files.gpg4win.org/gpg4win-latest.exe" -FilePath ".\downloads\gpg4win.exe" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "Gpg4win"
    Homepage = "https://www.gpg4win.org/"
    Vendor = "Gpg4win Project"
    License = "Open source"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\gpg4win (runs dfirws-install -Gpg4win).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Gpg4win"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Gpg4win"
    Verify = @(
        @{
            Type = "command"
            Name = "gpg"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".gpg", ".asc", ".pgp", ".sig")
    # Added to the right-click menu by dfirws-install.ps1 -Gpg4win.
    ContextMenu = @(
        foreach ($gpgExtension in @(".gpg", ".asc", ".pgp", ".sig")) {
            @{
                Extension       = $gpgExtension
                Name            = "Kleopatra (decrypt/verify)"
                Command         = "`"C:\Program Files\Gpg4win\bin\kleopatra.exe`" --decrypt-verify `"%1`""
                Icon            = "C:\Program Files\Gpg4win\bin\kleopatra.exe"
                RequiresInstall = "Gpg4win"
            }
        }
    )
    Tags = @("encryption", "cryptography")
    Notes = "Gpg4win provides GnuPG and related tools for Windows."
    Tips = "After installation, the shortcut is replaced with the installed application."
    Usage = "Gpg4win includes GPG, Kleopatra, and other tools for encryption and signing."
    SampleCommands = @(
        "gpg --version"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.gpg4win.org/license.html"
    PythonVersion = ""
}

# Tor browser
if (Test-ToolIncluded -ToolName "Tor Browser") {
    $TorBrowserUrl = Get-DownloadUrlFromPage -Url "https://download.torproject.org/tor-browser-for-desktop/" -RegEx 'https://dist\.[^"]+exe'
    $status = Get-FileFromUri -uri "$TorBrowserUrl" -FilePath ".\downloads\torbrowser.exe" -check "PE32"
}

$TOOL_DEFINITIONS += @{
    Name = "Tor Browser"
    Homepage = "https://www.torproject.org/"
    Vendor = "Tor Project"
    License = "Open source"
    Category = "Utilities\Browsers"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Browsers\Tor Browser (runs dfirws-install -Tor).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Tor"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Tor"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Users\WDAGUtilityAccount\Desktop\Tor Browser\Browser\firefox.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".html", ".htm")
    ContextMenuSkipReason = "Do not open untrusted evidence as active web content."
    Tags = @("browser", "network")
    Notes = "Tor Browser is a privacy-focused web browser based on Firefox."
    Tips = "Only useful in the network sandbox. After installation, the shortcut is replaced with the installed application."
    Usage = "Tor Browser routes traffic through the Tor network for privacy."
    SampleCommands = @(
        "firefox.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @("online")
    LicenseUrl = "https://gitlab.torproject.org/tpo/applications/tor-browser/-/blob/HEAD/LICENSE"
    PythonVersion = ""
}

# DCode
$DCodeUrl = Get-DownloadUrlFromPage -Url "https://www.digital-detective.net/dcode/" -RegEx "https://www.digital-detective.net/download/download[^']+"
$status = Get-FileFromUri -uri "${DCodeURL}" -FilePath ".\downloads\dcode.zip" -check "Zip archive data"
if ($status) {
    if (Test-Path -Path ${SETUP_PATH}\dcode) {
        Remove-Item -Recurse -Force ${SETUP_PATH}\dcode | Out-Null 2>&1
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\dcode.zip" -o"${SETUP_PATH}\dcode" | Out-Null
    Start-Sleep -Seconds 3
    Move-Item ${SETUP_PATH}\dcode\Dcode-* "${SETUP_PATH}\dcode\dcode.exe" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "DCode"
    Homepage = "https://www.digital-detective.net/dcode/"
    Vendor = "Digital Detective"
    License = "Proprietary"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\DCode (runs dfirws-install -DCode).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -DCode"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -DCode"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Program Files (x86)\Digital Detective\DCode v5\DCode.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("metadata", "forensics", "decoding")
    Notes = "DCode is a date/time conversion and analysis tool."
    Tips = "After installation, the shortcut is replaced with the installed application."
    Usage = "DCode helps convert and analyze timestamps across formats and timezones."
    SampleCommands = @(
        "DCode.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.digital-detective.net/dcode/"
    PythonVersion = ""
}

# Veracrypt - manual installation
if (Test-ToolIncluded -ToolName "VeraCrypt") {
    $VeracryptUrl = Get-DownloadUrlFromPage -Url "https://www.veracrypt.fr/en/Downloads.html" -RegEx 'https://[^"]+VeraCrypt_Setup[^"]+.msi'
    $status = Get-FileFromUri -uri "${VeracryptUrl}" -FilePath ".\downloads\veracrypt.msi" -check "Composite Document File V2 Document"
}

$TOOL_DEFINITIONS += @{
    Name = "VeraCrypt"
    Homepage = "https://www.veracrypt.fr/"
    Vendor = "IDRIX"
    License = "VeraCrypt License"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\veracrypt (runs dfirws-install -Veracrypt).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Veracrypt"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Veracrypt"
    Verify = @(
        @{
            Type = "command"
            Name = "veracrypt"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".hc", ".tc")
    ContextMenuSkipReason = "Mounting requires deliberate device and access settings."
    Tags = @("encryption", "disk-forensics")
    Notes = "VeraCrypt is a disk encryption tool."
    Tips = "After installation, the shortcut is replaced with the installed application."
    Usage = "VeraCrypt enables encrypted containers and full-disk encryption."
    SampleCommands = @(
        "VeraCrypt.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.veracrypt.fr/"
    PythonVersion = ""
}

# Microsoft OpenJDK 21 - installed during start (required by Neo4j 2025.x)
$MicrosoftJDKUrl = get-downloadUrlFromPage -url "https://learn.microsoft.com/en-us/java/openjdk/download" -RegEx 'https://aka.ms/download-jdk/microsoft-jdk-21\.[.0-9]+(-[0-9]+)?-windows-x64\.msi'
$status = Get-FileFromUri -uri "${MicrosoftJDKUrl}" -FilePath ".\downloads\microsoft-jdk-21.msi" -CheckURL "Yes" -check "Composite Document File V2 Document"

$TOOL_DEFINITIONS += @{
    Name = "Microsoft OpenJDK 21"
    Homepage = "https://learn.microsoft.com/en-us/java/openjdk/download"
    Vendor = "Microsoft"
    License = "GPLv2 with Classpath Exception"
    LicenseUrl = "https://openjdk.org/legal/gplv2+ce.html"
    Category = "Development"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("java", "runtime")
    Notes = "Microsofts OpenJDK 21"
    Tips = "Installed for tools that require the Microsoft build of OpenJDK. Amazon Corretto is the default java on PATH."
    Usage = "Run with the full path when a tool requires this JDK."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = ""
}

# https://neo4j.com/deployment-center/#community - Neo4j - installed during start
if (Test-ToolIncluded -ToolName "Neo4j") {
    $NeoVersionString = Get-DownloadUrlFromPage -Url "https://neo4j.com/deployment-center/#community" -RegEx 'release=(2[^&]+)&flavour=winzip'
    $NeoVersion = $NeoVersionString -replace 'release=', '' -replace '&flavour=winzip', ''
    $status = Get-FileFromUri -uri "https://neo4j.com/artifact.php?name=neo4j-community-${NeoVersion}-windows.zip" -FilePath ".\downloads\neo4j.zip" -CheckURL "Yes" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "Neo4j"
    Homepage = "https://neo4j.com/"
    Vendor = "Neo4j"
    License = "Neo4j Community License"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\Neo4j (runs dfirws-install -Neo4j).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Neo4j"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Neo4j"
    Verify = @(
        @{
            Type = "command"
            Name = "neo4j"
            Expect = "ASCII"
        }
    )
    FileExtensions = @()
    Tags = @("database", "graph", "visualization")
    Notes = "Neo4j is a graph database."
    Tips = "After installation, the shortcut is replaced with the installed application. Log in as neo4j with the password neo4jneo4j (Neo4j requires at least 8 characters)."
    Usage = "Neo4j stores data as nodes and relationships for graph analysis."
    SampleCommands = @(
        "neo4j.bat console"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://neo4j.com/licensing/"
    PythonVersion = ""
}

# recbin
$status = Get-FileFromUri -uri "https://github.com/keydet89/Tools/raw/refs/heads/master/exe/recbin.exe" -FilePath ".\downloads\recbin.exe" -check "PE32"
if ($status) {
    if (Test-Path -Path "${TOOLS}\bin\recbin.exe") {
        Remove-Item -Force "${TOOLS}\bin\recbin.exe" | Out-Null 2>&1
    }
    Copy-Item ".\downloads\recbin.exe" "${TOOLS}\bin\recbin.exe"
}
# recbin.exe needs this library
$status = Get-FileFromUri -uri "https://github.com/keydet89/Tools/raw/refs/heads/master/exe/p2x5124.dll" -FilePath ".\downloads\p2x5124.dll" -check "PE32"
if ($status) {
    Copy-Item ".\downloads\p2x5124.dll" "${TOOLS}\bin\p2x5124.dll" -Force
}

$TOOL_DEFINITIONS += @{
    Name = "recbin"
    Homepage = "https://github.com/keydet89/Tools"
    Vendor = "keydet89"
    License = "Unspecified"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\recbin (Parse Windows Recycle Bin INFO2 & `$Ixxxxx files in binary mode).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command recbin.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\bin\recbin.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".bin")
    ContextMenuSkipReason = 'INFO2 and $I files have no file extension of their own.'
    Tags = @("binary-analysis", "carving")
    Notes = "recbin parses Windows Recycle Bin files."
    Tips = "recbin is installed in ${TOOLS}\bin."
    Usage = "Use recbin to parse `$I` and INFO2 files."
    SampleCommands = @(
        "recbin.exe -f INFO2"
        "recbin.exe -c -f `$IABC123.txt"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/keydet89/Tools"
    PythonVersion = ""
}

# capa Explorer web
if (Test-ToolIncluded -ToolName "capa Explorer Web") {
    $status = Get-FileFromUri -uri "https://mandiant.github.io/capa/explorer/capa-explorer-web.zip" -FilePath ".\downloads\capa-explorer-web.zip" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\capa-explorer-web.zip" -Destination "${TOOLS}" -Target "${TOOLS}\capa-explorer-web"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "capa Explorer Web"
    Homepage = "https://mandiant.github.io/capa/"
    Vendor = "Mandiant"
    License = "Apache License 2.0"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\capa Explorer Web.lnk"
            Target   = "`${TOOLS}\capa-explorer-web\index.html"
            Args     = ""
            Icon     = "`${TOOLS}\capa\capa.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\capa-explorer-web\index.html"
            Expect = "HTML"
        }
    )
    FileExtensions = @(".exe", ".dll")
    ContextMenuSkipReason = "A web page where the JSON result from capa is opened in the browser."
    Tags = @("malware-analysis", "visualization")
    Notes = "capa Explorer Web is a web UI for exploring capa results."
    Tips = "Open the HTML file in a browser."
    Usage = "Use it to explore capa output."
    SampleCommands = @(
        "index.html"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/mandiant/capa/blob/master/LICENSE.txt"
    PythonVersion = ""
}

# https://www.libreoffice.org/ - LibreOffice - installed during start
if (Test-ToolIncluded -ToolName "LibreOffice") {
    $LibreOfficeVersion = Get-DownloadUrlFromPage -Url "https://www.libreoffice.org/download" -RegEx 'https://[^"]+x86-64.msi'
    $status = Get-FileFromUri -uri ${LibreOfficeVersion} -FilePath ".\downloads\LibreOffice.msi" -CheckURL "Yes" -check "Composite Document File V2 Document"
}

$TOOL_DEFINITIONS += @{
    Name = "LibreOffice"
    Homepage = "https://www.libreoffice.org/"
    Vendor = "The Document Foundation"
    License = "Mozilla Public License 2.0"
    Category = "Files and apps\Office"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\LibreOffice (runs dfirws-install -LibreOffice).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -LibreOffice"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -LibreOffice"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Program Files\LibreOffice\program\soffice.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx", ".odt", ".ods", ".odp")
    ContextMenuSkipReason = "The installer registers its own file associations."
    Tags = @("office", "viewer")
    Notes = "LibreOffice is a free and open-source office suite."
    Tips = "After installation, the shortcut is replaced with the installed application."
    Usage = "LibreOffice provides Writer, Calc, Impress, and other office tools."
    SampleCommands = @(
        "soffice.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.libreoffice.org/about-us/licenses/"
    PythonVersion = ""
}

# https://npcap.com/#download - Npcap - available for manual installation
$NpcapVersion = Get-DownloadUrlFromPage -Url "https://npcap.com/" -RegEx 'dist/npcap-[.0-9]+.exe'
$status = Get-FileFromUri -uri "https://npcap.com/${NpcapVersion}" -FilePath ".\downloads\npcap.exe" -CheckURL "Yes" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "Npcap"
    Homepage = "https://npcap.com/"
    Vendor = "Nmap Project"
    License = "Npcap License"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenuSkipReason = "Shared runtime, driver or font dependency."
    Tags = @("network-analysis", "pcap")
    Notes = "Npcap packet capture driver installer."
    Tips = "This is a manual install."
    Usage = "Install Npcap to enable packet capture tools."
    SampleCommands = @(
        "npcap.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/nmap/npcap/blob/master/LICENSE"
    PythonVersion = ""
}

# https://www.sqlite.org/download.html - SQLite
$SQLiteVersion = Get-DownloadUrlFromPage -Url "https://sqlite.org/download.html" -RegEx '[0-9]+/sqlite-tools-win-x64-[^"]+.zip'
$status = Get-FileFromUri -uri "https://sqlite.org/${SQLiteVersion}" -FilePath ".\downloads\sqlite.zip" -CheckURL "Yes"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\sqlite.zip" -Destination "${TOOLS}\sqlite" -Target "${TOOLS}\sqlite"
}

$TOOL_DEFINITIONS += @{
    Name = "SQLite Tools"
    Homepage = "https://sqlite.org/download.html"
    Vendor = "SQLite"
    License = "Public Domain"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\sqlite3_analyzer (Analyze the SQLite3 database file and report detailing size and storage efficiency).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sqlite3_analyzer"
            Icon     = "`${TOOLS}\sqlite\sqlite3.exe"
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "sqldiff"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "sqlite3"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db", ".sqlite", ".sqlite3")
    ContextMenu = @(
        foreach ($extension in @(".db", ".sqlite", ".sqlite3")) {
            @{
                Extension = $extension
                Name      = "SQLite (list tables)"
                Command   = (New-ExplorerCommand 'C:\Tools\sqlite\sqlite3.exe -readonly $args[0] ''.tables''')
            }
            @{
                Extension = $extension
                Name      = "SQLite (show schema)"
                Command   = (New-ExplorerCommand 'C:\Tools\sqlite\sqlite3.exe -readonly $args[0] ''.schema''')
            }
            @{
                Extension = $extension
                Name      = "SQLite (open read-only)"
                Command   = (New-ExplorerCommand 'C:\Tools\sqlite\sqlite3.exe -readonly $args[0]')
            }
        }
    )
    Tags = @("database", "sqlite", "cli")
    Notes = "SQLite command-line tools."
    Tips = "Tools are installed in ${TOOLS}\sqlite."
    Usage = "Use sqlite3 and companion tools to inspect SQLite databases."
    SampleCommands = @(
        "sqlite3 --help"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://sqlite.org/copyright.html"
    PythonVersion = ""
}

# https://github.com/simsong/bulk_extractor - bulk_extractor
$digitalcorpora_url = "https://digitalcorpora.s3.amazonaws.com/downloads/bulk_extractor/bulk_extractor-2.0.0-windows.zip"
$status = Get-FileFromUri -uri "${digitalcorpora_url}" -FilePath ".\downloads\bulk_extractor.zip" -CheckURL "Yes" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\bulk_extractor.zip" -Destination "${TOOLS}\bulk_extractor" -Target "${TOOLS}\bulk_extractor"
}

$TOOL_DEFINITIONS += @{
    Name = "bulk_extractor"
    Homepage = "https://github.com/simsong/bulk_extractor"
    Vendor = "Digital Corpora"
    License = "Open source"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\bulk_extractor64.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command bulk_extractor64.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "bulk_extractor64"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dd", ".raw", ".E01", ".img")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Disk and filesystem"
            Name      = "bulk_extractor (recursive features)"
            Command   = (New-ExplorerCommand 'C:\Tools\bulk_extractor\win64\bulk_extractor64.exe -R -o features-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) $args[0]')
        }
        foreach ($extension in @(".dd", ".raw", ".E01", ".img")) {
            @{
                Extension = $extension
                Name      = "bulk_extractor (extract features)"
                Command   = (New-ExplorerCommand 'C:\Tools\bulk_extractor\win64\bulk_extractor64.exe -o features-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) $args[0]')
            }
        }
    )
    Tags = @("forensics", "carving", "data-extraction")
    Notes = "bulk_extractor extracts features such as email addresses and URLs from disk images."
    Tips = "bulk_extractor is installed in ${TOOLS}\bulk_extractor."
    Usage = "Use bulk_extractor for bulk feature extraction from disk images and files."
    SampleCommands = @(
        "bulk_extractor64.exe -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/simsong/bulk_extractor/blob/main/LICENSE.md"
    PythonVersion = ""
}

# https://cert.at/en/downloads/software/software-densityscout - DensityScout
$densityscout_url = Get-DownloadUrlFromPage -url "https://cert.at/en/downloads/software/software-densityscout" -RegEx '[^"]+windows.zip'
$status = Get-FileFromUri -uri "${densityscout_url}" -FilePath ".\downloads\DensityScout.zip" -CheckURL "Yes" -check "Zip archive data"
if ($status) {
    if (Test-Path -Path "${TOOLS}\bin\densityscout.exe") {
        Remove-Item -Recurse -Force "${TOOLS}\bin\densityscout.exe" | Out-Null 2>&1
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\DensityScout.zip" -o"${TOOLS}" | Out-Null
    Start-Sleep -Seconds 3
    Move-Item "${TOOLS}\win64\densityscout.exe" "${TOOLS}\bin\densityscout.exe"
}

$TOOL_DEFINITIONS += @{
    Name = "DensityScout"
    Homepage = "https://cert.at/en/downloads/software/software-densityscout"
    Vendor = "CERT.at"
    License = "ISC"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\densityscout (calculates density (like entropy)).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command densityscout -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "densityscout"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".bin")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Scan"
            Name      = "DensityScout (recursive density report)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\densityscout.exe -r -d -o density-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).txt $args[0]')
        }
    )
    Tags = @("malware-analysis", "entropy-analysis")
    Notes = "DensityScout calculates file entropy and density."
    Tips = "DensityScout is installed in ${TOOLS}\bin."
    Usage = "Use DensityScout to compute entropy-like metrics on files."
    SampleCommands = @(
        "densityscout -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.cert.at/en/downloads/software/software-densityscout"
    PythonVersion = ""
}

# NetworkMiner
if (Test-ToolIncluded -ToolName "NetworkMiner") {
    $status = Get-FileFromUri -uri "https://www.netresec.com/?download=NetworkMiner" -FilePath ".\downloads\NetworkMiner.zip" -CheckURL "Yes" -check "Zip archive data"
    if ($status) {
        if (Test-Path -Path "${TOOLS}\NetworkMiner") {
            Remove-Item -Recurse -Force "${TOOLS}\NetworkMiner" | Out-Null 2>&1
        }
        & $SEVENZIP x -aoa "${SETUP_PATH}\NetworkMiner.zip" -o"${TOOLS}" | Out-Null
        Move-Item ${TOOLS}\NetworkMiner_* "${TOOLS}\NetworkMiner"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "NetworkMiner"
    Homepage = "https://www.netresec.com/?page=NetworkMiner"
    Vendor = "Netresec"
    License = "free edition"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\NetworkMiner.lnk"
            Target   = "`${TOOLS}\NetworkMiner\NetworkMiner.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\NetworkMiner\NetworkMiner.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap")
    ContextMenu = @(
        @{
            Extension = ".pcap"
            Name      = "NetworkMiner"
            Command   = "`"C:\Tools\NetworkMiner\NetworkMiner.exe`" `"%1`""
            Icon      = "C:\Tools\NetworkMiner\NetworkMiner.exe"
        }
    )
    Tags = @("network-analysis", "pcap")
    Notes = "NetworkMiner is an open source network forensics tool that extracts artifacts, such as files, images, emails and passwords, from captured network traffic in PCAP files."
    Tips = "Extracts files, images, credentials, sessions and host details from PCAPs passively. TLS traffic must be decrypted first, for example with PolarProxy. NetworkMiner Free opens PCAP files. Convert PCAPNG captures to PCAP first."
    Usage = "GUI: start from the desktop shortcut and open a PCAP file."
    SampleCommands = @()
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.netresec.com/?page=NetworkMiner"
    PythonVersion = ""
}

if (Test-ToolIncluded -ToolName "PolarProxy") {
    $status = Get-FileFromUri -uri "https://www.netresec.com/?download=PolarProxy_win-x64" -FilePath ".\downloads\PolarProxy.zip" -CheckURL "Yes" -check "Zip archive data"
    if ($status) {
        if (Test-Path -Path "${TOOLS}\PolarProxy") {
            Remove-Item -Recurse -Force "${TOOLS}\PolarProxy" | Out-Null 2>&1
        }
        & $SEVENZIP x -aoa "${SETUP_PATH}\PolarProxy.zip" -o"${TOOLS}\PolarProxy" | Out-Null
        Move-Item ${TOOLS}\PolarProxy_* "${TOOLS}\PolarProxy"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "PolarProxy"
    Homepage = "https://www.netresec.com/?page=PolarProxy"
    Vendor = "Netresec"
    License = "free edition, CC BY-ND 4.0"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\PolarProxy.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${TOOLS}\PolarProxy\PolarProxy.exe"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\PolarProxy\PolarProxy.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenuSkipReason = "Network service configured for a running analysis session."
    Tags = @("network-analysis", "pcap", "decryption")
    Notes = "PolarProxy is a transparent TLS and SSL inspection proxy created for incident responders, malware analysts and security researchers."
    Tips = "Transparent TLS proxy that writes decrypted traffic as PCAP for Wireshark and NetworkMiner. Install its root CA in the client you are inspecting and use the network enabled sandbox when the client needs internet."
    Usage = "PolarProxy.exe -p 10443,80,443 -w C:\Users\WDAGUtilityAccount\Desktop\readwrite\decrypted.pcap"
    SampleCommands = @(
        "C:\Tools\PolarProxy\PolarProxy.exe -p 10443,80,443 -w decrypted.pcap"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.netresec.com/?page=PolarProxy"
    PythonVersion = ""
}

# https://nmap.org/download.html - Nmap
$nmap_url = Get-DownloadUrlFromPage -url "https://nmap.org/download.html" -RegEx 'https[^"]+setup.exe'
$status = Get-FileFromUri -uri "${nmap_url}" -FilePath ".\downloads\nmap.exe" -CheckURL "Yes" -check "PE32"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\nmap.exe" -Destination "${TOOLS}\nmap" -Target "${TOOLS}\nmap"
}

$TOOL_DEFINITIONS += @{
    Name = "Nmap"
    Homepage = "https://nmap.org/"
    Vendor = "Nmap Project"
    License = "Nmap Public Source License"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\nmap\nmap.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "`${TOOLS}\nmap\ncat.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("network-analysis", "security-testing", "osint")
    Notes = "Nmap is a network exploration and security auditing tool."
    Tips = "Nmap is installed in ${TOOLS}\nmap."
    Usage = "Use Nmap to scan hosts and services."
    SampleCommands = @(
        "nmap --help"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://nmap.org/npsl/"
    PythonVersion = ""
}

# https://flatassembler.net/download.php - FASM
$flatassembler_version = Get-DownloadUrlFromPage -url "https://flatassembler.net/download.php" -RegEx 'fasmw[^"]+zip'
# Without this guard an empty match downloads the site's front page as fasm.zip.
$status = $false
if ("$flatassembler_version" -ne "") {
    $status = Get-FileFromUri -uri "https://flatassembler.net/${flatassembler_version}" -FilePath ".\downloads\fasm.zip" -CheckURL "Yes" -check "Zip archive data"
}
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\fasm.zip" -Destination "${TOOLS}\fasm" -Target "${TOOLS}\fasm"
}

$TOOL_DEFINITIONS += @{
    Name = "FASM"
    Homepage = "https://flatassembler.net/"
    Vendor = "Flat Assembler"
    License = "Freeware"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\fasm.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command fasm.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "FASM"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".asm")
    ContextMenuSkipReason = "Assembler requires a deliberate build target."
    Tags = @("reverse-engineering", "cli")
    Notes = "FASM is a fast assembler for x86 and x86-64 architectures."
    Tips = "FASM is installed in ${TOOLS}\fasm."
    Usage = "Use FASM to assemble x86/x64 source code."
    SampleCommands = @(
        "fasm.exe -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/tgrysztar/fasm/blob/master/LICENSE.TXT"
    PythonVersion = ""
}

# Terminal for Windows - automatically installed during start
$status = Get-FileFromUri -uri "https://aka.ms/terminal-canary-zip-x64" -FilePath ".\downloads\terminal.zip" -CheckURL "Yes" -check "Zip archive data"

$TOOL_DEFINITIONS += @{
    Name = "Windows Terminal (Canary)"
    Homepage = "https://aka.ms/terminal"
    Vendor = "Microsoft"
    License = "MIT License"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("terminal", "shell")
    Notes = "Windows Terminal Canary package."
    Tips = "This is downloaded during setup."
    Usage = "Use Windows Terminal for shell access."
    SampleCommands = @(
        "wt.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/microsoft/terminal/blob/main/LICENSE"
    PythonVersion = ""
}

# https://procdot.com/downloadprocdotbinaries.htm - Procdot
if (Test-ToolIncluded -ToolName "ProcDOT") {
    $procdot_path = Get-DownloadUrlFromPage -url "https://procdot.com/downloadprocdotbinaries.htm" -RegEx 'download[^"]+windows.zip'
    $status = Get-FileFromUri -uri "https://procdot.com/${procdot_path}" -FilePath ".\downloads\procdot.zip" -CheckURL "Yes" -check "Zip archive data"
    if ($status) {
        if (Test-Path -Path "${TOOLS}\procdot") {
            Remove-Item -Recurse -Force "${TOOLS}\procdot" | Out-Null 2>&1
        }
        & $SEVENZIP x -pprocdot -aoa "${SETUP_PATH}\procdot.zip" -o"${TOOLS}\procdot" | Out-Null
    }
}

$TOOL_DEFINITIONS += @{
    Name = "ProcDOT"
    Homepage = "https://procdot.com/"
    Vendor = "ProcDOT"
    License = "ISC"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\procdot.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command procdot.exe"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\procdot\win64\procdot.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".csv", ".log")
    ContextMenuSkipReason = "Needs both a Process Monitor CSV file and a packet capture."
    Tags = @("malware-analysis", "visualization", "dynamic-analysis")
    Notes = "ProcDOT is a visual malware analysis tool for process, file, and network activity."
    Tips = "ProcDOT is installed in ${TOOLS}\procdot."
    Usage = "Use ProcDOT to visualize procmon logs."
    SampleCommands = @(
        "procdot.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.procdot.com/faqs.htm"
    PythonVersion = ""
}


# https://codeberg.org/hrbrmstr/geolocus-cli/releases - Geolocus CLI
# Codeberg sometimes stops in the middle of the web page, so use the smaller API answer. It lists
# the newest release last, and releases/latest returns an older one.
$geolocus_url = Get-DownloadUrlFromPage -url "https://codeberg.org/api/v1/repos/hrbrmstr/geolocus-cli/releases" -RegEx 'https://[^"]*geolocus-cli-windows\.exe\.zip' -last
$status = Get-FileFromUri -uri "${geolocus_url}" -FilePath ".\downloads\geolocus.zip" -CheckURL "Yes" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\geolocus.zip" -Destination "${TOOLS}\geolocus" -Target "${TOOLS}\geolocus"
    Copy-Item "${TOOLS}\geolocus\geolocus-cli-windows.exe" -Destination "${TOOLS}\bin\geolocus-cli.exe" -Force
    Remove-Item -Recurse -Force "${TOOLS}\geolocus\__MACOSX" | Out-Null 2>&1
}

$TOOL_DEFINITIONS += @{
    Name = "geolocus-cli"
    Homepage = "https://codeberg.org/hrbrmstr/geolocus-cli"
    Vendor = "hrbrmstr"
    License = "MIT License"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\geolocus (Geolocation tool).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command geolocus-cli.exe -h"
            Icon     = ""
            WorkDir  = "C:\enrichment\geolocus"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "geolocus-cli.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".json")
    ContextMenuSkipReason = "Requires a lookup value such as an IP address."
    Tags = @("geolocation", "osint")
    Notes = "geolocus-cli is a geolocation lookup tool."
    Tips = "geolocus-cli is installed in ${TOOLS}\bin."
    Usage = "Use geolocus-cli for IP geolocation lookups."
    SampleCommands = @(
        "geolocus-cli.exe -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @("enrichment")
    LicenseUrl = "https://codeberg.org/hrbrmstr/geolocus-cli/src/branch/main/LICENSE"
    PythonVersion = ""
}

# https://www.graphviz.org/download/ - Graphviz - available for manual installation
$graphviz_url = Get-DownloadUrlFromPage -url "https://www.graphviz.org/download/" -RegEx 'https://[^"]+win64.exe'
$status = Get-FileFromUri -uri "${graphviz_url}" -FilePath ".\downloads\graphviz.exe" -CheckURL "Yes" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "Graphviz"
    Homepage = "https://www.graphviz.org/"
    Vendor = "Graphviz"
    License = "Eclipse Public License 1.0"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Graphviz.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dot -?"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${env:ProgramFiles}\Graphviz\bin\dot.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dot", ".gv")
    ContextMenu = @(
        foreach ($extension in @(".dot", ".gv")) {
            @{
                Extension = $extension
                Name      = "Graphviz (render PNG to readwrite)"
                Command   = (New-ExplorerCommand '& ''C:\Program Files\Graphviz\bin\dot.exe'' -Tpng $args[0] -o graph-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).png')
            }
        }
    )
    Tags = @("visualization", "graph")
    Notes = "Graphviz is a graph visualization software suite."
    Tips = "Graphviz is installed via its MSI and adds tools like dot."
    Usage = "Use dot to render graphs from DOT files."
    SampleCommands = @(
        "dot -?"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://graphviz.org/license/"
    PythonVersion = ""
}

# http://www.rohitab.com/apimonitor - API Monitor - installed during start
$status = Get-FileFromUri -uri "http://www.rohitab.com/download/api-monitor-v2r13-setup-x64.exe" -FilePath ".\downloads\apimonitor64.exe" -CheckURL "Yes" -check "PE32"

$TOOL_DEFINITIONS += @{
    Name = "API Monitor"
    Homepage = "http://www.rohitab.com/apimonitor"
    Vendor = "Rohitab"
    License = "Proprietary"
    Category = "OS\Windows"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\API Monitor (runs dfirws-install -ApiMonitor).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -ApiMonitor"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -ApiMonitor"
    Verify = @(
        @{
            Type = "command"
            Name = "apimonitor-x86.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "apimonitor-x64.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll")
    ContextMenuSkipReason = "Requires a live process as input."
    Tags = @("reverse-engineering", "api-tracing", "dynamic-analysis")
    Notes = "API Monitor is a tool for monitoring Windows API calls."
    Tips = "After installation, API Monitor is added to the system path."
    Usage = "Use API Monitor to trace API calls in processes."
    SampleCommands = @(
        "apimonitor-x64.exe"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "http://www.rohitab.com/apimonitor"
    PythonVersion = ""
}

# https://gluonhq.com/products/javafx/ - JavaFX 21
$javafx_version = Get-DownloadUrlFromPage -url "https://gluonhq.com/products/javafx/" -RegEx '21\.[0-9.]+'
$status = Get-FileFromUri -uri "https://download2.gluonhq.com/openjfx/${javafx_version}/openjfx-${javafx_version}_windows-x64_bin-sdk.zip" -FilePath ".\downloads\openjfx.zip" -CheckURL "Yes" -check "Zip archive data"
if ($status) {
    if (Test-Path -Path "${TOOLS}\javafx-sdk") {
        Remove-Item -Recurse -Force "${TOOLS}\javafx-sdk" | Out-Null 2>&1
    }
    & $SEVENZIP x -aoa "${SETUP_PATH}\openjfx.zip" -o"${TOOLS}" | Out-Null
    Start-Sleep -Seconds 3
    Move-Item ${TOOLS}\javafx-sdk-* "${TOOLS}\javafx-sdk"
}

$TOOL_DEFINITIONS += @{
    Name = "JavaFX SDK"
    Homepage = "https://gluonhq.com/products/javafx/"
    Vendor = "Gluon"
    License = "GPL + Classpath Exception"
    Category = "Programming"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\javafx-sdk\lib\javafx.controls.jar"
            Expect = "Java archive"
        }
    )
    FileExtensions = @(".jar")
    ContextMenuSkipReason = "Shared runtime, driver or font dependency."
    Tags = @("java", "gui")
    Notes = "JavaFX SDK provides UI libraries for Java applications."
    Tips = "JavaFX SDK is installed in ${TOOLS}\javafx-sdk."
    Usage = "Use JavaFX SDK with Java development."
    SampleCommands = @(
        "N/A"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://openjdk.org/legal/gplv2+ce.html"
    PythonVersion = ""
}

# https://bitbucket.org/iBotPeaches/apktool/downloads/ - apktool
$apktool_version = Get-DownloadUrlFromPage -url "https://apktool.org/" -RegEx 'apktool_[0-9.]+\.jar'
$status = Get-FileFromUri -uri "https://bitbucket.org/iBotPeaches/apktool/downloads/${apktool_version}" -FilePath ".\downloads\apktool.jar" -CheckURL "Yes" -check "Zip archive data"
if ($status) {
    Copy-Item ".\downloads\apktool.jar" "${TOOLS}\bin\apktool.jar" -Force
    Copy-Item "setup\utils\apktool.bat" "${TOOLS}\bin\apktool.bat" -Force
}

$TOOL_DEFINITIONS += @{
    Name = "apktool"
    Homepage = "https://apktool.org/"
    Vendor = "iBotPeaches"
    License = "Apache License 2.0"
    Category = "OS\Android"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Android\apktool.bat.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command apktool.bat -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "apktool.jar"
            Expect = "Zip archive data"
        }
    )
    FileExtensions = @(".apk")
    ContextMenu = @(
        @{
            Extension = ".apk"
            Name      = "Apktool (decode to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\apktool.bat d $args[0] -o apk-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff)')
        }
    )
    Tags = @("reverse-engineering", "android", "decompiler")
    Notes = "apktool is a tool for reverse engineering Android APK files."
    Tips = "apktool is installed in ${TOOLS}\bin."
    Usage = "Use apktool to decode and rebuild APK files."
    SampleCommands = @(
        "apktool.bat -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/iBotPeaches/Apktool/blob/master/LICENSE.md"
    PythonVersion = ""
}

# https://windows.php.net/download - PHP 8 (VS toolset changes between majors, e.g. vs17 -> vs18 in 8.6)
$PHP_URL = Get-DownloadUrlFromPage -Url "https://windows.php.net/download" -RegEx '/releases/archives/php-8\.[0-9]+\.[0-9]+(-[0-9]+)?-nts-Win32-vs[0-9]+-x64\.zip'
$status = Get-FileFromUri -uri "https://downloads.php.net/~windows${PHP_URL}" -FilePath ".\downloads\php.zip" -CheckURL "Yes" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\php.zip" -Destination "${TOOLS}\php" -Target "${TOOLS}\php"
}

$TOOL_DEFINITIONS += @{
    Name = "PHP"
    Homepage = "https://www.php.net/"
    Vendor = "PHP Group"
    License = "PHP License"
    Category = "Programming"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\php.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command php -v"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "php"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".php")
    ContextMenuSkipReason = "Do not execute selected evidence as a script."
    Tags = @("scripting", "web")
    Notes = "PHP is a scripting language widely used for web development."
    Tips = "PHP is installed in ${TOOLS}\php."
    Usage = "Use PHP to run scripts and utilities."
    SampleCommands = @(
        "php -v"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.php.net/license/"
    PythonVersion = ""
}

# https://hashcat.net/hashcat/ - hashcat
if (Test-ToolIncluded -ToolName "hashcat") {
    $hashcat_version = Get-DownloadUrlFromPage -url "https://hashcat.net/hashcat/" -RegEx 'fil[^"]+\.7z'
    $status = Get-FileFromUri -uri "https://hashcat.net/${hashcat_version}" -FilePath ".\downloads\hashcat.7z" -CheckURL "Yes" -check "7-zip archive data"
    if ($status) {
        if (Test-Path -Path "${TOOLS}\hashcat") {
            Remove-Item -Recurse -Force "${TOOLS}\hashcat" | Out-Null 2>&1
        }
        & $SEVENZIP x -aoa "${SETUP_PATH}\hashcat.7z" -o"${TOOLS}" | Out-Null
        Start-Sleep -Seconds 3
        Move-Item ${TOOLS}\hashcat-* "${TOOLS}\hashcat" | Out-Null
    }
}

$TOOL_DEFINITIONS += @{
    Name = "hashcat"
    Homepage = "https://hashcat.net/hashcat/"
    Vendor = "hashcat"
    License = "MIT License"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\hashcat (runs dfirws-install -Hashcat).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Hashcat"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Hashcat"
    Verify = @(
        @{
            Type = "command"
            Name = "hashcat"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("password-cracking", "hashing")
    Notes = "hashcat is a password recovery tool."
    Tips = "After installation, the shortcut is replaced with the installed application. To crack on CPU install the bundled Intel OpenCL runtime (downloads\intel_driver.exe) once, then add -D 1 to select the CPU device. hashcat looks for its OpenCL kernel folder relative to the current directory, so if you see './OpenCL/: No such file or directory' run it from its install directory (cd `"`${env:ProgramFiles}\hashcat`") - the desktop shortcut already does this."
    Usage = "hashcat supports GPU- and CPU-accelerated password recovery. For CPU: cd `"`${env:ProgramFiles}\hashcat`"; .\hashcat.exe -m 0 -a 0 -D 1 hashes.txt wordlist.txt. Use hashcat -I to list detected OpenCL devices and -D 1 to restrict to the CPU."
    SampleCommands = @(
        "hashcat --help",
        "hashcat -I",
        "hashcat -b -D 1"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/hashcat/hashcat/blob/master/docs/license.txt"
    PythonVersion = ""
}

# Drivers for hashcat
if (Test-ToolIncluded -ToolName "hashcat") {
    $intel_driver = Get-DownloadUrlFromPage -url "https://www.intel.com/content/www/us/en/developer/articles/technical/intel-cpu-runtime-for-opencl-applications-with-sycl-support.html" -RegEx 'https://[^"]+\.exe'
    $status = Get-FileFromUri -uri "${intel_driver}" -FilePath ".\downloads\intel_driver.exe" -CheckURL "Yes" -check "PE32"
}

# Mex for WinDbg
$status = Get-FileFromUri -uri "https://download.microsoft.com/download/0/c/4/0c4c45e3-bf02-49bf-8d68-6fa611f442e6/Mex.exe" -FilePath ".\downloads\mex.exe" -CheckURL "Yes" -check "PE32"
if ($status) {
    & $SEVENZIP x -aoa "${SETUP_PATH}\mex.exe" -o"${SETUP_PATH}" | Out-Null
    & $SEVENZIP x -aoa "${SETUP_PATH}\mex.zip" -o"${TOOLS}\mex" | Out-Null
}

$TOOL_DEFINITIONS += @{
    Name = "MEX"
    Homepage = "https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/"
    Vendor = "Microsoft"
    License = "Proprietary"
    Category = "Development"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\mex\x64\mex.dll"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dmp")
    ContextMenuSkipReason = "Extension loaded inside WinDbg."
    Tags = @("debugging", "dotnet")
    Notes = "MEX is an extension for WinDbg."
    Tips = "MEX is installed in ${TOOLS}\mex."
    Usage = "Use MEX with WinDbg."
    SampleCommands = @(
        "N/A"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/"
    PythonVersion = ""
}

# Resource hacker
$status = Get-FileFromUri -uri "https://angusj.com/resourcehacker/resource_hacker.zip" -FilePath ".\downloads\resourcehacker.zip" -CheckURL "No" -check "Zip archive data"
if ($status) {
    Install-ToolFromArchive -Archive "${SETUP_PATH}\resourcehacker.zip" -Destination "${TOOLS}\ResourceHacker" -Target "${TOOLS}\ResourceHacker"
}

$TOOL_DEFINITIONS += @{
    Name = "Resource Hacker"
    Homepage = "https://angusj.com/resourcehacker/"
    Vendor = "Angus Johnson"
    License = "Freeware"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Resource Hacker.lnk"
            Target   = "`${TOOLS}\ResourceHacker\ResourceHacker.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\ResourceHacker\ResourceHacker.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".res", ".scr", ".ocx", ".cpl", ".com")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".scr", ".ocx", ".cpl", ".com")) {
            @{
                Extension = $extension
                Group     = "Details"
                Name      = "Resource Hacker (view resources)"
                Command   = '"C:\Tools\ResourceHacker\ResourceHacker.exe" "%1"'
            }
        }
        @{
            Extension = ".res"
            Name      = "Resource Hacker (view resources)"
            Command   = '"C:\Tools\ResourceHacker\ResourceHacker.exe" "%1"'
        }
    )
    Tags = @("pe-analysis", "reverse-engineering")
    Notes = "Resource Hacker is a tool for viewing and editing resources in Windows executables."
    Tips = "Resource Hacker is installed in ${TOOLS}\ResourceHacker."
    Usage = "Use Resource Hacker to modify resources in PE files."
    SampleCommands = @(
        "ResourceHacker.exe -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://angusj.com/resourcehacker/"
    PythonVersion = ""
}

# Azure CLI on Windows
if (Test-ToolIncluded -ToolName "Azure CLI") {
    $status = Get-FileFromUri -uri "https://aka.ms/installazurecliwindowszipx64" -FilePath ".\downloads\azurecli.zip" -CheckURL "Yes" -check "Zip archive data"
    if ($status) {
        & $SEVENZIP x -aoa "${SETUP_PATH}\azurecli.zip" -o"${TOOLS}\AzureCLI" | Out-Null
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Azure CLI"
    Homepage = "https://aka.ms/azurecli"
    Vendor = "Microsoft"
    License = "MIT License"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Azure CLI.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command az.cmd -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "az.cmd"
            Expect = "ASCII text"
        }
    )
    FileExtensions = @()
    Tags = @("cli", "incident-response")
    Notes = "Azure CLI is a command-line tool for managing Azure resources."
    Tips = "Azure CLI is installed in ${TOOLS}\AzureCLI."
    Usage = "Use Azure CLI to manage Azure services."
    SampleCommands = @(
        "az.cmd -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/Azure/azure-cli/blob/dev/LICENSE"
    PythonVersion = ""
}

# Android SDK Platform Tools
if (Test-ToolIncluded -ToolName "Android SDK Platform Tools") {
    $status = Get-FileFromUri -uri "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" -FilePath ".\downloads\android_sdk.zip" -CheckURL "Yes" -check "Zip archive data"
    if ($status) {
        Install-ToolFromArchive -Archive "${SETUP_PATH}\android_sdk.zip" -Destination "${TOOLS}\AndroidSDK" -Target "${TOOLS}\AndroidSDK"
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Android SDK Platform Tools"
    Homepage = "https://developer.android.com/studio/releases/platform-tools"
    Vendor = "Google"
    License = "Apache License 2.0"
    Category = "OS\Android"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Android\ADB (Android Debug Bridge).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command adb.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "adb.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("android", "mobile-forensics", "debugging")
    Notes = "Android SDK Platform Tools include ADB and Fastboot for Android device management."
    Tips = "Platform Tools are installed in ${TOOLS}\AndroidSDK."
    Usage = "Use ADB to interact with Android devices."
    SampleCommands = @(
        "adb.exe -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://developer.android.com/studio/terms"
    PythonVersion = ""
}

# ELK
if (Test-ToolIncluded -ToolName "Elastic Stack (ELK + Beats)") {
    $ELK_VERSION = ((curl.exe --silent -L "https://api.github.com/repos/elastic/elasticsearch/releases/latest" | ConvertFrom-Json).tag_name).Replace("v", "")
    Set-Content -Path ".\downloads\elk_version.txt" -Value "${ELK_VERSION}"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/elasticsearch/elasticsearch-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\elasticsearch.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/kibana/kibana-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\kibana.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/logstash/logstash-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\logstash.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/beats/elastic-agent/elastic-agent-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\elastic-agent.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/beats/filebeat/filebeat-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\filebeat.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/beats/metricbeat/metricbeat-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\metricbeat.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/beats/packetbeat/packetbeat-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\packetbeat.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/beats/heartbeat/heartbeat-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\heartbeat.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/beats/auditbeat/auditbeat-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\auditbeat.zip" -CheckURL "Yes" -check "Zip archive data"
    $status = Get-FileFromUri -uri "https://artifacts.elastic.co/downloads/beats/winlogbeat/winlogbeat-${ELK_VERSION}-windows-x86_64.zip" -FilePath ".\downloads\winlogbeat.zip" -CheckURL "Yes" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "Elastic Stack (ELK + Beats)"
    Homepage = "https://www.elastic.co/elastic-stack"
    Vendor = "Elastic"
    License = "Elastic License"
    Category = "Files and apps\Log"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".json", ".log")
    ContextMenuSkipReason = "A server that receives the files from an agent."
    Tags = @("siem", "log-analysis", "search", "visualization")
    Notes = "Downloads Elasticsearch, Kibana, Logstash, Elastic Agent, and Beats."
    Tips = "Packages are downloaded to ${SETUP_PATH}."
    Usage = "Use the downloaded zips to install ELK components."
    SampleCommands = @(
        "N/A"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://www.elastic.co/licensing/elastic-license"
    PythonVersion = ""
}

# Wireshark - available for installation via dfirws-install.ps1
# The version comes from the release tags on GitLab since winget is slow to update.
# Release candidates are skipped.
Write-SynchronizedLog "http: Downloading Wireshark."
$WiresharkVersion = Get-GitLabLatestTagVersion -Project "wireshark/wireshark" -TagRegEx '^v(\d+\.\d+\.\d+)$'
if ("$WiresharkVersion" -ne "") {
    $status = Get-FileFromUri -uri "https://www.wireshark.org/download/win64/Wireshark-${WiresharkVersion}-x64.msi" -FilePath ".\downloads\wireshark.msi" -CheckURL "Yes" -check "Composite Document File V2 Document"
} else {
    Write-DateLog "ERROR: Could not get latest Wireshark version from GitLab."
}

# Wireshark 5.x configuration profiles from CellStream, installed by dfirws-install.ps1 -Wireshark.
# The suites have a parent profile with child profiles. The id is the one used in the
# download link on the page https://www.cellstream.com/download/<page>/. The files are
# free downloads without a stated license, so they are downloaded and not redistributed.
# Older CellStream profiles come from the git repository amwalding/wireshark_profiles (MIT).
Write-SynchronizedLog "http: Downloading Wireshark profiles from CellStream."
New-Item -ItemType Directory -Force -Path ".\downloads\wireshark-profiles" | Out-Null
$CellStreamProfiles = [ordered]@{
    "CellStream-TCP-Analysis-Suite-5.x"  = "18012"
    "CellStream-VoIP-Suite-5.x"          = "17785"
    "CellStream-WLAN-Suite-5.x"          = "17867"
    "CellStream-DHCP-Analysis-Suite-5.x" = "17992"
    "CellStream-L2-Ethernet-Suite-5.x"   = "18547"
    "Better-Default-5.x"                 = "17778"
    "DNS-5.x"                            = "17783"
    "SMB-5.x"                            = "17931"
}
foreach ($CellStreamProfile in $CellStreamProfiles.GetEnumerator()) {
    $status = Get-FileFromUri -uri "https://www.cellstream.com/?wpdmdl=$($CellStreamProfile.Value)" -FilePath ".\downloads\wireshark-profiles\$($CellStreamProfile.Key).zip" -check "Zip archive data"
}

$TOOL_DEFINITIONS += @{
    Name = "Wireshark"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\Wireshark (runs dfirws-install -Wireshark).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Wireshark"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Wireshark"
    Verify = @(
        @{
            Type = "command"
            Name = "Wireshark"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap", ".pcapng", ".cap")
    # Added to the right-click menu by dfirws-install.ps1 -Wireshark.
    ContextMenu = @(
        foreach ($captureExtension in @(".pcap", ".pcapng", ".cap")) {
            @{
                Extension       = $captureExtension
                Name            = "Wireshark"
                Command         = "`"C:\Program Files\Wireshark\Wireshark.exe`" `"%1`""
                Icon            = "C:\Program Files\Wireshark\Wireshark.exe"
                RequiresInstall = "Wireshark"
            }
            @{
                Extension       = $captureExtension
                Name            = "capinfos"
                Command         = (New-ExplorerCommand '& ''C:\Program Files\Wireshark\capinfos.exe'' $args[0]')
                RequiresInstall = "Wireshark"
            }
            @{
                Extension       = $captureExtension
                Name            = "tshark (protocol hierarchy)"
                Command         = (New-ExplorerCommand '& ''C:\Program Files\Wireshark\tshark.exe'' -r $args[0] -q -z ''io,phs''')
                RequiresInstall = "Wireshark"
            }
        }
    )
    Tags = @("network-analysis", "pcap", "protocol-analysis")
    Notes = "Wireshark is a widely used network protocol analyzer that allows you to capture and analyze network traffic. It can be used for troubleshooting network issues, analyzing security incidents, and learning about network protocols. Wireshark provides a graphical interface for viewing and filtering captured packets, making it easier to analyze complex network traffic."
    Tips = "Install on demand. tshark is added to PATH too so you can script extraction (tshark -r file.pcap -Y http -T fields -e http.host). The PacketCircle plugin (traffic matrix view) and configuration profiles for security, TLS, DNS, SMB, TCP, VoIP, WLAN and ICS/OT analysis are installed too; select a profile in the lower right corner of the Wireshark window."
    Usage = "dfirws-install.ps1 -Wireshark"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.wireshark.org/"
    Vendor = "The Wireshark developer community, https://www.wireshark.org"
    License = "GPL-2.0"
    LicenseUrl = "https://gitlab.com/wireshark/wireshark/-/blob/HEAD/COPYING"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "CellStream Wireshark 5.x profiles"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network-analysis", "protocol-analysis", "plugins")
    Notes = "Wireshark 5.x configuration profiles from CellStream: the TCP Analysis Suite (TCP Troubleshooting, TCP Timing & Performance, TCP Sequence Analysis and TCP SACK Analysis), the VoIP Suite (SIP, SDP, RTP, RTCP, VoIP QoS and C15/MGCP), the WLAN Suite (RF & PHY, 802.11 MAC, Management & Roaming, Security & Authentication, Timing & Airtime, Performance & QoS and Wi-Fi Generations & MLO), the DHCP Analysis Suite, the Layer 2 Ethernet Analysis Suite, and the Better Default, DNS and SMB profiles."
    Tips = "Installed by dfirws-install.ps1 -Wireshark. Each suite is a parent profile with child profiles; select them by clicking the profile name in the lower right corner of the Wireshark window. The ZIP files are in C:\downloads\wireshark-profiles. Older and more specialised profiles (Security, JA4+, TLS and others) come from wireshark_profiles."
    Usage = "Install Wireshark with dfirws-install.ps1 -Wireshark and select a profile in the lower right corner of the Wireshark window."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Wireshark")
    Homepage = "https://www.cellstream.com/wireshark-profiles-repository/"
    Vendor = "CellStream, Inc."
    License = "Freeware (no license stated)"
    LicenseUrl = "https://www.cellstream.com/wireshark-profiles-repository/"
    PythonVersion = ""
}

# Stratoshark - available for installation via dfirws-install.ps1
# Stratoshark is released from the Wireshark repository with tags named ssv<version>.
if (Test-ToolIncluded -ToolName "Stratoshark") {
    Write-SynchronizedLog "http: Downloading Stratoshark."
    $StratosharkVersion = Get-GitLabLatestTagVersion -Project "wireshark/wireshark" -TagRegEx '^ssv(\d+\.\d+\.\d+)$'
    if ("$StratosharkVersion" -ne "") {
        $status = Get-FileFromUri -uri "https://www.wireshark.org/download/win64/Stratoshark-${StratosharkVersion}-x64.msi" -FilePath ".\downloads\stratoshark.msi" -CheckURL "Yes" -check "Composite Document File V2 Document"
    } else {
        Write-DateLog "ERROR: Could not get latest Stratoshark version from GitLab."
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Stratoshark"
    Category = "OS\Linux"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Linux\Stratoshark (runs dfirws-install -Stratoshark).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Stratoshark"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Stratoshark"
    Verify = @(
        @{
            Type = "command"
            Name = "${env:ProgramFiles}\Stratoshark\Stratoshark.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".scap")
    # Added to the right-click menu by dfirws-install.ps1 -Stratoshark.
    ContextMenu = @(
        @{
            Extension       = ".scap"
            Name            = "Stratoshark"
            Command         = "`"C:\Program Files\Stratoshark\Stratoshark.exe`" `"%1`""
            Icon            = "C:\Program Files\Stratoshark\Stratoshark.exe"
            RequiresInstall = "Stratoshark"
        }
    )
    Tags = @("linux", "log-analysis", "monitoring")
    Notes = "Stratoshark is a sibling of Wireshark from the Wireshark Foundation for system call and log analysis. It reads system call captures made with sysdig or Falco and logs such as AWS CloudTrail, and shows them with the Wireshark interface and display filters."
    Tips = "Install on demand. Open .scap captures from sysdig or Falco on Linux hosts and filter them like packets, for example with evt.type == execve or proc.name == ""sshd"". Live capture needs a Linux host and is not available in the sandbox. The command line version, like tshark, is C:\Program Files\Stratoshark\strato.exe. It is not added to PATH since its capinfos, editcap and mergecap would conflict with the ones from Wireshark."
    Usage = "dfirws-install.ps1 -Stratoshark"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://stratoshark.org/"
    Vendor = "The Wireshark developer community, https://www.wireshark.org"
    License = "GPL-2.0"
    LicenseUrl = "https://gitlab.com/wireshark/wireshark/-/blob/HEAD/COPYING"
    PythonVersion = ""
}

# Remove unused files and directories
if (Test-Path -Path "${TOOLS}\win32") {
    Remove-Item -Recurse -Force "${TOOLS}\win32" | Out-Null 2>&1
}

if (Test-Path -Path "${TOOLS}\win64") {
    Remove-Item -Recurse -Force "${TOOLS}\win64" | Out-Null 2>&1
}

# Chrome - available for installation via dfirws-install.ps1
# Google replaces the file behind this URL for every release, so the hash in the winget
# manifest is often out of date. No -CheckURL since it would never get a new version.
if (Test-ToolIncluded -ToolName "Chrome") {
    $status = Get-FileFromUri -uri "https://dl.google.com/dl/chrome/install/googlechromestandaloneenterprise64.msi" -FilePath ".\downloads\chrome.msi" -check "Composite Document File V2 Document"
    if ($status) {
        $signature = Get-AuthenticodeSignature -FilePath "${SETUP_PATH}\chrome.msi"
        if ($signature.Status -ne "Valid" -or $signature.SignerCertificate.Subject -notmatch "^CN=Google LLC,") {
            Write-SynchronizedLog "Error: chrome.msi is not correctly signed by Google. Status: $($signature.Status). Subject: $($signature.SignerCertificate.Subject)"
            Remove-Item "${SETUP_PATH}\chrome.msi" -Force
        }
    }
}

$TOOL_DEFINITIONS += @{
    Name = "Chrome"
    Category = "Utilities\Browsers"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Browsers\Chrome (runs dfirws-install -Chrome).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Chrome"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Chrome"
    Verify = @(
        @{
            Type = "command"
            Name = "chrome"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".html", ".htm", ".js", ".css")
    ContextMenuSkipReason = "Do not open untrusted evidence as active web content."
    Tags = @("browser", "web")
    Notes = "Chrome is a widely used web browser developed by Google. It offers fast browsing, a user-friendly interface, and a wide range of extensions and developer tools, making it popular for both general web browsing and web development."
    Tips = "Install on demand for viewing HTML reports and browser based tools such as CyberChef, LUMEN and hindsight_gui. Keep the sandbox offline when opening untrusted HTML."
    Usage = "dfirws-install.ps1 -Chrome"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.google.com/chrome/"
    Vendor = "Google LLC"
    License = "Freeware"
    LicenseUrl = "https://www.google.com/chrome/terms/"
    PythonVersion = ""
}

if (Test-Path -Path "${TOOLS}\license.txt") {
    Remove-Item -Force "${TOOLS}\license.txt"
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "http"
