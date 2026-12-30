$ENRICHMENT = "C:\enrichment"
$GIT_PATH = "C:\git"
$LOCAL_PATH = "C:\local"
$NEO_JAVA = "C:\java"
$PDFSTREAMDUMPER_PATH = "C:\Sandsprite\PDFStreamDumper"
$MSYS2_DIR = "C:\Tools\msys64"
$RUST_DIR = "C:\Rust"
$SETUP_PATH = "C:\downloads"
$WSDFIR_TEMP = "C:\tmp"
$TOOLS = "C:\Tools"
$VENV = "C:\venv"
$POWERSHELL_EXE = "${env:ProgramFiles}\PowerShell\7\pwsh.exe"
$env:UV_PYTHON_INSTALL_DIR = "C:\venv\python"

$null="${GIT_PATH}"
$null="${LOCAL_PATH}"
$null="${PDFSTREAMDUMPER_PATH}"
$null="${MSYS2_DIR}"
$null="${RUST_DIR}"
$null="${WSDFIR_TEMP}"

# Resolve 7-Zip path: check PATH first, then common install locations
function Get-SevenZip {
    if (Get-Command "7z.exe" -ErrorAction SilentlyContinue) { return "7z.exe" }
    return @("${env:ProgramFiles}\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") |
        Where-Object { Test-Path $_ } | Select-Object -First 1
}

# Install 7-Zip from MSI if not already present, then return its path
function Install-SevenZip {
    param ([string]$MsiPath = "${SETUP_PATH}\7zip.msi")
    if (-not (Get-SevenZip)) {
        $proc = Start-Process -Wait -PassThru msiexec -ArgumentList "/i `"$MsiPath`" /qn /norestart"
        if ($proc.ExitCode -ne 0) {
            Write-DateLog "WARNING: 7-Zip installer exited with code $($proc.ExitCode)"
        }
    }
    return Get-SevenZip
}

$SEVENZIP = Get-SevenZip
$null = $SEVENZIP

# Install an MSI silently with a verbose log in ${WSDFIR_TEMP}. Retries while another
# installation is in progress (1618), which happens when several MSIs are installed
# right after each other. Returns $true on success (0 or 3010).
function Invoke-MsiInstall {
    param (
        [Parameter(Mandatory=$true)] [string]$MsiPath,
        [string]$Arguments = "/qn /norestart"
    )
    $logFile = "${WSDFIR_TEMP}\$([System.IO.Path]::GetFileNameWithoutExtension($MsiPath))_install_log.txt"
    for ($attempt = 1; $attempt -le 10; $attempt++) {
        $proc = Start-Process -Wait -PassThru msiexec -ArgumentList "/i `"$MsiPath`" $Arguments /l*v `"$logFile`""
        if ($proc.ExitCode -ne 1618) {
            break
        }
        Start-Sleep -Seconds 5
    }
    if ($proc.ExitCode -ne 0 -and $proc.ExitCode -ne 3010) {
        Write-Output "ERROR: Installing $MsiPath failed with exit code $($proc.ExitCode). See $logFile"
        return $false
    }
    return $true
}

# Check if C:\log exists, indicating running downloadFiles.ps1
# Fix DNS servers if needed - guarded to run at most once per sandbox session.
# wscommon.ps1 is dot-sourced on every dfirws-install.ps1 invocation (once per
# tool, so many times per install_*.ps1 file). Re-running a network-stack
# -modifying netsh command that often is wasteful at best, and if it lands
# while another process (e.g. an app installer's own update/connectivity
# check) is mid-network-operation, is a plausible source of hangs.
# C:\Tools is mapped read-only in the verify sandbox, so the marker has to live
# somewhere actually writable - use the same ${env:ProgramFiles}\dfirws
# directory every Install-* function already uses for its own installed-*.txt
# marker.
$dnsFixMarker = "${env:ProgramFiles}\dfirws\dns-fixed.txt"
if ((Test-Path -Path "C:\log") -and -not (Test-Path -Path $dnsFixMarker)) {
    $dns = C:\Windows\System32\ipconfig /all | Select-String -Pattern "8.8.8.8"
    if ($null -eq $dns) {
        C:\Windows\System32\netsh interface ipv4 add dnsserver "Ethernet" address=8.8.8.8 index=1 | Out-Null
        C:\Windows\System32\netsh interface ipv4 add dnsserver "Ethernet" address=1.1.1.1 index=2 | Out-Null
    }
    if (! (Test-Path -Path "${env:ProgramFiles}\dfirws")) {
        New-Item -ItemType Directory -Force -Path "${env:ProgramFiles}\dfirws" | Out-Null
    }
    New-Item -ItemType File -Path $dnsFixMarker -Force | Out-Null
}

foreach ($dir in @("${WSDFIR_TEMP}\msys2", "${HOME}\Documents\WindowsPowerShell", "${HOME}\Documents\PowerShell", "${env:ProgramFiles}\PowerShell\Modules\PSDecode", "${env:ProgramFiles}\dfirws", "${HOME}\Documents\jupyter")) {
    if (-not (Test-Path -Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}

# Load profile settings if available (written by downloadFiles.ps1)
$DFIRWS_EXCLUDE_TOOLS = @()
$SUPPLY_CHAIN_SECURITY_AUDIT = $true
$RUSTSEC_ALLOWLIST  = @()
$NPM_AUDIT_ALLOWLIST = @()
$PIP_AUDIT_ALLOWLIST = @()
$GO_VULN_ALLOWLIST   = @()
$null="${SUPPLY_CHAIN_SECURITY_AUDIT}"
$null="${RUSTSEC_ALLOWLIST}"
$null="${NPM_AUDIT_ALLOWLIST}"
$null="${PIP_AUDIT_ALLOWLIST}"
$null="${GO_VULN_ALLOWLIST}"
if (Test-Path "${TOOLS}\dfirws-profile.ps1") {
    . "${TOOLS}\dfirws-profile.ps1"
}

function Test-ToolIncludedSandbox {
    param (
        [Parameter(Mandatory=$True)] [string]$ToolName
    )
    if ($DFIRWS_EXCLUDE_TOOLS.Count -eq 0) {
        return $true
    }
    if ($DFIRWS_EXCLUDE_TOOLS -contains $ToolName) {
        Write-Output "Skipping $ToolName (excluded by profile)."
        return $false
    }
    return $true
}

# Adds a directory to the user's PATH environment variable.
function Add-ToUserPath {
    param (
        [Parameter(Mandatory=$true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $dir
    )

    $path = [Environment]::GetEnvironmentVariable("PATH", [System.EnvironmentVariableTarget]::User)
    if (!(${path}.Contains("${dir}"))) {
        # append dir to path
        # SetEnvironmentVariable throws (raw .NET exception, bypasses $ErrorActionPreference)
        # when the User PATH would exceed ~2047 characters. Left uncaught, that terminating
        # error unwinds the whole call stack and aborts whichever install_*.ps1 script called
        # us, silently skipping every tool listed after it in that file.
        try {
            [Environment]::SetEnvironmentVariable("PATH", "${path}" + ";${dir}", [EnvironmentVariableTarget]::User)
            Write-Output "Added ${dir} to PATH"
        }
        catch {
            Write-Output "WARNING: Failed to add ${dir} to PATH: $_"
        }
        return
    }
    Write-Output "${dir} is already in PATH"
}

function Add-MultipleToUserPath {
    param (
        [Parameter(Mandatory=$true)]
        [ValidateNotNullOrEmpty()]
        [string[]]
        $dirs
    )

    $path = [Environment]::GetEnvironmentVariable("PATH", [System.EnvironmentVariableTarget]::User)
    try {
        [Environment]::SetEnvironmentVariable("PATH", "${path}" + "${dirs}", [EnvironmentVariableTarget]::User)
        Write-Output "Added ${dirs} to PATH"
    }
    catch {
        Write-Output "WARNING: Failed to add ${dirs} to PATH: $_"
    }
}

function Add-Shortcut {
    param (
        [Parameter(Mandatory)]
        [string]$SourceLnk,

        [Parameter(Mandatory)]
        [string]$DestinationPath,

        [string]$WorkingDirectory = "$HOME\Desktop",

        # Path to .ico/.exe/.dll that contains icons
        [string]$IconLocation = $null,

        # Icon index inside the file (0-based)
        [int]$IconIndex = 0,

        [string]$Arguments = $null,

        # Window state on start: 1 normal, 3 maximized, 7 minimized. 0 keeps the default.
        [int]$WindowStyle = 0
    )

    $WshShell = New-Object -ComObject WScript.Shell

    $dir = Split-Path -Path $SourceLnk -Parent
    if ($dir -and -not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    $Shortcut = $WshShell.CreateShortcut($SourceLnk)

    if ($WorkingDirectory) { $Shortcut.WorkingDirectory = $WorkingDirectory }
    if ($Arguments)        { $Shortcut.Arguments = $Arguments }
    if ($WindowStyle)      { $Shortcut.WindowStyle = $WindowStyle }

    $Shortcut.TargetPath = $DestinationPath

    if ($IconLocation) {
        $Shortcut.IconLocation = "$IconLocation,$IconIndex"
    }

    $Shortcut.Save()
}

# Removes a tool's installer shortcut from the dfirws desktop folder together
# with its start menu mirror created by dfirws_folder.ps1.
function Remove-InstallerShortcut {
    param (
        [Parameter(Mandatory=$true)] [string]$DesktopLnk
    )
    $desktopRoot = "${HOME}\Desktop\dfirws\"
    $relative = $DesktopLnk.Substring($desktopRoot.Length)
    $lastSeparator = $relative.LastIndexOf("\")
    $folder = "dfirws - " + $relative.Substring(0, [Math]::Max($lastSeparator, 0)).Replace("\", " - ")
    $startMenuLnk = "${env:ProgramData}\Microsoft\Windows\Start Menu\Programs\${folder}\" + $relative.Substring($lastSeparator + 1)
    foreach ($lnk in @($DesktopLnk, $startMenuLnk)) {
        if (Test-Path $lnk) {
            Remove-Item $lnk -Force
        }
    }
}

function Get-InstallMenuEntry {
    # Reads ondemand_right_click_<source>_<name>.reg files and returns one "Install <name>"
    # entry per file extension and installer. Switches gives the spelling of the names.
    param (
        [AllowEmptyCollection()] [string[]]$Path = @(),
        [string[]]$Switches = @()
    )
    $found = foreach ($file in $Path) {
        if ([IO.Path]::GetFileName($file) -notmatch '^ondemand_right_click_.+_([a-z0-9]+)\.reg$') { continue }
        $name = $Matches[1]
        $switch = $Switches | Where-Object { $_ -eq $name } | Select-Object -First 1
        if (!$switch) { continue }
        $extension = $verb = ""
        foreach ($line in Get-Content -LiteralPath $file) {
            if ($line -match '^\[.+\\SystemFileAssociations\\(\.[^\\]+)\\shell\\dfirws\\(?:.+\\)?shell\\[^\\]+\\command\]$') {
                if ($verb) { [PSCustomObject]@{ Extension = $Matches[1]; Switch = $switch; Verb = $verb } }
            } elseif ($line -match '^"MUIVerb"="(.+)"$') {
                $verb = $Matches[1].Replace('\"', '"').Replace('\\', '\')
            }
        }
    }
    foreach ($group in ($found | Group-Object -Property Extension, Switch)) {
        $first = $group.Group[0]
        [PSCustomObject]@{
            Extension = $first.Extension
            Switch    = $first.Switch
            Name      = "Install $($first.Switch): " + (($group.Group.Verb | Select-Object -Unique) -join ", ")
        }
    }
}

function Add-InstallContextMenu {
    # Explorer has no dfirws menu for an extension when every tool for it is installed on
    # demand. Add entries that run dfirws-install.ps1 for these extensions. Run this after
    # the startup menus are imported. Import-OnDemandContextMenu removes the entries.
    param (
        [Parameter(Mandatory=$true)] [string]$TerminalInstallDir,
        [string]$Root = "HKLM:\Software\Classes\SystemFileAssociations"
    )
    $installer = "${HOME}\Documents\tools\utils\dfirws-install.ps1"
    $files = @(Get-ChildItem -Path "${SETUP_PATH}\dfirws" -Filter "ondemand_right_click_*.reg" -File -ErrorAction SilentlyContinue)
    $entries = @(Get-InstallMenuEntry -Path $files.FullName -Switches @((Get-Command $installer).Parameters.Keys) |
        Where-Object { !(Test-Path -LiteralPath "$Root\$($_.Extension)\shell\dfirws") })
    foreach ($entry in $entries) {
        $menu = "$Root\$($entry.Extension)\shell\dfirws"
        $verb = "$menu\shell\install_$($entry.Switch.ToLower())"
        New-Item -Path "$verb\command" -Force | Out-Null
        Set-ItemProperty -LiteralPath $menu -Name MUIVerb -Value "dfirws - $($entry.Extension.Substring(1).ToUpperInvariant())"
        Set-ItemProperty -LiteralPath $menu -Name Position -Value Top
        Set-ItemProperty -LiteralPath $menu -Name SubCommands -Value ""
        Set-ItemProperty -LiteralPath $verb -Name MUIVerb -Value $entry.Name
        Set-Item -LiteralPath "$verb\command" -Value ('"{0}\Windows Terminal\{1}\wt.exe" -w 0 new-tab --reloadEnvironment "{0}\PowerShell\7\pwsh.exe" -NoExit -WorkingDirectory {2}\Desktop\readwrite -Command {3} -{4}' -f
            $env:ProgramFiles, $TerminalInstallDir, $HOME, $installer, $entry.Switch)
    }
}

function Import-OnDemandContextMenu {
    # Imports the right-click menus of a tool that is installed on demand. They
    # are generated by New-CreateToolFiles from ContextMenu entries with
    # RequiresInstall = "<Name>" as ondemand_right_click_<source>_<name>.reg.
    # Only done when start_sandbox.ps1 imported the dfirws right-click menus
    # (WSDFIR_RIGHTCLICK=Yes), which it records in rightclick-enabled.txt.
    param (
        [Parameter(Mandatory=$true)] [string]$Name
    )
    if (!(Test-Path "${env:ProgramFiles}\dfirws\rightclick-enabled.txt")) {
        return
    }
    $regFiles = @(Get-ChildItem -Path "${SETUP_PATH}\dfirws" -Filter "ondemand_right_click_*_$($Name.ToLower()).reg" -File -ErrorAction SilentlyContinue)
    if ($regFiles.Count -eq 0) {
        return
    }
    $terminalInstallDir = ((Get-ChildItem "$env:ProgramFiles\Windows Terminal").Name | Select-String "terminal" | Select-Object -Last 1)
    New-Item -ItemType Directory -Force -Path "${WSDFIR_TEMP}" | Out-Null
    foreach ($regFile in $regFiles) {
        $regPath = "${WSDFIR_TEMP}\$($regFile.Name)"
        Get-Content -Path $regFile.FullName |
            ForEach-Object { $_ -replace "TERMINAL_INSTALL_DIR", "${terminalInstallDir}" } |
            Set-Content -Path $regPath -Encoding Ascii
        # Full path: install scripts may run with only the User PATH (no System32).
        & "${env:SystemRoot}\System32\reg.exe" import "$regPath" 2>&1 | Out-Null
        Remove-Item -Path $regPath -Force -ErrorAction SilentlyContinue
        # The real actions replace the "Install <name>" entries of Add-InstallContextMenu.
        foreach ($entry in Get-InstallMenuEntry -Path $regFile.FullName -Switches $Name) {
            Remove-Item -LiteralPath "HKLM:\Software\Classes\SystemFileAssociations\$($entry.Extension)\shell\dfirws\shell\install_$($Name.ToLower())" -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Output "Added right-click menus for $Name"
}

function Update-WallPaper {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [parameter(Mandatory = $true)][String]$path
    )
    if($PSCmdlet.ShouldProcess(${path})) {
        & "${HOME}\Documents\tools\Update-WallPaper" "${path}"
    }
    & "${TOOLS}\sysinternals\Bginfo64.exe" /NOLICPROMPT /timer:0 "${HOME}\Documents\tools\config.bgi"
}

function Write-DateLog {
    param (
        [Parameter(Mandatory=$True)] [string]$Message
    )
    ${timestamp} = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    ${fullMessage} = "${timestamp} - ${Message}"
    Write-Output "${fullMessage}"
}

function Write-SynchronizedLog {
    param (
        [Parameter(Mandatory=$True)] [string]$Message,
        [Parameter(Mandatory=$false)] [string]$LogFile = "C:\log\verify.txt"
    )

    $logMutex = New-Object -TypeName 'System.Threading.Mutex' -ArgumentList $false, 'Global\verifyLogMutex'

    try {
        $result = $logMutex.WaitOne()
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $fullMessage = "$timestamp - $Message"
        Add-Content -Path $LogFile -Value $fullMessage 2>&1 | ForEach-Object{ "$_" } | Out-Null
    }
    finally {
        $result = $logMutex.ReleaseMutex()
    }

    if (!$result) {
        Write-Debug "Error"
    }
}

# Progress bar support for sandbox setup
#
# Four public functions:
#   Initialize-SandboxProgress  - call once at startup (main script only)
#   Update-SandboxProgress      - call in the main process at each step
#   Update-SandboxProgressFile  - call from child processes (customize.ps1, etc.)
#   Set-SandboxProgressReady    - sandbox is usable; bar turns green, extras still run
#   Close-SandboxProgress       - call at the very end
#
# To add a new step: add one Update-SandboxProgress call and increment
# $SANDBOX_PROGRESS_STEPS in start_sandbox.ps1 by 1.
# Verify the count with: (Select-String 'Update-SandboxProgress' start_sandbox.ps1).Count

# File used for cross-process progress updates (child scripts → WPF window).
# Must match the path used in child scripts.
$script:SandboxProgressFile = "C:\tmp\sandbox_progress_update.txt"
$script:SandboxProgressSync = $null
$script:SandboxProgressPS   = $null
$script:SandboxProgressRS   = $null

function Initialize-SandboxProgress {
    param(
        [int]$TotalSteps = 30,
        [string]$Title   = "DFIRWS Sandbox Setup"
    )

    # Remove any stale cross-process update file from a previous run.
    if (Test-Path $script:SandboxProgressFile) {
        Remove-Item $script:SandboxProgressFile -Force -ErrorAction SilentlyContinue
    }

    $sync = [hashtable]::Synchronized(@{
        CurrentStep   = 0
        TotalSteps    = $TotalSteps
        Status        = "Starting..."
        Done          = $false
        Ready         = $false   # set by Set-SandboxProgressReady
        UpdateFile    = $script:SandboxProgressFile
        FileLastWrite = [datetime]::MinValue
    })
    $script:SandboxProgressSync = $sync

    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = "STA"
    $rs.ThreadOptions  = "ReuseThread"
    $rs.Open()
    $rs.SessionStateProxy.SetVariable("sync", $sync)

    $ps = [PowerShell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript({
        Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
        $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="DFIRWS Sandbox Setup" Width="520" SizeToContent="Height" MinHeight="140"
        WindowStartupLocation="CenterScreen" ResizeMode="NoResize" Topmost="True">
    <Grid Margin="15,12,15,12">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <TextBlock Grid.Row="0" Text="DFIRWS Sandbox Setup"
                   FontSize="14" FontWeight="Bold" Margin="0,0,0,10"/>
        <ProgressBar Grid.Row="1" x:Name="ProgressBar" Height="22"
                     Minimum="0" Maximum="1" Value="0" Margin="0,0,0,8"/>
        <TextBlock Grid.Row="2" x:Name="StatusText" Text="Starting..."
                   HorizontalAlignment="Center" FontSize="11"/>
    </Grid>
</Window>
"@
        $reader = [System.Xml.XmlReader]::Create([System.IO.StringReader]::new($xaml))
        $window = [System.Windows.Markup.XamlReader]::Load($reader)
        $bar    = $window.FindName("ProgressBar")
        $status = $window.FindName("StatusText")

        $timer = New-Object System.Windows.Threading.DispatcherTimer
        $timer.Interval = [TimeSpan]::FromMilliseconds(300)
        $timer.Add_Tick({
            # Poll the cross-process update file written by child scripts.
            $updateFile = $sync.UpdateFile
            if ($updateFile -and (Test-Path $updateFile)) {
                try {
                    $fi = Get-Item $updateFile -ErrorAction SilentlyContinue
                    if ($fi -and $fi.LastWriteTime -gt $sync.FileLastWrite) {
                        $raw = [System.IO.File]::ReadAllText($updateFile)
                        $upd = $raw | ConvertFrom-Json
                        if ($upd.Status) { $sync.Status = $upd.Status }
                        # A positive Step overrides the counter; -1 means status-only.
                        if ($upd.Step -ge 0) { $sync.CurrentStep = $upd.Step }
                        $sync.FileLastWrite = $fi.LastWriteTime
                    }
                } catch {}
            }

            $pct       = if ($sync.TotalSteps -gt 0) { $sync.CurrentStep / $sync.TotalSteps } else { 0 }
            $bar.Value = [Math]::Min([double]$pct, 1.0)
            $status.Text = $sync.Status

            # Turn bar green when the sandbox is declared ready.
            # Simple assignment every tick is fine - WPF is idempotent on same brush.
            if ($sync.Ready) {
                $bar.Foreground = [System.Windows.Media.Brushes]::ForestGreen
            }

            if ($sync.Done) {
                $timer.Stop()
                $window.Close()
            }
        })
        $timer.Start()
        $window.ShowDialog() | Out-Null
    })

    $script:SandboxProgressPS = $ps
    $script:SandboxProgressRS = $rs
    $null = $ps.BeginInvoke()
}

function Update-SandboxProgress {
    # Call this in the main (parent) process at each numbered step.
    param([string]$Status)
    if ($script:SandboxProgressSync) {
        $script:SandboxProgressSync.CurrentStep++
        $script:SandboxProgressSync.Status = $Status
    }
}

function Update-SandboxProgressFile {
    # Call this from child processes (customize.ps1, dfirws_folder.ps1, …)
    # that cannot share the in-process hashtable.  The WPF timer polls the
    # file on every tick.  Pass -Step to move the bar, or omit it for a
    # status-only update (bar position stays unchanged).
    param(
        [Parameter(Mandatory=$true)] [string]$Status,
        [int]$Step = -1
    )
    $progressFile = $script:SandboxProgressFile
    if (-not $progressFile) { $progressFile = "C:\tmp\sandbox_progress_update.txt" }
    try {
        $payload = [ordered]@{ Status = $Status; Step = $Step } | ConvertTo-Json -Compress
        [System.IO.File]::WriteAllText($progressFile, $payload)
    } catch {}
}

function Set-SandboxProgressReady {
    # Call when the sandbox is fully usable but background extras are still
    # running (e.g. after Sysmon starts).  Fills bar to 100 % and turns it
    # green.  The window stays open until Close-SandboxProgress is called.
    param([string]$Status = "Sandbox ready - completing extras...")
    if ($script:SandboxProgressSync) {
        $script:SandboxProgressSync.CurrentStep = $script:SandboxProgressSync.TotalSteps
        $script:SandboxProgressSync.Status      = $Status
        $script:SandboxProgressSync.Ready       = $true
    }
}

function Close-SandboxProgress {
    if ($script:SandboxProgressSync) {
        $script:SandboxProgressSync.Status = "Setup complete."
        $script:SandboxProgressSync.Done   = $true
        Start-Sleep -Milliseconds 800
    }
    if ($script:SandboxProgressPS) {
        $script:SandboxProgressPS.Dispose()
        $script:SandboxProgressPS = $null
    }
    if ($script:SandboxProgressRS) {
        $script:SandboxProgressRS.Close()
        $script:SandboxProgressRS.Dispose()
        $script:SandboxProgressRS = $null
    }
    if (Test-Path $script:SandboxProgressFile) {
        Remove-Item $script:SandboxProgressFile -Force -ErrorAction SilentlyContinue
    }
}

function Test-Command {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $name,
        [Parameter(Mandatory=$true)]
        [ValidateNotNullOrEmpty()]
        [string]
        $type
    )

    try {
        $command = Get-Command -ErrorAction Stop $name
    }
    catch {
        Write-SynchronizedLog "ERROR: $name does not exist"
        return
    }

    $FILE_TYPE = & 'C:\Program Files\Git\usr\bin\file.exe' -b $command.Path
    if ( ($FILE_TYPE -match $type) -or (($type -eq "PE32") -and ($FILE_TYPE -eq "Zip archive, with extra data prepended")) -or (($type -eq "Zip archive data") -and ($FILE_TYPE -eq "data"))) {
        Write-SynchronizedLog "SUCCESS: $name exists and type matches $type"
    } else {
        $actual_type = & 'C:\Program Files\Git\usr\bin\file.exe' -b $command.Path
        Write-SynchronizedLog "ERROR: $name exists but is not of type $type. Type is $actual_type"
    }
}

# Computes the UserChoice hash that Explorer uses to validate a default app choice.
# Algorithm as reverse engineered by PS-SFTA (https://github.com/DanysysTeam/PS-SFTA).
function Get-UserChoiceHash {
    param (
        [Parameter(Mandatory=$true)] [string]$Extension,
        [Parameter(Mandatory=$true)] [string]$ProgId,
        [Parameter(Mandatory=$true)] [string]$UserSid,
        [Parameter(Mandatory=$true)] [DateTime]$Timestamp
    )

    # Timestamp is the UserChoice key's last write time, truncated to the minute.
    $t = [DateTime]::new($Timestamp.Year, $Timestamp.Month, $Timestamp.Day, $Timestamp.Hour, $Timestamp.Minute, 0, $Timestamp.Kind)
    $fileTime = $t.ToFileTime()
    $hexTime = (($fileTime -shr 32).ToString("x8") + ($fileTime -band 0xFFFFFFFFL).ToString("x8"))

    $experience = "User Choice set via Windows User Experience {D18B6DD5-6124-4341-9318-804003BAFA0B}"
    $baseInfo = "${Extension}${UserSid}${ProgId}${hexTime}${experience}".ToLowerInvariant()

    [byte[]]$data = [System.Text.Encoding]::Unicode.GetBytes($baseInfo) + [byte[]](0, 0)
    [byte[]]$md5 = [System.Security.Cryptography.MD5]::Create().ComputeHash($data)

    # 32-bit helpers: wrap to uint32, read little-endian uint32, multiply mod 2^32
    function ConvertTo-U32([long]$v) { return [uint32]($v -band 0xFFFFFFFFL) }
    function Get-U32At([int]$i) { return [uint32][BitConverter]::ToUInt32($data, $i) }
    # Multiply mod 2^32 in 16-bit halves so intermediate values stay below 2^63
    function Get-MulU32([uint32]$a, [uint32]$b) {
        $lo = [long]($a -band 0xFFFF) * $b
        $hi = ([long]($a -shr 16) * $b) -band 0xFFFF
        return [uint32](($lo + ($hi -shl 16)) -band 0xFFFFFFFFL)
    }

    $lengthBase = $data.Length
    $length = [int](($lengthBase -band 4) -le 1) + ($lengthBase -shr 2) - 1
    if ($length -le 1) { return "" }
    $pairs = (($length - 2) -shr 1) + 1

    $md51 = [uint32]([BitConverter]::ToUInt32($md5, 0) -bor 1)
    $md52 = [uint32]([BitConverter]::ToUInt32($md5, 4) -bor 1)

    # First pass
    $m1 = ConvertTo-U32 ([long]$md51 + 0x69FB0000L)
    $m2 = ConvertTo-U32 ([long]$md52 + 0x13DB0000L)
    [uint32]$h1 = 0; [uint32]$cache = 0; [uint32]$h2 = 0
    for ($p = 0; $p -lt $pairs; $p++) {
        $r0 = ConvertTo-U32 ([long](Get-U32At ($p * 8)) + $h1)
        $r1 = Get-U32At ($p * 8 + 4)
        $r2a = ConvertTo-U32 ([long](Get-MulU32 $r0 $m1) - [long](Get-MulU32 0x10FA9605L ($r0 -shr 16)))
        $r2b = ConvertTo-U32 ([long](Get-MulU32 0x79F8A395L $r2a) + [long](Get-MulU32 0x689B6B9FL ($r2a -shr 16)))
        $r3 = ConvertTo-U32 ([long](Get-MulU32 0xEA970001L $r2b) - [long](Get-MulU32 0x3C101569L ($r2b -shr 16)))
        $r4 = ConvertTo-U32 ([long]$r3 + $r1)
        $r5 = ConvertTo-U32 ([long]$cache + $r3)
        $r6a = ConvertTo-U32 ([long](Get-MulU32 $r4 $m2) - [long](Get-MulU32 0x3CE8EC25L ($r4 -shr 16)))
        $r6b = ConvertTo-U32 ([long](Get-MulU32 0x59C3AF2DL $r6a) - [long](Get-MulU32 0x2232E0F1L ($r6a -shr 16)))
        $h1 = ConvertTo-U32 ([long](Get-MulU32 0x1EC90001L $r6b) + [long](Get-MulU32 0x35BD1EC9L ($r6b -shr 16)))
        $h2 = ConvertTo-U32 ([long]$r5 + $h1)
        $cache = $h2
    }
    $a1 = $h1; $a2 = $h2

    # Second pass
    [uint32]$h1 = 0; [uint32]$cache = 0; [uint32]$h2 = 0
    for ($p = 0; $p -lt $pairs; $p++) {
        $r0 = ConvertTo-U32 ([long](Get-U32At ($p * 8)) + $h1)
        $r1a = Get-MulU32 $r0 $md51
        $r1b = ConvertTo-U32 ([long](Get-MulU32 0xB1110000L $r1a) - [long](Get-MulU32 0x30674EEFL ($r1a -shr 16)))
        $r2a = ConvertTo-U32 ([long](Get-MulU32 0x5B9F0000L $r1b) - [long](Get-MulU32 0x78F7A461L ($r1b -shr 16)))
        $r2b = ConvertTo-U32 ([long](Get-MulU32 0x12CEB96DL ($r2a -shr 16)) - [long](Get-MulU32 0x46930000L $r2a))
        $r3 = ConvertTo-U32 ([long](Get-MulU32 0x1D830000L $r2b) + [long](Get-MulU32 0x257E1D83L ($r2b -shr 16)))
        $r4a = Get-MulU32 $md52 (ConvertTo-U32 ([long]$r3 + (Get-U32At ($p * 8 + 4))))
        $r4b = ConvertTo-U32 ([long](Get-MulU32 0x16F50000L $r4a) - [long](Get-MulU32 0x5D8BE90BL ($r4a -shr 16)))
        $r5a = ConvertTo-U32 ([long](Get-MulU32 0x96FF0000L $r4b) - [long](Get-MulU32 0x2C7C6901L ($r4b -shr 16)))
        $r5b = ConvertTo-U32 ([long](Get-MulU32 0x2B890000L $r5a) + [long](Get-MulU32 0x7C932B89L ($r5a -shr 16)))
        $h1 = ConvertTo-U32 ([long](Get-MulU32 0x9F690000L $r5b) - [long](Get-MulU32 0x405B6097L ($r5b -shr 16)))
        $h2 = ConvertTo-U32 ([long]$h1 + $cache + $r3)
        $cache = $h2
    }

    $out = [BitConverter]::GetBytes([uint32]($a1 -bxor $h1)) + [BitConverter]::GetBytes([uint32]($a2 -bxor $h2))
    return [Convert]::ToBase64String($out)
}

# Deletes a UserChoice (or UserChoiceLatest) key under HKCU. Windows adds a deny
# SetValue rule to the keys it creates, so remove the deny rules first.
function Remove-UserChoiceKey {
    param (
        [Parameter(Mandatory=$true)] [string]$Path
    )

    $old = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($Path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]'ChangePermissions, ReadPermissions')
    if ($old) {
        $acl = $old.GetAccessControl()
        $acl.GetAccessRules($true, $false, [System.Security.Principal.SecurityIdentifier]) |
            Where-Object { $_.AccessControlType -eq "Deny" } |
            ForEach-Object { [void]$acl.RemoveAccessRuleSpecific($_) }
        $old.SetAccessControl($acl)
        $old.Close()
        [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKeyTree($Path, $false)
    }
}

# Makes ProgId the only program registered for a file extension. When several
# programs have registered for an extension (IrfanView, Notepad++ and Neovim
# can all do that) and there is no UserChoice that Explorer accepts, Explorer
# asks which app to use. Removes the other programs' OpenWithProgids entries,
# their file associations in RegisteredApplications and their SupportedTypes,
# and returns the names of what was removed.
function Remove-OtherFileHandler {
    param (
        [Parameter(Mandatory=$true)] [string]$Extension,
        [Parameter(Mandatory=$true)] [string]$ProgId
    )

    $removed = @()

    foreach ($root in "HKLM:\Software\Classes", "HKCU:\Software\Classes") {
        $key = "${root}\${Extension}\OpenWithProgids"
        if (Test-Path -LiteralPath $key) {
            foreach ($name in (Get-Item -LiteralPath $key).GetValueNames()) {
                if ($name -and $name -ne $ProgId) {
                    Remove-ItemProperty -LiteralPath $key -Name $name -ErrorAction SilentlyContinue
                    $removed += $name
                }
            }
        }
        if (Test-Path -LiteralPath "${root}\${Extension}\OpenWithList") {
            Remove-Item -LiteralPath "${root}\${Extension}\OpenWithList" -Recurse -Force -ErrorAction SilentlyContinue
            $removed += "OpenWithList"
        }

        # Programs that list the extension as a supported type in Applications\<exe>
        if (Test-Path -LiteralPath "${root}\Applications") {
            foreach ($app in Get-ChildItem -LiteralPath "${root}\Applications" -ErrorAction SilentlyContinue) {
                $types = Join-Path $app.PSPath "SupportedTypes"
                if ((Test-Path -LiteralPath $types) -and ($null -ne (Get-ItemProperty -LiteralPath $types -Name $Extension -ErrorAction SilentlyContinue))) {
                    Remove-ItemProperty -LiteralPath $types -Name $Extension -ErrorAction SilentlyContinue
                    $removed += $app.PSChildName
                }
            }
        }
    }

    # Programs registered as default-program candidates (Capabilities\FileAssociations)
    foreach ($hive in "HKLM:", "HKCU:") {
        foreach ($regApps in "${hive}\Software\RegisteredApplications", "${hive}\Software\WOW6432Node\RegisteredApplications") {
            if (-not (Test-Path -LiteralPath $regApps)) { continue }
            $item = Get-Item -LiteralPath $regApps
            foreach ($app in $item.GetValueNames()) {
                $capabilities = $item.GetValue($app)
                if (-not $app -or -not $capabilities) { continue }
                $assoc = "${hive}\${capabilities}\FileAssociations"
                if (-not (Test-Path -LiteralPath $assoc)) { continue }
                $value = (Get-ItemProperty -LiteralPath $assoc -Name $Extension -ErrorAction SilentlyContinue).$Extension
                if ($value -and $value -ne $ProgId) {
                    Remove-ItemProperty -LiteralPath $assoc -Name $Extension -ErrorAction SilentlyContinue
                    $removed += $app
                }
            }
        }
    }

    # Keep the chosen program in the Open with list
    $own = "HKCU:\Software\Classes\${Extension}\OpenWithProgids"
    if (-not (Test-Path -LiteralPath $own)) {
        New-Item -Path $own | Out-Null
    }
    New-ItemProperty -LiteralPath $own -Name $ProgId -PropertyType None -Value ([byte[]]@()) -Force | Out-Null

    return $removed
}

# Sets the default app for a file extension for the current user. A UserChoice
# entry without a valid hash is ignored by Explorer, which then asks which app to use.
function Set-UserFileAssociation {
    param (
        [Parameter(Mandatory=$true)] [string]$Extension,
        [Parameter(Mandatory=$true)] [string]$ProgId
    )

    $path = "Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\${Extension}\UserChoice"
    $sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value

    for ($i = 0; $i -lt 3; $i++) {
        try {
            Remove-UserChoiceKey -Path $path
            $now = [DateTime]::Now
            $hash = Get-UserChoiceHash -Extension $Extension -ProgId $ProgId -UserSid $sid -Timestamp $now
            $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($path)
            $key.SetValue("ProgId", $ProgId)
            $key.SetValue("Hash", $hash)
            $key.Close()
        } catch {
            Write-DateLog "WARNING: Failed to set ${Extension} to ${ProgId}: $_"
            return $false
        }
        # The hash covers the key's last write time to the minute, retry if the minute changed
        if ([DateTime]::Now.ToString("yyyyMMddHHmm") -eq $now.ToString("yyyyMMddHHmm")) {
            return $true
        }
    }
    return $false
}

# Functions to help install programs
function Install-Apimonitor {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-apimonitor.txt")) {
        Write-Output "Installing API Monitor"
        & ${SETUP_PATH}\apimonitor64.exe /s /v/qn
        Add-ToUserPath "${env:ProgramFiles(x86)}\rohitab.com\API Monitor"
        Add-shortcut -SourceLnk "${HOME}\Desktop\dfirws\OS\Windows\apimonitor-x86.lnk" -DestinationPath "${env:ProgramFiles(x86)}\rohitab.com\API Monitor\apimonitor-x86.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\OS\Windows\apimonitor-x64.lnk" -DestinationPath "${env:ProgramFiles(x86)}\rohitab.com\API Monitor\apimonitor-x64.exe"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-apimonitor.txt" | Out-Null
    } else {
        Write-Output "API Monitor is already installed"
    }
}

function Install-Autopsy {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-autopsy.txt")) {
        Write-Output "Installing Autopsy"
        Start-Process -Wait msiexec.exe -ArgumentList "/i ${SETUP_PATH}\autopsy.msi /qn /norestart"
        if (!(Test-Path "${HOME}\Desktop\dfirws\Forensics")) {
            New-Item -ItemType Directory -Path "${HOME}\Desktop\dfirws\Forensics" | Out-Null
        }
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Forensics\Autopsy (runs dfirws-install -Autopsy).lnk"
        Copy-Item "${env:ProgramData}\Microsoft\Windows\Start Menu\Programs\Autopsy\Autopsy*.lnk" "${HOME}\Desktop\dfirws\Forensics\Autopsy.lnk" -Force
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-autopsy.txt" | Out-Null
    } else {
        Write-Output "Autopsy is already installed"
    }
}

function Install-BinaryNinja {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-binaryninja.txt")) {
        Write-Output "Installing Binary Ninja"
        Start-Process -Wait "${SETUP_PATH}\binaryninja.exe" -ArgumentList '/S /V"/qn REBOOT=ReallySuppress"'
        Copy-Item "${HOME}\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Binary Ninja\Binary Ninja.lnk" "${HOME}\Desktop\dfirws\Reverse Engineering\Binary Ninja.lnk" -Force
        Copy-Item "${HOME}\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Binary Ninja\Binary Ninja.lnk" "${HOME}\Desktop\Binary Ninja.lnk" -Force
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Reverse Engineering\Binary Ninja (runs dfirws-install -BinaryNinja).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-binaryninja.txt" | Out-Null
    } else {
        Write-Output "Binary Ninja is already installed"
    }
}

function Install-BurpSuite {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-burpsuite.txt")) {
        Write-Output "Installing Burp Suite"
        Start-Process -Wait "${SETUP_PATH}\burp.exe" -ArgumentList '-q'
        Add-ToUserPath "${env:ProgramFiles}\BurpSuiteCommunity"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\IR\burp.lnk" -DestinationPath "${env:ProgramFiles}\BurpSuiteCommunity\BurpSuiteCommunity.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\BurpSuiteCommunity\BurpSuiteCommunity.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\burp.lnk" -DestinationPath "${env:ProgramFiles}\BurpSuiteCommunity\BurpSuiteCommunity.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\BurpSuiteCommunity\BurpSuiteCommunity.exe"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Network\Burp Suite (runs dfirws-install -BurpSuite).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-burpsuite.txt" | Out-Null
    } else {
        Write-Output "Burp Suite is already installed"
    }
}

function Install-Chrome {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-chrome.txt")) {
        Write-Output "Installing Chrome"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\chrome.msi /qn /norestart"
        Add-ToUserPath "${env:ProgramFiles}\Google\Chrome\Application"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\Browsers\Chrome (runs dfirws-install -Chrome).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-chrome.txt" | Out-Null
    } else {
        Write-Output "Chrome is already installed"
    }
}

function Install-ClamAV {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-clamav.txt")) {
        $env:Path = "C:\Windows\System32;" + [System.Environment]::GetEnvironmentVariable("Path", "User")
        Write-Output "Installing ClamAV"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\clamav.msi /qn /norestart"
        Add-ToUserPath "${env:ProgramFiles}\ClamAV"
        (Get-Content 'C:\Program Files\ClamAV\conf_examples\clamd.conf.sample').Replace("Example", "#Example") | Out-File -FilePath 'C:\Program Files\ClamAV\clamd.conf' -Encoding "ascii"
        (Get-Content 'C:\Program Files\ClamAV\conf_examples\freshclam.conf.sample').Replace("Example", "#Example") | Out-File -FilePath 'C:\Program Files\ClamAV\freshclam.conf' -Encoding "ascii"
        Write-Output 'DatabaseDirectory "C:\Tools\ClamAV\db"' | Out-File -Append 'C:\Program Files\ClamAV\clamd.conf'
        Write-Output 'DatabaseDirectory "C:\Tools\ClamAV\db"' | Out-File -Append 'C:\Program Files\ClamAV\freshclam.conf'
        if (Test-Path "${env:ProgramFiles}\ClamAV\clamscan.exe") {
            Import-OnDemandContextMenu -Name ClamAV
        }
        if (!(Test-Path "${HOME}\Desktop\dfirws\Malware Analysis")) {
            New-Item -ItemType Directory -Path "${HOME}\Desktop\dfirws\Malware Analysis" | Out-Null
        }
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\clambc.exe (Bytecode Testing Tool).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command clambc.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\clamconf.exe (Configuration Tool).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command clamconf.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\clamd.exe (Daemon).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command clamd.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\clamdscan.exe (Daemon Client).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command clamdscan.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\clamdtop.exe (Monitoring Tool).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command clamdtop.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\clamscan.exe (Scanner).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command clamscan.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\clamsubmit.exe (Malware and False Positive Reporting Tool).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command clamsubmit.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\freshclam.exe (Database Updater).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command freshclam.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Malware Analysis\sigtool.exe (Signature Tool).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command sigtool.exe -h"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Malware Analysis\clamav (runs dfirws-install -ClamAV).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-clamav.txt" | Out-Null
    } else {
        Write-Output "ClamAV is already installed"
    }
}

function Install-CMDer {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-cmder.txt")) {
        Write-Output "Installing Cmder"
        & $SEVENZIP x -aoa "${SETUP_PATH}\cmder.7z" -o"${env:ProgramFiles}\cmder" | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\cmder"
        Add-ToUserPath "${env:ProgramFiles}\cmder\bin"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\cmder.lnk" -DestinationPath "${env:ProgramFiles}\cmder\cmder.exe" -WorkingDirectory "${HOME}\Desktop"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\cmder.lnk" -DestinationPath "${env:ProgramFiles}\cmder\cmder.exe" -WorkingDirectory "${HOME}\Desktop"
        Write-Output "$VENV\default\scripts\activate.bat" | Out-File -Append -Encoding "ascii" ${env:ProgramFiles}\cmder\config\user_profile.cmd
        & "${env:ProgramFiles}\cmder\cmder.exe" /REGISTER ALL
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\cmder (runs dfirws-install -Cmder).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-cmder.txt" | Out-Null
    } else {
        Write-Output "Cmder is already installed"
    }
}

function Install-DCode {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-dcode.txt")) {
        Write-Output "Installing DCode"
        Start-Process -Wait "${SETUP_PATH}\dcode\dcode.exe" -ArgumentList '/CURRENTUSER /VERYSILENT /NORESTART'
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\DCode (runs dfirws-install -DCode).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-dcode.txt" | Out-Null
    } else {
        Write-Output "DCode is already installed"
    }
}

function Install-Dbeaver {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-dbeaver.txt")) {
        Write-Output "Installing DBeaver"
        & "C:\Windows\system32\robocopy.exe" /MT:96 /MIR "${TOOLS}\dbeaver" "${env:ProgramFiles}\dbeaver" | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\dbeaver"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-dbeaver.txt" | Out-Null
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\Database\dbeaver (runs dfirws-install -DBeaver).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Files and apps\Database\dbeaver (Universal Database Tool).lnk" -DestinationPath "${env:ProgramFiles}\dbeaver\dbeaver.exe"
    } else {
        Write-Output "DBeaver is already installed"
    }

}

function Install-Dokany {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-dokany.txt")) {
        Write-Output "Installing Dokany"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\dokany.msi /qn /norestart"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Memory\Dokany (runs dfirws-install -Dokany).lnk"
        Import-OnDemandContextMenu -Name "Dokany"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-dokany.txt" | Out-Null
    } else {
        Write-Output "Dokany is already installed"
    }
}

function Install-Fibratus {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-fibratus.txt")) {
        Write-Output "Installing Fibratus"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\fibratus.msi /qn /norestart"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-fibratus.txt" | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\Fibratus\bin"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\OS\Windows\fibratus (runs dfirws-install -Fibratus).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\OS\Windows\fibratus documentation (needs internet access).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-command ${HOME}\Documents\tools\utils\start_fibratus.bat"
    } else {
        Write-Output "Fibratus is already installed"
    }
}

function Install-Firefox {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-firefox.txt")) {
        Write-Output "Installing Firefox"
        Start-Process -Wait "${SETUP_PATH}\firefox.exe" -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\Browsers\Firefox (runs dfirws-install -Firefox).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\Browsers\Firefox.lnk" -DestinationPath "${env:ProgramFiles}\Mozilla Firefox\firefox.exe"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-firefox.txt" | Out-Null
    } else {
        Write-Output "Firefox is already installed"
    }
}

function Install-ForensicTimeliner {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-forensictimeliner.txt")) {
        Write-Output "Installing Forensic Timeliner"
        $TERMINAL_INSTALL_DIR = ((Get-ChildItem "$env:ProgramFiles\Windows Terminal").Name | Select-String "terminal" | Select-Object -Last 1)
        $TERMINAL_INSTALL_LOCATION = "$env:ProgramFiles\Windows Terminal\$TERMINAL_INSTALL_DIR"
        $CLI_TOOL = "${TERMINAL_INSTALL_LOCATION}\wt.exe"
        $CLI_TOOL_ARGS = "-w 0 new-tab --reloadEnvironment C:\Program Files\PowerShell\7\pwsh.exe -NoExit"

        & $SEVENZIP x -aoa "${SETUP_PATH}\ForensicTimeliner.zip" -o"${env:ProgramFiles}\ForensicTimeliner" | Out-Null
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\IR\Forensic Timeliner (runs dfirws-install -ForensicTimeliner).lnk"
        Add-ToUserPath "${env:ProgramFiles}\ForensicTimeliner"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\IR\Forensic Timeliner.lnk" -DestinationPath "${CLI_TOOL}" -WorkingDirectory "${HOME}\Desktop" -Arguments "${CLI_TOOL_ARGS} -command ForensicTimeliner -h"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-forensictimeliner.txt" | Out-Null
    } else {
        Write-Output "Forensic Timeliner is already installed"
    }
}

function Install-FoxitReader {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-foxitreader.txt")) {
        Write-Output "Installing Foxit Reader"
        Start-Process -Wait -FilePath "${SETUP_PATH}\foxitreader.exe" -ArgumentList "/quiet /DisableInternet"
        if (!(Test-Path -LiteralPath "C:\Program Files\Foxit Software\Foxit PDF Reader\FoxitPDFReader.exe")) {
            throw "FoxitReader installer did not produce the expected executable"
        }
        Import-OnDemandContextMenu -Name FoxitReader
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\PDF\Foxit Reader for pdf files (runs dfirws-install -FoxitReader).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-foxitreader.txt" | Out-Null
    } else {
        Write-Output "Foxit Reader is already installed"
    }

}

function Install-FQLite {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-fqlite.txt")) {
        Write-Output "Installing FQLite"
        # fqlite.exe is a jpackage-produced wrapper that extracts its embedded
        # main.msi into %TEMP%\<id>.tmp\ via close() + MoveFileEx(..., 3)
        # (jdk.jpackage WinFileUtils.cpp / MsiWrapper.cpp). In Windows Sandbox
        # the wcifs mini-filter can briefly hold the freshly-closed jds<id>.tmp
        # between close and rename, producing ERROR_SHARING_VIOLATION (32) and
        # a blocking modal dialog. Bypass the wrapper: jpackage stores main.msi
        # as a Win32 PE resource (RT_RCDATA, name "msi"); pull it out directly
        # via LoadLibraryEx/FindResource/LoadResource and install with msiexec.
        $fqliteInstalled = $false
        $fqliteExtract = "${WSDFIR_TEMP}\fqlite-extract"
        if (Test-Path $fqliteExtract) {
            Remove-Item -Recurse -Force $fqliteExtract | Out-Null
        }
        New-Item -ItemType Directory -Force -Path $fqliteExtract | Out-Null
        $fqliteMsiPath = Join-Path $fqliteExtract "fqlite.msi"

        if (-not ('Dfirws.PeResource' -as [type])) {
            Add-Type -TypeDefinition @"
using System;
using System.IO;
using System.Runtime.InteropServices;
namespace Dfirws {
    public static class PeResource {
        [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
        static extern IntPtr LoadLibraryExW(string lpFileName, IntPtr hFile, uint dwFlags);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern bool FreeLibrary(IntPtr hModule);
        [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
        static extern IntPtr FindResourceW(IntPtr hModule, string lpName, IntPtr lpType);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern IntPtr LoadResource(IntPtr hModule, IntPtr hResInfo);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern IntPtr LockResource(IntPtr hResData);
        [DllImport("kernel32.dll", SetLastError=true)]
        static extern uint SizeofResource(IntPtr hModule, IntPtr hResInfo);

        const uint LOAD_LIBRARY_AS_DATAFILE = 0x00000002;
        const uint LOAD_LIBRARY_AS_IMAGE_RESOURCE = 0x00000020;

        public static bool Extract(string exePath, string resName, int resType, string outPath) {
            IntPtr hMod = LoadLibraryExW(exePath, IntPtr.Zero,
                LOAD_LIBRARY_AS_DATAFILE | LOAD_LIBRARY_AS_IMAGE_RESOURCE);
            if (hMod == IntPtr.Zero) return false;
            try {
                IntPtr hRes = FindResourceW(hMod, resName, (IntPtr)resType);
                if (hRes == IntPtr.Zero) return false;
                uint size = SizeofResource(hMod, hRes);
                if (size == 0) return false;
                IntPtr hData = LoadResource(hMod, hRes);
                if (hData == IntPtr.Zero) return false;
                IntPtr pData = LockResource(hData);
                if (pData == IntPtr.Zero) return false;
                byte[] buf = new byte[size];
                Marshal.Copy(pData, buf, 0, (int)size);
                File.WriteAllBytes(outPath, buf);
                return true;
            } finally {
                FreeLibrary(hMod);
            }
        }
    }
}
"@
        }

        # RT_RCDATA = 10; jpackage names the embedded MSI resource "msi".
        $extracted = [Dfirws.PeResource]::Extract("${SETUP_PATH}\fqlite.exe", "msi", 10, $fqliteMsiPath)
        if ($extracted -and (Test-Path $fqliteMsiPath)) {
            $magic = [byte[]]::new(8)
            $fs = [System.IO.File]::OpenRead($fqliteMsiPath)
            try { [void]$fs.Read($magic, 0, 8) } finally { $fs.Dispose() }
            if ([BitConverter]::ToString($magic) -eq "D0-CF-11-E0-A1-B1-1A-E1") {
                Start-Process -Wait msiexec -ArgumentList "/i `"$fqliteMsiPath`" /qn /norestart"
                $fqliteInstalled = $true
            } else {
                Write-Output "ERROR: Extracted MSI resource from fqlite.exe is not a valid MSI (magic: $([BitConverter]::ToString($magic)))."
            }
        } else {
            Write-Output "ERROR: Could not locate RT_RCDATA 'msi' resource inside fqlite.exe (LastError: $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))."
        }

        Remove-Item -Recurse -Force $fqliteExtract -ErrorAction SilentlyContinue | Out-Null
        if (-not $fqliteInstalled) { return }
        if (Test-Path "${HOME}\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Unknown\fqlite.lnk") {
            Copy-Item "${HOME}\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Unknown\fqlite.lnk" "${HOME}\Desktop\dfirws\Files and apps\Database\fqlite.lnk" -Force
            Copy-Item "${HOME}\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Unknown\fqlite.lnk" "${HOME}\Desktop\fqlite.lnk" -Force
        }
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\Database\fqlite (runs dfirws-install -FQLite).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-fqlite.txt" | Out-Null
    } else {
        Write-Output "FQLite is already installed"
    }
}

function Install-Git {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-git.txt")) {
        Write-Output "Installing Git"
        & "${SETUP_PATH}\git.exe" /VERYSILENT /NORESTART /NOCANCEL /SP- /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS /COMPONENTS="icons,ext\reg\shellhere,assoc,assoc_sh" | Out-Null
        if (Test-Path "${LOCAL_PATH}\.bashrc") {
            Copy-Item "${LOCAL_PATH}\.bashrc" "${HOME}\.bashrc" -Force
        } elseif (Test-Path "${LOCAL_PATH}\defaults\.bashrc") {
            Copy-Item "${LOCAL_PATH}\defaults\.bashrc" "${HOME}\.bashrc" -Force
        }
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-git.txt" | Out-Null
    } else {
        Write-Output "Git is already installed"
    }
}

function Install-GoLang {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-golang.txt")) {
        Write-Output "Installing GoLang"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\golang.msi /qn /norestart"
        Add-ToUserPath "${env:ProgramFiles}\Go\bin"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Programming\Go\GoLang (runs dfirws-install -GoLang).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-golang.txt" | Out-Null
    } else {
        Write-Output "GoLang is already installed"
    }
}

function Install-GoogleEarth {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-googleearth.txt")) {
        Write-Output "Installing Google Earth"
        Start-Process -Wait "${SETUP_PATH}\googleearth.exe" -ArgumentList 'OMAHA=1'
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\Google Earth (runs dfirws-install -GoogleEarth).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\Google Earth.lnk" -DestinationPath "${env:ProgramFiles}\Google\Google Earth Pro\client\googleearth.exe"
        Import-OnDemandContextMenu -Name "GoogleEarth"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-googleearth.txt" | Out-Null
    } else {
        Write-Output "Google Earth is already installed"
    }
}

function Install-Gpg4win {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-gpg4win.txt")) {
        Write-Output "Installing Gpg4win"
        Start-Process -Wait "${SETUP_PATH}\gpg4win.exe" -ArgumentList '/S /V"/qn REBOOT=ReallySuppress"'
        # Gpg4win 5 and later are 64-bit and install under Program Files; older releases used Program Files (x86).
        $kleopatra = @("${env:ProgramFiles}\Gpg4win\bin\kleopatra.exe", "${env:ProgramFiles(x86)}\Gpg4win\bin\kleopatra.exe") |
            Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if (!$kleopatra) {
            throw "Gpg4win installation did not produce kleopatra.exe"
        }
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\Cryptography\gpg4win (runs dfirws-install -Gpg4win).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\Cryptography\Kleopatra.lnk" -DestinationPath "$kleopatra"
        # Kleopatra refuses to start when elevated (default in Windows Sandbox) unless
        # HKCU\Software\<organization>\kleopatra\AllowRunningAsAdmin is "I_KNOW_THE_RISKS".
        # The organization is a build-time setting (KDE upstream), so set it for both.
        foreach ($org in @("KDE", "GnuPG", "Gpg4win")) {
            $kleoKey = "HKCU:\Software\${org}\kleopatra"
            New-Item -Path $kleoKey -Force | Out-Null
            New-ItemProperty -Path $kleoKey -Name "AllowRunningAsAdmin" -PropertyType String -Value "I_KNOW_THE_RISKS" -Force | Out-Null
        }
        Import-OnDemandContextMenu -Name "Gpg4win"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-gpg4win.txt" | Out-Null
    } else {
        Write-Output "Gpg4win is already installed"
    }

}

function Install-Hashcat {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-hashcat.txt")) {
        Write-Output "Installing Hashcat"
        Copy-Item -Recurse "${TOOLS}\hashcat" "${env:ProgramFiles}" -Force
        Add-ToUserPath "${env:ProgramFiles}\hashcat"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\Crypto\hashcat.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${env:ProgramFiles}\hashcat"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\Crypto\hashcat (runs dfirws-install -Hashcat).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-hashcat.txt" | Out-Null
    } else {
        Write-Output "Hashcat is already installed"
    }
}

function Install-Jadx {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-jadx.txt")) {
        Write-Output "Installing Jadx"
        & $SEVENZIP x -aoa "${SETUP_PATH}\jadx.zip" -o"${env:ProgramFiles}\jadx" | Out-Null
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Programming\Java\jadx-gui.lnk" -DestinationPath "${env:ProgramFiles}\jadx\bin\jadx-gui.bat"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Programming\Java\Jadx (runs dfirws-install -Jadx).lnk"
        Import-OnDemandContextMenu -Name "Jadx"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-jadx.txt" | Out-Null
    } else {
        Write-Output "Jadx is already installed"
    }
}

function Install-Kape {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-kape.txt")) {
        if (Test-Path "${SETUP_PATH}\KAPE" ) {
           Write-Output "Installing Kape"
            Copy-Item -Recurse "${SETUP_PATH}\KAPE" "${env:ProgramFiles}" -Force
            Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\IR\gkape.lnk" -DestinationPath "${env:ProgramFiles}\KAPE\gkape.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\KAPE\gkape.exe"
            Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\IR\kape (Krolls Artifact Parser and Extractor).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command kape --help"
            Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\IR\Kape (runs dfirws-install -Kape).lnk"
            New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-kape.txt" | Out-Null
        } else {
            Write-Output "KAPE not found in ${SETUP_PATH}"
        }
    } else {
        Write-Output "Kape is already installed"
    }
}

function Install-Kanvas {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-kanvas.txt")) {
        Write-Output "Installing Kanvas"
        Copy-Item -Recurse "${VENV}\kanvas" "${env:ProgramFiles}" -Force | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\Kanvas"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\IR\Kanvas.py (case management for incident response).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command venv.ps1 -Kanvas ; Kanvas.py"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\IR\Kanvas (runs dfirws-install -Kanvas).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-kanvas.txt" | Out-Null
    } else {
        Write-Output "Kanvas is already installed"
    }
}

function Install-LibreOffice {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-libreoffice.txt")) {
        Write-Output "Installing LibreOffice"
        Start-Process -Wait msiexec -ArgumentList "/qb /i ${SETUP_PATH}\LibreOffice.msi /l* ${WSDFIR_TEMP}\LibreOffice_install_log.txt REGISTER_ALL_MSO_TYPES=1 UI_LANGS=en_US ISCHECKFORPRODUCTUPDATES=0 REBOOTYESNO=No QUICKSTART=0 ADDLOCAL=ALL VC_REDIST=0 REMOVE=gm_o_Onlineupdate,gm_r_ex_Dictionary_Af,gm_r_ex_Dictionary_An,gm_r_ex_Dictionary_Ar,gm_r_ex_Dictionary_Be,gm_r_ex_Dictionary_Bg,gm_r_ex_Dictionary_Bn,gm_r_ex_Dictionary_Bo,gm_r_ex_Dictionary_Br,gm_r_ex_Dictionary_Pt_Br,gm_r_ex_Dictionary_Bs,gm_r_ex_Dictionary_Pt_Pt,gm_r_ex_Dictionary_Ca,gm_r_ex_Dictionary_Cs,gm_r_ex_Dictionary_Da,gm_r_ex_Dictionary_Nl,gm_r_ex_Dictionary_Et,gm_r_ex_Dictionary_Gd,gm_r_ex_Dictionary_Gl,gm_r_ex_Dictionary_Gu,gm_r_ex_Dictionary_He,gm_r_ex_Dictionary_Hi,gm_r_ex_Dictionary_Hu,gm_r_ex_Dictionary_Lt,gm_r_ex_Dictionary_Lv,gm_r_ex_Dictionary_Ne,gm_r_ex_Dictionary_No,gm_r_ex_Dictionary_Oc,gm_r_ex_Dictionary_Pl,gm_r_ex_Dictionary_Ro,gm_r_ex_Dictionary_Ru,gm_r_ex_Dictionary_Si,gm_r_ex_Dictionary_Sk,gm_r_ex_Dictionary_Sl,gm_r_ex_Dictionary_El,gm_r_ex_Dictionary_Es,gm_r_ex_Dictionary_Te,gm_r_ex_Dictionary_Th,gm_r_ex_Dictionary_Tr,gm_r_ex_Dictionary_Uk,gm_r_ex_Dictionary_Vi,gm_r_ex_Dictionary_Zu,gm_r_ex_Dictionary_Sq,gm_r_ex_Dictionary_Hr,gm_r_ex_Dictionary_De,gm_r_ex_Dictionary_Id,gm_r_ex_Dictionary_Is,gm_r_ex_Dictionary_Ko,gm_r_ex_Dictionary_Lo,gm_r_ex_Dictionary_Mn,gm_r_ex_Dictionary_Sr,gm_r_ex_Dictionary_Eo,gm_r_ex_Dictionary_It,gm_r_ex_Dictionary_Fr"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\Office\LibreOffice (runs dfirws-install -LibreOffice).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Files and apps\Office\LibreOffice.lnk" -DestinationPath "${env:ProgramFiles}\LibreOffice\program\soffice.exe"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-libreoffice.txt" | Out-Null
    } else {
        Write-Output "LibreOffice is already installed"
    }
}

function Install-LogBoost {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-logboost.txt")) {
        Write-Output "Installing LogBoost"
        Copy-Item -Recurse "${TOOLS}\logboost" "${env:ProgramFiles}" -Force | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\logboost"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Files and apps\Log\logboost.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${env:ProgramFiles}\logboost" -Arguments "-NoExit -command logboost.exe -h"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\Log\logboost (runs dfirws-install -LogBoost).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-logboost.txt" | Out-Null
    } else {
        Write-Output "LogBoost is already installed"
    }
}

function Install-Loki {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-loki.txt")) {
        Write-Output "Installing Loki"
        & $SEVENZIP x -aoa "${SETUP_PATH}\loki.zip" -o"${env:ProgramFiles}\loki" | Out-Null
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Signatures and information\loki.lnk" -DestinationPath "${env:ProgramFiles}\loki\loki.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\loki.lnk" -DestinationPath "${env:ProgramFiles}\loki\loki.exe"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Signatures and information\loki (runs dfirws-install -Loki).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-loki.txt" | Out-Null
    } else {
        Write-Output "Loki is already installed"
    }
}

function Install-Malcat {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-malcat.txt")) {
        Write-Output "Installing Malcat"
        & $SEVENZIP x -aoa "${SETUP_PATH}\malcat.zip" -o"${env:ProgramFiles}\malcat" | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\malcat\bin"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-malcat.txt" | Out-Null
    } else {
        Write-Output "Malcat is already installed"
    }
}

function Install-Neo4j {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-neo4j.txt")) {
        Write-Output "Installing Neo4j"
        Add-ToUserPath "${env:ProgramFiles}\neo4j\bin"
        Add-ToUserPath "C:\Windows\System32\WindowsPowerShell\v1.0"
        $env:Path = "C:\Windows\System32\WindowsPowerShell\v1.0;${NEO_JAVA}\bin;" + [System.Environment]::GetEnvironmentVariable("Path", "User") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "Machine")
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\microsoft-jdk-21.msi ADDLOCAL=FeatureMain,FeatureEnvironment,FeatureJarFileRunWith,FeatureJavaHome INSTALLDIR=$NEO_JAVA /qn /norestart"
        & $SEVENZIP x -aoa "${SETUP_PATH}\neo4j.zip" -o"${env:ProgramFiles}" | Out-Null
        Move-Item ${env:ProgramFiles}\neo4j-community* ${env:ProgramFiles}\neo4j
        $env:JAVA_HOME = "$NEO_JAVA"
        # The JVM reports "WARNING: Using incubator modules: jdk.incubator.vector" on
        # stderr, which install_all.ps1 logs as a warning. Neo4j also warns that the
        # folder is owned by Administrators and not by the user, but WDAGUtilityAccount
        # is a member of Administrators and can write to it. Pass on any other stderr.
        # Call the .bat: PowerShell would pick neo4j-admin.ps1, which starts Java itself
        # so its stderr bypasses this filter.
        & "${env:ProgramFiles}\neo4j\bin\neo4j-admin.bat" dbms set-initial-password neo4jneo4j 2>&1 | ForEach-Object {
            if ($_ -is [System.Management.Automation.ErrorRecord]) {
                if ("$_" -notmatch 'Using incubator modules|and user running this process .* differs, potentially resulting in a file permission problem') { [Console]::Error.WriteLine("$_") }
            } else {
                $_
            }
        }
        foreach ($lnkName in @("Neo4j 4 (runs dfirws-install -Neo4j).lnk", "Neo4j (runs dfirws-install -Neo4j).lnk")) {
            Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\Database\${lnkName}"
        }
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Files and apps\Database\Neo4j.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command neo4j.bat console"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-neo4j.txt" | Out-Null
    } else {
        Write-Output "Neo4j is already installed"
    }
}

function Install-Node {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-node.txt")) {
        Write-Output "Installing Node"
        Copy-Item -r "${TOOLS}\node" "${HOME}\Desktop" -Force
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Programming\Node\Node (runs dfirws-install -Node).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-node.txt" | Out-Null
    } else {
        Write-Output "Node is already installed"
    }
}

function Install-Obsidian {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-obsidian.txt")) {
        Write-Output "Installing Obsidian"
        # Obsidian's installer is Squirrel/Electron-based, not MSI/Inno-style, so it
        # may not honor - or may be confused by - the `/V"/qn REBOOT=ReallySuppress"`
        # MSI-passthrough flag below, and Squirrel installers are known to auto-launch
        # the app after a silent install completes. Wait with a timeout instead of
        # Start-Process -Wait so a misbehaving installer here can't block the rest of
        # the run indefinitely.
        try {
            $obsidianProc = Start-Process -PassThru "${SETUP_PATH}\obsidian.exe" -ArgumentList '/S /V"/qn REBOOT=ReallySuppress"'
            if (-not $obsidianProc.WaitForExit(120000)) {
                Write-Output "WARNING: Obsidian installer (PID $($obsidianProc.Id)) did not exit within 120s; continuing without waiting further."
            }
            # Obsidian uses a Squirrel/Electron installer that spawns a child process
            # (Update.exe) to perform the actual installation. Start-Process -Wait only
            # waits for the parent process, so the desktop shortcut may not exist yet.
            $retries = 0
            while (!(Test-Path "${HOME}\Desktop\Obsidian.lnk") -and $retries -lt 30) {
                Start-Sleep -Seconds 2
                $retries++
            }
            Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Editors\Obsidian (runs dfirws-install -Obsidian).lnk"
            if (Test-Path "${HOME}\Desktop\Obsidian.lnk") {
                Copy-Item "${HOME}\Desktop\Obsidian.lnk" "${HOME}\Desktop\dfirws\Editors\Obsidian.lnk" -Force
            } else {
                Write-Output "WARNING: Obsidian.lnk not found on Desktop after installation. Creating shortcut manually."
                Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Editors\Obsidian.lnk" -DestinationPath "${HOME}\AppData\Local\Programs\Obsidian\Obsidian.exe" -WorkingDirectory "${HOME}\Desktop"
            }
        }
        catch {
            Write-Output "ERROR in Install-Obsidian: $_"
        }
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-obsidian.txt" | Out-Null
    } else {
        Write-Output "Obsidian is already installed"
    }
}

function Install-OSFMount {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-osfmount.txt")) {
        Write-Output "Installing OSFMount"
        Start-Process -Wait "${SETUP_PATH}\osfmount.exe" -ArgumentList '/verysilent /norestart /suppressmsgboxes /norun /SP-'
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\Disk\OSFMount (runs dfirws-install -OSFMount).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Files and apps\Disk\osfmount.lnk" -DestinationPath "${env:ProgramFiles}\OSFMount\osfmount.exe"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-osfmount.txt" | Out-Null
    } else {
        Write-Output "OSFMount is already installed"
    }
}

function Install-OhMyPosh {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-ohmyposh.txt")) {
        Write-Output "Installing OhMyPosh"
        Add-AppxPackage "${SETUP_PATH}\oh-my-posh.msi"
        Write-Output "Installing OhMyPosh fonts"
        Start-Process -Wait "oh-my-posh.exe" -ArgumentList "font install ${SETUP_PATH}\${WSDFIR_FONT_NAME}.zip" | Out-Null
        Write-Output "Creating new shortcut"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\Oh-My-Posh.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command oh-my-posh.exe --help"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-ohmyposh.txt" | Out-Null
    } else {
        Write-Output "OhMyPosh is already installed"
    }
}

function Install-Neovim {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-neovim.txt")) {
        Write-Output "Installing Neovim"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\neovim.msi /qn /norestart"
        Add-ToUserPath "${env:ProgramFiles}\neovim\bin"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Editors\Neovim.lnk" -DestinationPath "${env:ProgramFiles}\neovim\bin\nvim.exe" -WorkingDirectory "${HOME}\Desktop"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\Neovim.lnk" -DestinationPath "${env:ProgramFiles}\neovim\bin\nvim.exe" -WorkingDirectory "${HOME}\Desktop"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Editors\Neovim (runs dfirws-install -Neovim).lnk"
        if (!(Test-Path "${env:LOCALAPPDATA}\nvim-data\site\spell")) {
            New-Item -ItemType Directory -Path "${env:LOCALAPPDATA}\nvim-data\site\spell" -Force | Out-Null
        }
        Copy-Item "${SETUP_PATH}\en.utf-8.spl" "${env:LOCALAPPDATA}\nvim-data\site\spell\en.utf-8.spl" -Force
        Copy-Item "${SETUP_PATH}\en.utf-8.sug" "${env:LOCALAPPDATA}\nvim-data\site\spell\en.utf-8.sug" -Force

        $ed = "C:\Program Files\Neovim\bin\nvim.exe"
        $menuKey = "HKCU:\Software\Classes\*\shell\EditWithNeovim"

        New-Item -Path "$menuKey\command" -Force | Out-Null

        # Text shown in the right-click menu
        Set-ItemProperty -Path $menuKey -Name "(default)" -Value "Edit with Neovim"

        # Icon (nvim.exe usually works fine as an icon source)
        New-ItemProperty -Path $menuKey -Name "Icon" -PropertyType String -Value "`"$($ed)`",0" -Force | Out-Null

        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-neovim.txt" | Out-Null
    } else {
        Write-Output "Neovim is already installed"
    }
}

function Install-PDFStreamDumper {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-pdfstreamdumper.txt")) {
        Write-Output "Installing PDFStreamDumper"
        Start-Process -Wait -FilePath "${SETUP_PATH}\PDFStreamDumper.exe" -ArgumentList "/verysilent"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Files and apps\PDF\pdfstreamdumper.lnk" -DestinationPath "${PDFSTREAMDUMPER_PATH}\PDFStreamDumper.exe"
        if (!(Test-Path -LiteralPath "${PDFSTREAMDUMPER_PATH}\PDFStreamDumper.exe")) {
            throw "PDFStreamDumper installer did not produce the expected executable"
        }
        Import-OnDemandContextMenu -Name PDFStreamDumper
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\PDF\pdfstreamdumper install (runs dfirws-install -PDFStreamDumper).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-pdfstreamdumper.txt" | Out-Null
    } else {
        Write-Output "PDFStreamDumper is already installed"
    }
}

function Install-PuTTY {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-putty.txt")) {
        Write-Output "Installing PuTTY"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\putty.msi /qn /norestart"
        Add-ToUserPath "${env:ProgramFiles}\PuTTY"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\pageant.lnk" -DestinationPath "${env:ProgramFiles}\PuTTY\pageant.exe" -WorkingDirectory "${HOME}\Desktop"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\plink.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command plink.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\pscp.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command pscp.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\psftp.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command psftp.exe -h"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\putty.lnk" -DestinationPath "${env:ProgramFiles}\PuTTY\putty.exe" -WorkingDirectory "${HOME}\Desktop"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\puttygen.lnk" -DestinationPath "${env:ProgramFiles}\PuTTY\puttygen.exe" -WorkingDirectory "${HOME}\Desktop"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Network\PuTTY (runs dfirws-install -PuTTY).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-putty.txt" | Out-Null
    } else {
        Write-Output "PuTTY is already installed"
    }
}

function Install-Qemu {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-qemu.txt")) {
        Write-Output "Installing Qemu"
        Start-Process -Wait "${SETUP_PATH}\qemu.exe" -ArgumentList '/S /V"/qn REBOOT=ReallySuppress"'
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Files and apps\qemu-img (QEMU disk image utility).lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command qemu-img.exe -h"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\qemu (runs dfirws-install -Qemu).lnk"
        if (!(Test-Path -LiteralPath "${env:ProgramFiles}\qemu\qemu-img.exe")) {
            throw "Qemu installation did not produce the expected executable"
        }
        Import-OnDemandContextMenu -Name Qemu
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-qemu.txt" | Out-Null
    } else {
        Write-Output "Qemu is already installed"
    }
}

function Install-Ruby {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-ruby.txt")) {
        Write-Output "Installing Ruby"
        & "${SETUP_PATH}\ruby.exe" /verysilent /allusers /dir="${env:ProgramFiles}\ruby"
        Add-ToUserPath "${env:ProgramFiles}\ruby\bin"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Programming\Ruby\ruby.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command ruby --help"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Programming\Ruby\ruby (runs dfirws-install -Ruby).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-ruby.txt" | Out-Null
    } else {
        Write-Output "Ruby is already installed"
    }
}

function Install-Rust {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-rust.txt")) {
        Write-Output "Installing Rust"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\rust.msi INSTALLDIR=${RUST_DIR} /qn /norestart"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Programming\Rust\rust (runs dfirws-install -Rust).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Programming\Rust\rust.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command rustc --help"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-rust.txt" | Out-Null
    } else {
        Write-Output "Rust is already installed"
    }
}

function Install-Tor {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-tor.txt")) {
        Write-Output "Installing Tor"
        Start-Process -Wait "${SETUP_PATH}\torbrowser.exe" -ArgumentList '/S /V"/qn REBOOT=ReallySuppress"'
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\Browsers\Tor Browser (runs dfirws-install -Tor).lnk"
        Copy-Item "${HOME}\Desktop\Tor Browser\Tor Browser.lnk" "${HOME}\Desktop\dfirws\Utilities\Browsers\" -Force
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-tor.txt" | Out-Null
    } else {
        Write-Output "Tor is already installed"
    }
}

function Install-Veracrypt {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-veracrypt.txt")) {
        Write-Output "Installing Veracrypt"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\veracrypt.msi /qn /norestart ACCEPTLICENSE=YES"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-veracrypt.txt" | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\VeraCrypt"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\Crypto\veracrypt (runs dfirws-install -Veracrypt).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\Crypto\veracrypt.lnk" -DestinationPath "${env:ProgramFiles}\VeraCrypt\VeraCrypt.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\VeraCrypt\VeraCrypt.exe"
    } else {
        Write-Output "Veracrypt is already installed"
    }
}

function Install-VisualStudioBuildTool {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-vsbuildtools.txt")) {
        if (!(Test-Path "${TOOLS}\VSLayout")) {
            Write-Output "You need to download the Visual Studio Build Tools with the command '.\downloadFiles.ps1 -VisualStudioBuildTools' first."
            return
        }

        & "${env:SystemRoot}\System32\reg.exe" add "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\CI\Policy" /v VerifiedAndReputablePolicyState /t REG_DWORD /d 0 /f
        "`n" | & "${env:SystemRoot}\System32\CiTool.exe" -r

        Write-Output "Installing Visual Studio Build Tools"

        Start-Process -Wait "${TOOLS}\VSLayout\vs_buildtools.exe" -ArgumentList "--noWeb --passive --norestart --force --add Microsoft.VisualStudio.Product.BuildTools --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --add Microsoft.VisualStudio.Component.VC.Tools.x86.x64 --add Microsoft.VisualStudio.Component.Windows10SDK.19041 --add Microsoft.VisualStudio.Component.TestTools.BuildTools --add Microsoft.VisualStudio.Component.VC.CMake.Project --add Microsoft.VisualStudio.Component.VC.CLI.Support --installPath C:\BuildTools"
        Copy-Item "${env:ProgramData}\Microsoft\Windows\Start Menu\Programs\Visual Studio 2019\Visual Studio Tools\Developer PowerShell for VS 2019.lnk" "${env:USERPROFILE}\Desktop"
        Copy-Item "${env:ProgramData}\Microsoft\Windows\Start Menu\Programs\Visual Studio 2019\Visual Studio Tools\Developer PowerShell for VS 2019.lnk" "${env:USERPROFILE}\Desktop\dfirws\Programming"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Programming\Visual Studio Buildtools (runs dfirws-install -VisualStudioBuildTools).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-vsbuildtools.txt" | Out-Null
        Write-Output "Visual Studio Build Tools installed"
    } else {
        Write-Output "Visual Studio Build Tools is already installed"
    }
}

function Install-VLC {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-vlc.txt")) {
        Write-Output "Installing VLC"
        Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\vlc_installer.msi /qn /norestart"
        if (!(Test-Path -LiteralPath "${env:ProgramFiles}\VideoLAN\VLC\vlc.exe")) {
            throw "VLC installation did not produce the expected executable"
        }
        # Skip the privacy question at the first start, and do not look for updates or media information online.
        $vlcSettings = "${env:APPDATA}\vlc\vlcrc"
        if (!(Test-Path -LiteralPath $vlcSettings)) {
            New-Item -ItemType Directory -Force -Path "${env:APPDATA}\vlc" | Out-Null
            Set-Content -LiteralPath $vlcSettings -Encoding Ascii -Value @(
                "[qt]", "qt-privacy-ask=0", "qt-updates-notif=0", "[core]", "metadata-network-access=0")
        }
        Import-OnDemandContextMenu -Name VLC
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-vlc.txt" | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\VideoLAN\VLC"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Utilities\Media\VLC (runs dfirws-install -VLC).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\Media\vlc.lnk" -DestinationPath "${env:ProgramFiles}\VideoLAN\VLC\vlc.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\VideoLAN\VLC\vlc.exe"
    } else {
        Write-Output "VLC is already installed"
    }
}

function Install-VSCode {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-vscode.txt")) {
        Write-Output "Installing Visual Studio Code"
        Start-Process -Wait "${SETUP_PATH}\vscode.exe" -ArgumentList '/verysilent /suppressmsgboxes /MERGETASKS="!runcode,!associatewithfiles,desktopicon,quicklaunchicon,addcontextmenufiles,addcontextmenufolders,addtopath"'
        if ($WSDFIR_VSCODE_C -eq "Yes") {
            if (Test-Path "${SETUP_PATH}\vscode\vscode-cpp.vsix") {
                & "${HOME}\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd" --install-extension "${SETUP_PATH}\vscode\vscode-cpp.vsix" 2>&1 | Out-Null
            } else {
                Write-DateLog "WARNING: vscode-cpp.vsix not found, skipping C++ extension installation"
            }
        }
        if ($WSDFIR_VSCODE_POWERSHELL -eq "Yes") {
            if (Test-Path "${SETUP_PATH}\vscode\vscode-powershell.vsix") {
                & "${HOME}\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd" --install-extension "${SETUP_PATH}\vscode\vscode-powershell.vsix" 2>&1 | Out-Null
            } else {
                Write-DateLog "WARNING: vscode-powershell.vsix not found, skipping PowerShell extension installation"
            }
        }
        if ($WSDFIR_VSCODE_PYTHON -eq "Yes") {
            if (Test-Path "${SETUP_PATH}\vscode\vscode-python.vsix") {
                & "${HOME}\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd" --install-extension "${SETUP_PATH}\vscode\vscode-python.vsix" 2>&1 | Out-Null
            } else {
                Write-DateLog "WARNING: vscode-python.vsix not found, skipping Python extension installation"
            }
        }
        if ($WSDFIR_VSCODE_SPELL -eq "Yes") {
            if (Test-Path "${SETUP_PATH}\vscode\vscode-spell-checker.vsix") {
                & "${HOME}\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd" --install-extension "${SETUP_PATH}\vscode\vscode-spell-checker.vsix" 2>&1 | Out-Null
            } else {
                Write-DateLog "WARNING: vscode-spell-checker.vsix not found, skipping Spell Checker extension installation"
            }
        }
        if ($WSDFIR_VSCODE_MERMAID -eq "Yes") {
            if (Test-Path "${SETUP_PATH}\vscode\vscode-mermaid.vsix") {
                & "${HOME}\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd" --install-extension "${SETUP_PATH}\vscode\vscode-mermaid.vsix" 2>&1 | Out-Null
            } else {
                Write-DateLog "WARNING: vscode-mermaid.vsix not found, skipping Mermaid extension installation"
            }
        }
        if ($WSDFIR_VSCODE_RUFF -eq "Yes") {
            if (Test-Path "${SETUP_PATH}\vscode\vscode-ruff.vsix") {
                & "${HOME}\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd" --install-extension "${SETUP_PATH}\vscode\vscode-ruff.vsix" 2>&1 | Out-Null
            } else {
                Write-DateLog "WARNING: vscode-ruff.vsix not found, skipping Ruff extension installation"
            }
        }
        if ($WSDFIR_VSCODE_SHELLCHECK -eq "Yes") {
            if (Test-Path "${SETUP_PATH}\vscode\vscode-shellcheck.vsix") {
                & "${HOME}\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd" --install-extension "${SETUP_PATH}\vscode\vscode-shellcheck.vsix" 2>&1 | Out-Null
            } else {
                Write-DateLog "WARNING: vscode-shellcheck.vsix not found, skipping ShellCheck extension installation"
            }
        }
        if ($WSDFIR_VSCODE_YARA -eq "Yes") {
            if (Test-Path "${SETUP_PATH}\vscode\vscode-yara.vsix") {
                & "${HOME}\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd" --install-extension "${SETUP_PATH}\vscode\vscode-yara.vsix" 2>&1 | Out-Null
            } else {
                Write-DateLog "WARNING: vscode-yara.vsix not found, skipping YARA extension installation"
            }
        }
        if (Test-Path "${HOME}\.vscode\argv.json") {
            (Get-Content "${HOME}\.vscode\argv.json").Replace('"enable-crash-reporter": true,"', '"enable-crash-reporter": false,"') | Set-Content "${HOME}\.vscode\argv.json" -Force
        }
        if (!(Test-Path "${HOME}\AppData\Roaming\Code\User")) {
            New-Item -Path "${HOME}\AppData\Roaming\Code\User" -ItemType Directory -Force | Out-Null
        }
        if (Test-Path "${LOCAL_PATH}\vscode\settings.json") {
            Copy-Item "${LOCAL_PATH}\vscode\settings.json" "${HOME}\AppData\Roaming\Code\User\settings.json" -Force
        } else {
            (Get-Content "${LOCAL_PATH}\defaults\vscode\settings.json").Replace("FONT_NAME", "${WSDFIR_FONT_FULL_NAME}") | Set-Content "${HOME}\AppData\Roaming\Code\User\settings.json" -Force
        }
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-vscode.txt" | Out-Null
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Editors\Visual Studio code (runs dfirws-install -VSCode).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Editors\Visual Studio Code.lnk" -DestinationPath "${HOME}\AppData\Local\Programs\Microsoft VS Code\Code.exe"
    } else {
        Write-Output "Visual Studio Code is already installed"
    }
}

function Install-WinDbg {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-windbg.txt")) {
        Write-Output "Installing WinDbg"
        # winget only offers WinDbg as an MSIX bundle (saved as windbg.msi). It installs the
        # WinDbgX.exe app alias; msiexec cannot install it.
        Add-AppxPackage "${SETUP_PATH}\windbg.msi"
        Import-OnDemandContextMenu -Name "Windbg"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-windbg.txt" | Out-Null
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Reverse Engineering\WinDbg (runs dfirws-install -WinDbg).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Reverse Engineering\windbg.lnk" -DestinationPath "${env:LOCALAPPDATA}\Microsoft\WindowsApps\WinDbgX.exe" -WorkingDirectory "${HOME}\Desktop"
    } else {
        Write-Output "WinDbg is already installed"
    }
}

function Install-WinMerge {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-winmerge.txt")) {
        Write-Output "Installing WinMerge"
        Start-Process -Wait "${SETUP_PATH}\winmerge.exe" -ArgumentList '/verysilent /norestart /DIR="C:\Program Files\WinMerge" /Tasks=desktopicon,quicklaunchicon'
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-winmerge.txt" | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\WinMerge"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Files and apps\WinMerge (runs dfirws-install -WinMerge).lnk"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Utilities\winmerge.lnk" -DestinationPath "${env:ProgramFiles}\WinMerge\WinMergeU.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\WinMerge\WinMergeU.exe"
    } else {
        Write-Output "WinMerge is already installed"
    }
}

# Wireshark configuration profiles installed by Install-Wireshark, in this order (a
# profile is not replaced by a later one with the same name). With
# WSDFIR_WIRESHARK_PROFILES="No" in config.txt only the user's own profiles are installed.
# - the user's own profiles in ${LOCAL_PATH}\wireshark\profiles
# - the dfirws DFIR profile from setup\wireshark\profiles
# - the CellStream 5.x suites downloaded by http.ps1 to ${SETUP_PATH}\wireshark-profiles
# - the profiles below from amwalding/wireshark_profiles (MIT, the older CellStream
#   profiles); the rest can be imported from ${GIT_PATH}\wireshark_profiles
# - all ICS/OT profiles from DhaeyerWolf/ICS-OT_wireshark_profiles (GPL-3.0)
# - the incident response profiles below from the themikewylie/wireshark workshop,
#   with "IR Workshop - " in front of the name
$WIRESHARK_PROFILES_AMWALDING = @(
    "ARP",
    "Better Default with Redaction",
    "Check Point",
    "DHCPv4",
    "HTTP",
    "HTTPS and TLS",
    "ICMP",
    "JA4+",
    "QUIC - decryption on",
    "Security",
    "TCP Delta Time",
    "TLS",
    "USBPcap",
    "WLAN-Detail-Security"
)
$WIRESHARK_PROFILES_WORKSHOP = @("DNS", "GeoIP", "HAFNIUM", "HTTP", "HTTPs", "ICMPv4", "IR-Hunting", "SMB")

# Copy the profiles in a ZIP file to the Wireshark profiles folder. The archives must only
# contain plain text configuration files (macOS metadata is removed first). Paths from
# the author's computer (last opened folder and TLS key log file) are removed, and so is
# coloring rules that Wireshark 5 cannot compile and would report as errors are removed
# or fixed. Existing profiles are kept. -Include limits
# the profiles to the named ones and -Prefix is added in front of the profile names.
function Install-WiresharkProfileZip {
    param (
        [Parameter(Mandatory=$True)] [string]$ZipPath,
        [Parameter(Mandatory=$True)] [string]$ProfilesDir,
        [string[]]$Include = @(),
        [string]$Prefix = ""
    )
    $extractDir = Join-Path "${WSDFIR_TEMP}" "wireshark-profile"
    if (Test-Path -LiteralPath $extractDir) {
        Remove-Item -LiteralPath $extractDir -Recurse -Force
    }
    try {
        Expand-Archive -LiteralPath $ZipPath -DestinationPath $extractDir -Force -ErrorAction Stop
    } catch {
        Write-Output "WARNING: Could not extract Wireshark profile ${ZipPath}: $_"
        return
    }
    Get-ChildItem -LiteralPath $extractDir -Recurse -Force |
        Where-Object { $_.Name -eq "__MACOSX" -or $_.Name -eq ".DS_Store" } |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    $files = Get-ChildItem -LiteralPath $extractDir -Recurse -File -Force
    $nonText = $files | Where-Object {
        $_.Extension -match '^\.(dll|exe|so|lua|ps1|bat|cmd|vbs|js|py)$' -or
        $_.Length -gt 5MB -or
        ([System.IO.File]::ReadAllBytes($_.FullName) -contains [byte]0)
    }
    if ($nonText) {
        Write-Output "WARNING: Skipping Wireshark profile ${ZipPath}, it has files that are not text: $(($nonText | ForEach-Object { $_.Name }) -join ', ')"
        Remove-Item -LiteralPath $extractDir -Recurse -Force
        return
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    # Display filter syntax that Wireshark 5 no longer accepts: sets need commas between
    # the members ({80 443} is now {80, 443}) and numbers must start with a digit (.5 is
    # now 0.5).
    $fixFilterSyntax = {
        param($line)
        $line = [regex]::Replace($line, '\{([^{},"]*[^{},"\s]\s+[^{},"]*)\}', { param($m) '{' + (($m.Groups[1].Value.Trim() -split '\s+') -join ', ') + '}' })
        $line -replace '((\s(gt|lt|ge|le)\s+|>=|<=|==|!=|>|<)\s*)\.(\d)', '${1}0.$4'
    }
    foreach ($file in $files) {
        if ($file.Name -in @("dfilter_buttons", "dfilters", "colorfilters", "dfilter_macros")) {
            [string[]]$lines = [System.IO.File]::ReadAllLines($file.FullName) | ForEach-Object { & $fixFilterSyntax $_ }
            if ($null -eq $lines) {
                $lines = @()
            }
            [System.IO.File]::WriteAllLines($file.FullName, $lines, $utf8NoBom)
        }
    }
    foreach ($file in $files) {
        if ($file.Name -eq "recent" -or $file.Name -eq "preferences") {
            [string[]]$lines = [System.IO.File]::ReadAllLines($file.FullName) |
                Where-Object { $_ -notmatch '^gui\.fileopen_remembered_dir:' } |
                ForEach-Object { $_ -replace '^tls\.keylog_file:.*', '#tls.keylog_file: ' }
            if ($null -eq $lines) {
                $lines = @()
            }
            [System.IO.File]::WriteAllLines($file.FullName, $lines, $utf8NoBom)
        } elseif ($file.Name -eq "colorfilters") {
            # Rules that Wireshark 5 cannot compile: the dissectors for systemd_journal and
            # sysdig moved to Stratoshark and checksum_bad fields are now checksum.status.
            [string[]]$lines = [System.IO.File]::ReadAllLines($file.FullName) |
                Where-Object { $_ -notmatch 'systemd_journal|checksum_bad==1' }
            if ($null -eq $lines) {
                $lines = @()
            }
            [System.IO.File]::WriteAllLines($file.FullName, $lines, $utf8NoBom)
        }
    }
    foreach ($wiresharkProfile in Get-ChildItem -LiteralPath $extractDir -Directory) {
        if ($Include.Count -gt 0 -and $Include -notcontains $wiresharkProfile.Name) {
            continue
        }
        $destination = Join-Path $ProfilesDir "${Prefix}$($wiresharkProfile.Name)"
        if (Test-Path -LiteralPath $destination) {
            Write-Output "Wireshark profile $($wiresharkProfile.Name) already exists, keeping it"
            continue
        }
        Move-Item -LiteralPath $wiresharkProfile.FullName -Destination $destination
    }
    Remove-Item -LiteralPath $extractDir -Recurse -Force
}

function Install-WiresharkProfiles {
    $profilesDir = "${env:APPDATA}\Wireshark\profiles"
    New-Item -ItemType Directory -Force -Path $profilesDir | Out-Null
    # dfirws-install.ps1 runs in its own process, so read the setting from the config
    # that start_sandbox.ps1 copied at boot. Profiles are installed unless it is "No".
    $profilesSetting = $WSDFIR_WIRESHARK_PROFILES
    if ([string]::IsNullOrWhiteSpace($profilesSetting) -and (Test-Path -LiteralPath "${WSDFIR_TEMP}\config.ps1")) {
        . "${WSDFIR_TEMP}\config.ps1"
        $profilesSetting = $WSDFIR_WIRESHARK_PROFILES
    }
    $installBundled = "${profilesSetting}".Trim() -ne "No"
    $folders = @("${LOCAL_PATH}\wireshark\profiles")
    if ($installBundled) {
        $folders += "${HOME}\Documents\tools\wireshark\profiles"
    } else {
        Write-Output "WSDFIR_WIRESHARK_PROFILES is No, only installing profiles from ${LOCAL_PATH}\wireshark\profiles"
    }
    # Profile folders from the user and from dfirws are copied as they are.
    foreach ($folder in $folders) {
        foreach ($wiresharkProfile in Get-ChildItem -LiteralPath $folder -Directory -ErrorAction SilentlyContinue) {
            $destination = Join-Path $profilesDir $wiresharkProfile.Name
            if (!(Test-Path -LiteralPath $destination)) {
                Copy-Item -LiteralPath $wiresharkProfile.FullName -Destination $destination -Recurse
            }
        }
    }
    if (!$installBundled) {
        Write-Output "Installed $((Get-ChildItem -LiteralPath $profilesDir -Directory).Count) Wireshark profiles in ${profilesDir}"
        return
    }
    $zips = @()
    $zips += Get-ChildItem -Path "${SETUP_PATH}\wireshark-profiles\*.zip" -ErrorAction SilentlyContinue
    foreach ($name in $WIRESHARK_PROFILES_AMWALDING) {
        $zip = "${GIT_PATH}\wireshark_profiles\${name}.zip"
        if (Test-Path -LiteralPath $zip) {
            $zips += Get-Item -LiteralPath $zip
        }
    }
    $zips += Get-ChildItem -Path "${GIT_PATH}\ICS-OT_wireshark_profiles\DhaeyerWolf\*.zip" -ErrorAction SilentlyContinue
    foreach ($zip in $zips) {
        Install-WiresharkProfileZip -ZipPath $zip.FullName -ProfilesDir $profilesDir
    }
    if (Test-Path -LiteralPath "${GIT_PATH}\wireshark\Profiles.zip") {
        Install-WiresharkProfileZip -ZipPath "${GIT_PATH}\wireshark\Profiles.zip" -ProfilesDir $profilesDir -Include $WIRESHARK_PROFILES_WORKSHOP -Prefix "IR Workshop - "
    }
    Write-Output "Installed $((Get-ChildItem -LiteralPath $profilesDir -Directory).Count) Wireshark profiles in ${profilesDir}"
}

function Install-Wireshark {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-wireshark.txt")) {
        Write-Output "Installing Wireshark"
        if (!(Invoke-MsiInstall -MsiPath "${SETUP_PATH}\wireshark.msi" -Arguments "/qn REBOOT=ReallySuppress") -or !(Test-Path "${env:ProgramFiles}\Wireshark\Wireshark.exe")) {
            Write-Output "ERROR: Wireshark was not installed."
            return
        }
        New-Item -Path "${env:USERPROFILE}\AppData\Roaming\Wireshark" -Force -Type Directory | Out-Null
        if (Test-Path "${ENRICHMENT}\maxmind_current") {
            Set-Content '"C:/enrichment/maxmind_current"' -Encoding Ascii -Path "${env:USERPROFILE}\AppData\Roaming\Wireshark\maxmind_db_paths"
        }
        Add-ToUserPath "${env:ProgramFiles}\Wireshark"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\Wireshark.lnk" -DestinationPath "${env:ProgramFiles}\Wireshark\Wireshark.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\Wireshark\Wireshark.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\Wireshark.lnk" -DestinationPath "${env:ProgramFiles}\Wireshark\Wireshark.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\Wireshark\Wireshark.exe"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Network\Wireshark (runs dfirws-install -Wireshark).lnk"
        # Plugins are built for one major.minor version of Wireshark. PacketCircle ships
        # packetcircle-ws50.dll (Wireshark 5.0, a UI plugin in plugins\5.0\ui) and
        # packetcircle-ws46.dll (4.6, plugins\4.6\epan) from v.0.6.1 on. Older releases
        # have packetcircle.dll for Wireshark 4.0 to 4.6. Use the newest release with a match.
        $wiresharkVersion = [version](Get-Item "${env:ProgramFiles}\Wireshark\Wireshark.exe").VersionInfo.ProductVersion.Split(" ")[0]
        $wiresharkMajorMinor = "$($wiresharkVersion.Major).$($wiresharkVersion.Minor)"
        if ($wiresharkVersion.Major -ge 5) {
            $pluginType = "ui"
            $candidates = @("packetcircle-ws$($wiresharkVersion.Major)$($wiresharkVersion.Minor).dll")
        } elseif ($wiresharkVersion -ge [version]"4.0" -and $wiresharkVersion -lt [version]"4.7") {
            $pluginType = "epan"
            $candidates = @("packetcircle-ws46.dll", "packetcircle.dll")
            if ($wiresharkVersion -lt [version]"4.6") {
                $candidates = @("packetcircle.dll")
            }
        } else {
            $candidates = @()
        }
        $packetCircle = $null
        $releases = Get-ChildItem "${GIT_PATH}\PacketCircle\installer\windows-x86_64\v.*" -Directory -ErrorAction SilentlyContinue |
            Sort-Object { [version]($_.Name -replace '^v\.', '') } -Descending
        foreach ($release in $releases) {
            $packetCircle = $candidates | ForEach-Object { Join-Path $release.FullName $_ } | Where-Object { Test-Path $_ } | Select-Object -First 1
            if ($null -ne $packetCircle) {
                break
            }
        }
        if ($null -ne $packetCircle) {
            $pluginDir = "${env:APPDATA}\Wireshark\plugins\${wiresharkMajorMinor}\${pluginType}"
            New-Item -ItemType Directory -Force -Path "${pluginDir}" | Out-Null
            Copy-Item $packetCircle "${pluginDir}\packetcircle.dll"
        } else {
            Write-Output "PacketCircle is not available for Wireshark ${wiresharkVersion}"
        }
        Install-WiresharkProfiles
        Import-OnDemandContextMenu -Name "Wireshark"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-wireshark.txt" | Out-Null
    } else {
        Write-Output "Wireshark is already installed"
    }
}

function Install-Stratoshark {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-stratoshark.txt")) {
        Write-Output "Installing Stratoshark"
        if (!(Invoke-MsiInstall -MsiPath "${SETUP_PATH}\stratoshark.msi" -Arguments "/qn REBOOT=ReallySuppress") -or !(Test-Path "${env:ProgramFiles}\Stratoshark\Stratoshark.exe")) {
            Write-Output "ERROR: Stratoshark was not installed."
            return
        }
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\OS\Linux\Stratoshark.lnk" -DestinationPath "${env:ProgramFiles}\Stratoshark\Stratoshark.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\Stratoshark\Stratoshark.exe"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\OS\Linux\Stratoshark (runs dfirws-install -Stratoshark).lnk"
        Import-OnDemandContextMenu -Name "Stratoshark"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-stratoshark.txt" | Out-Null
    } else {
        Write-Output "Stratoshark is already installed"
    }
}

function Install-X64dbg {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-x64dbg.txt")) {
        Write-Output "Installing x64dbg"
        & $SEVENZIP x -aoa "${SETUP_PATH}\x64dbg.zip" -o"${env:ProgramFiles}\x64dbg" | Out-Null
        Add-ToUserPath "${env:ProgramFiles}\x64dbg\release\x32"
        Add-ToUserPath "${env:ProgramFiles}\x64dbg\release\x64"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Reverse Engineering\x32dbg.lnk" -DestinationPath "${env:ProgramFiles}\x64dbg\release\x32\x32dbg.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Reverse Engineering\x64dbg.lnk" -DestinationPath "${env:ProgramFiles}\x64dbg\release\x64\x64dbg.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\x32dbg.lnk" -DestinationPath "${env:ProgramFiles}\x64dbg\release\x32\x32dbg.exe"
        Add-Shortcut -SourceLnk "${HOME}\Desktop\x64dbg.lnk" -DestinationPath "${env:ProgramFiles}\x64dbg\release\x64\x64dbg.exe"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Reverse Engineering\X64dbg (runs dfirws-install -X64dbg).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-x64dbg.txt" | Out-Null
    } else {
        Write-Output "x64dbg is already installed"
    }
}

function Install-ZAProxy {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-zaproxy.txt")) {
        Write-Output "Installing ZAProxy"
        # The Windows installer can't run unattended on Java 24 and later since install4j
        # calls Policy.setPolicy, so use the cross-platform release that only needs Java.
        & $SEVENZIP x -aoa "${SETUP_PATH}\zaproxy.zip" -o"${env:ProgramFiles}" | Out-Null
        Move-Item "${env:ProgramFiles}\ZAP_*" "${env:ProgramFiles}\ZAP"
        # zap.bat finds the jar relative to the working directory, so it can't be run from PATH.
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\zaproxy.lnk" -DestinationPath "${env:ProgramFiles}\ZAP\zap.bat" -WorkingDirectory "${env:ProgramFiles}\ZAP" -Iconlocation "${env:ProgramFiles}\ZAP\zap.ico" -WindowStyle 7
        Add-Shortcut -SourceLnk "${HOME}\Desktop\zaproxy.lnk" -DestinationPath "${env:ProgramFiles}\ZAP\zap.bat" -WorkingDirectory "${env:ProgramFiles}\ZAP" -Iconlocation "${env:ProgramFiles}\ZAP\zap.ico" -WindowStyle 7
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Network\Zaproxy (runs dfirws-install -Zaproxy).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-zaproxy.txt" | Out-Null
    } else {
        Write-Output "ZAProxy is already installed"
    }
}

function Install-Lava {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-lava.txt")) {
        Write-Output "Installing LAVA"
        # electron-builder NSIS installer: /S installs silently and /AllUsers
        # puts it in Program Files. Wait with a timeout so a hanging installer
        # can't block the shell.
        $lavaProc = Start-Process -PassThru "${SETUP_PATH}\lava.exe" -ArgumentList '/S /AllUsers'
        if (-not $lavaProc.WaitForExit(300000)) {
            Write-Output "WARNING: LAVA installer (PID $($lavaProc.Id)) did not exit within 300s."
        }
        if (!(Test-Path "${env:ProgramFiles}\LAVA\LAVA.exe")) {
            Write-Output "ERROR: LAVA was not installed to ${env:ProgramFiles}\LAVA."
            return
        }
        Add-ToUserPath "${env:ProgramFiles}\LAVA"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Forensics\LAVA (runs dfirws-install -Lava).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-lava.txt" | Out-Null
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Forensics\LAVA.lnk" -DestinationPath "${env:ProgramFiles}\LAVA\LAVA.exe" -WorkingDirectory "${HOME}\Desktop\readwrite" -Iconlocation "${env:ProgramFiles}\LAVA\LAVA.exe"
    } else {
        Write-Output "LAVA is already installed"
    }
}

function Install-Zui {
    if (!(Test-Path "${env:ProgramFiles}\dfirws\installed-zui.txt")) {
        Write-Output "Installing Zui"
        & "${SETUP_PATH}\zui.exe" /S /AllUsers
        Add-ToUserPath "${env:ProgramFiles}\Zui"
        Remove-InstallerShortcut -DesktopLnk "${HOME}\Desktop\dfirws\Network\Zui (runs dfirws-install -Zui).lnk"
        New-Item -ItemType File -Path "${env:ProgramFiles}\dfirws" -Name "installed-zui.txt" | Out-Null
        Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws\Network\Zui.lnk" -DestinationPath "${env:ProgramFiles}\Zui\Zui.exe" -WorkingDirectory "${HOME}\Desktop" -Iconlocation "${env:ProgramFiles}\Zui\Zui.exe"
    } else {
        Write-Output "Zui is already installed"
    }
}

# Saves metadata for a globally-installed npm package to C:\Tools\.metadata\npm\.
# C:\Tools is mapped read-write from mount\Tools on the host, so the file persists.
# Call this immediately after a successful `npm install --global <pkg>`.
function Save-NpmMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    param (
        [Parameter(Mandatory=$True)] [string]$Package
    )

    $metadataDir = "C:\Tools\.metadata\npm"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    # npm list --global returns installed version; --json makes it machine-readable
    try {
        $listJson = npm list --global --depth=0 --json 2>$null | Out-String
        $listData = $listJson | ConvertFrom-Json -ErrorAction Stop
    } catch {
        Write-DateLog "Save-NpmMetadata: could not query npm list for $Package"
        return
    }

    # Package names with scopes (@org/pkg) are stored as-is in npm's dependency map
    $version = $null
    if ($listData.dependencies -and $listData.dependencies.PSObject.Properties[$Package]) {
        $version = $listData.dependencies.PSObject.Properties[$Package].Value.version
    }

    if (-not $version) {
        Write-DateLog "Save-NpmMetadata: could not find installed version for $Package"
        return
    }

    $safeName = $Package -replace "[/@]", "_" -replace "^_", ""
    $metadataFile = "$metadataDir\${safeName}.json"

    $metadata = [ordered]@{
        Name      = $Package
        Version   = $version
        Source    = "npm"
        FetchedAt = (Get-Date).ToString("s")
    }

    Set-Content -Path $metadataFile -Value ($metadata | ConvertTo-Json -Depth 2)
    Write-DateLog "Saved npm metadata for $Package ($version)."
}

# Saves metadata for a uv-tool-installed package to C:\Tools\.metadata\uv\.
# C:\Tools is mapped read-write from mount\Tools on the host, so the file persists.
# Call this immediately after a successful `uv tool install <pkg>`.
# $Package should be the canonical PyPI package name (e.g. "regipy", "binary-refinery").
function Save-UvToolMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    param (
        [Parameter(Mandatory=$True)] [string]$Package
    )

    $metadataDir = "C:\Tools\.metadata\uv"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    # Strip extras, version specifiers and git URLs to get the name and a safe filename
    $safeName = ($Package -replace '\[.*\]', '' -replace '>=.*', '' -replace '@.*', '' -replace 'git\+https.*/', '').Trim()

    # uv tool list output: "<name> v<version>". It normalises names, so -, _ and . are equal.
    $pattern = "^($($safeName -replace '[-_.]+', '[-_.]'))\s+v(.+)"
    $version = $null
    try {
        $uvList = uv tool list 2>$null
        foreach ($line in $uvList) {
            if ($line -match $pattern) {
                $version = $Matches[2]
                break
            }
        }
    } catch {
        Write-DateLog "Save-UvToolMetadata: could not run uv tool list for $Package"
        return
    }

    if (-not $version) {
        Write-DateLog "Save-UvToolMetadata: could not find installed version for $Package in uv tool list"
        return
    }

    $metadataFile = "$metadataDir\${safeName}.json"

    $metadata = [ordered]@{
        Name      = $safeName
        Version   = $version
        Source    = "uv"
        FetchedAt = (Get-Date).ToString("s")
    }

    Set-Content -Path $metadataFile -Value ($metadata | ConvertTo-Json -Depth 2)
    Write-DateLog "Saved uv tool metadata for $safeName ($version)."
}

# Saves metadata for all packages in a Python virtual environment to
# C:\Tools\.metadata\pip\, one JSON file per package (<venv>__<package>.json).
# Noisy library packages are filtered out of the changelog host-side via
# local\defaults\changelog-ignore.txt (plus user additions in
# local\changelog-ignore.txt), so everything is recorded here.
# Call this after the venv's packages have been installed.
function Save-VenvPackageMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    param (
        [Parameter(Mandatory=$True)] [string]$Venv,
        [Parameter(Mandatory=$True)] [string]$Python
    )

    $metadataDir = "C:\Tools\.metadata\pip"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    # uv pip list inspects any environment via --python, including venvs
    # created with python -m venv + pip (e.g. speakeasy).
    try {
        $listJson = uv pip list --python $Python --format json 2>$null | Out-String
        $packages = $listJson | ConvertFrom-Json -ErrorAction Stop
    } catch {
        Write-DateLog "Save-VenvPackageMetadata: could not list packages for venv $Venv"
        return
    }

    if (-not $packages) {
        Write-DateLog "Save-VenvPackageMetadata: no packages found in venv $Venv"
        return
    }

    # Remove stale entries from earlier runs so uninstalled packages disappear.
    Remove-Item "$metadataDir\${Venv}__*.json" -Force -ErrorAction SilentlyContinue

    foreach ($pkg in $packages) {
        $metadata = [ordered]@{
            Name      = $pkg.name
            Version   = $pkg.version
            Source    = "pip"
            Venv      = $Venv
            FetchedAt = (Get-Date).ToString("s")
        }
        Set-Content -Path "$metadataDir\${Venv}__$($pkg.name).json" -Value ($metadata | ConvertTo-Json -Depth 2)
    }

    Write-DateLog "Saved pip metadata for $(@($packages).Count) package(s) in venv $Venv."
}

# Saves metadata for a cargo-installed tool to C:\log\.metadata\cargo\.
# C:\Tools is mapped read-only in the rust build sandbox, so the file travels
# via the writable C:\log mount and is copied to mount\Tools\.metadata\cargo
# by the host script resources\download\rust.ps1.
# Call this immediately after a successful `cargo install --root C:\cargo <pkg>`.
# For tools built from a git checkout (no crates.io version), pass -Version
# explicitly (e.g. the short commit hash).
function Save-CargoToolMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    param (
        [Parameter(Mandatory=$True)] [string]$Package,
        [Parameter(Mandatory=$False)] [string]$Root = "C:\cargo",
        [Parameter(Mandatory=$False)] [string]$Version = ""
    )

    $metadataDir = "C:\log\.metadata\cargo"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    # cargo install --list output: "<name> v<version>:" followed by indented binary names
    if (-not $Version) {
        try {
            $cargoList = cargo install --root $Root --list 2>$null
            foreach ($line in $cargoList) {
                if ($line -match "^$([regex]::Escape($Package))\s+v([^\s:]+)") {
                    $Version = $Matches[1]
                    break
                }
            }
        } catch {
            Write-DateLog "Save-CargoToolMetadata: could not run cargo install --list for $Package"
            return
        }
    }

    if (-not $Version) {
        Write-DateLog "Save-CargoToolMetadata: could not find installed version for $Package"
        return
    }

    $metadata = [ordered]@{
        Name      = $Package
        Version   = $Version
        Source    = "cargo"
        FetchedAt = (Get-Date).ToString("s")
    }

    Set-Content -Path "$metadataDir\${Package}.json" -Value ($metadata | ConvertTo-Json -Depth 2)
    Write-DateLog "Saved cargo tool metadata for $Package ($Version)."
}

# Saves metadata for a go-installed tool to C:\log\.metadata\go\.
# C:\Tools is mapped read-only in the golang build sandbox, so the file travels
# via the writable C:\log mount and is copied to mount\Tools\.metadata\go
# by the host script resources\download\go.ps1.
# Call this immediately after a successful `go install <module>@latest`.
function Save-GoToolMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    param (
        [Parameter(Mandatory=$True)] [string]$Binary,
        [Parameter(Mandatory=$True)] [string]$Name
    )

    $metadataDir = "C:\log\.metadata\go"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    if (!(Test-Path $Binary)) {
        Write-DateLog "Save-GoToolMetadata: binary not found: $Binary"
        return
    }

    # go version -m output contains a "mod <module-path> <version>" line with the
    # main module version embedded in the binary.
    $version = $null
    try {
        $goInfo = go version -m $Binary 2>$null
        foreach ($line in $goInfo) {
            if ($line -match '^\s+mod\s+\S+\s+(\S+)') {
                $version = $Matches[1]
                break
            }
        }
    } catch {
        Write-DateLog "Save-GoToolMetadata: could not run go version -m for $Name"
        return
    }

    if (-not $version) {
        Write-DateLog "Save-GoToolMetadata: could not find embedded version for $Name"
        return
    }

    $metadata = [ordered]@{
        Name      = $Name
        Version   = $version
        Source    = "go"
        FetchedAt = (Get-Date).ToString("s")
    }

    Set-Content -Path "$metadataDir\${Name}.json" -Value ($metadata | ConvertTo-Json -Depth 2)
    Write-DateLog "Saved go tool metadata for $Name ($version)."
}

# Saves metadata for explicitly installed MSYS2 packages to C:\Tools\.metadata\msys2\.
# C:\Tools is mapped read-write in the msys2 build sandbox, so the files persist.
# Only the explicitly requested packages (plus msys2-runtime as the umbrella
# MSYS2 version) are tracked - a full `pacman -Q` would list hundreds of
# dependencies and make the changelog too noisy.
# Call this after `pacman -Syu <packages>` or `pacman -Syuu`.
function Save-Msys2Metadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    param (
        [Parameter(Mandatory=$False)] [string[]]$Packages = @()
    )

    $bash = "C:\Tools\msys64\usr\bin\bash.exe"
    if (!(Test-Path $bash)) {
        Write-DateLog "Save-Msys2Metadata: bash.exe not found, skipping."
        return
    }

    $metadataDir = "C:\Tools\.metadata\msys2"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    # pacman -Q output: "<name> <version>" per package. Group packages
    # (e.g. mingw-w64-ucrt-x86_64-toolchain) print an error to stderr but do not
    # affect the lines for real packages.
    $query = (@("msys2-runtime") + $Packages) -join " "
    $count = 0
    try {
        $lines = & $bash -lc "pacman -Q $query" 2>$null
        foreach ($line in $lines) {
            if ($line -match '^(\S+)\s+(\S+)$') {
                $metadata = [ordered]@{
                    Name      = $Matches[1]
                    Version   = $Matches[2]
                    Source    = "msys2"
                    FetchedAt = (Get-Date).ToString("s")
                }
                Set-Content -Path "$metadataDir\$($Matches[1]).json" -Value ($metadata | ConvertTo-Json -Depth 2)
                $count++
            }
        }
    } catch {
        Write-DateLog "Save-Msys2Metadata: could not query pacman."
        return
    }

    Write-DateLog "Saved MSYS2 metadata for $count package(s)."
}

# Downloads a raw script file (e.g. from raw.githubusercontent.com) and records
# changelog metadata to C:\Tools\.metadata\raw\. These URLs are mutable (they
# track a branch), so the version is the first 12 hex characters of the SHA256
# of the downloaded content - the changelog reports "content changed" when it
# differs between runs.
function Get-RawGitHubFile {
    param (
        [Parameter(Mandatory=$True)] [string]$Url,
        [Parameter(Mandatory=$True)] [string]$OutFile,
        [Parameter(Mandatory=$False)] [string]$Name = ""
    )

    & "C:\Windows\System32\curl.exe" -L --silent -o $OutFile $Url

    if (!(Test-Path $OutFile)) {
        Write-DateLog "Get-RawGitHubFile: download failed for $Url"
        return
    }

    if (-not $Name) {
        $Name = Split-Path $OutFile -Leaf
    }

    $metadataDir = "C:\Tools\.metadata\raw"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    $hash = (Get-FileHash -Algorithm SHA256 -Path $OutFile).Hash.Substring(0, 12).ToLower()

    $metadata = [ordered]@{
        Name      = $Name
        Version   = $hash
        Source    = "raw"
        Url       = $Url
        FetchedAt = (Get-Date).ToString("s")
    }

    Set-Content -Path "$metadataDir\${Name}.json" -Value ($metadata | ConvertTo-Json -Depth 2)
    Write-DateLog "Saved raw download metadata for $Name ($hash)."
}
