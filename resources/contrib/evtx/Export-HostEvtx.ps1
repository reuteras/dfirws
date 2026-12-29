<#
.SYNOPSIS
    Collect event logs from this computer or remote hosts for Invoke-EvtxBaseline.ps1.

.DESCRIPTION
    Runs on a Windows computer in the network, not in the sandbox. Works in Windows
    PowerShell 5.1 and PowerShell 7. Needs an elevated terminal for the local computer,
    and an account that is administrator on the remote hosts.

    Export (default)  Windows writes the export, from events that are complete on disk and
                      in memory. Remote hosts are reached with PowerShell remoting (WinRM).
    FileCopy          Copies the log files from the admin share (\\host\C$, SMB) or from
                      -LogDirectory. Use it when remoting is not available. The newest
                      events can be missing, because Windows writes them to disk later.

    The output folder can be used again for more hosts. It gets:
      evtx\<host>\             the event logs to compare, and collection.json with method, time,
                               SHA256, errors, Windows version and hardware model. Give the evtx folder to Invoke-EvtxBaseline.ps1.
      original\<host>\         with FileCopy and -StartUtc: the files before older events were removed.
      previous\<host>\<time>\  earlier versions. They are kept apart, or events are counted twice.

    Nothing is changed on the hosts. With Export on a remote host, a temporary folder is
    made there and removed again.

.PARAMETER Destination
    Folder for the result, new or from an earlier run.

.PARAMETER IfExists
    What to do when the folder already has logs from a host:
      Ask (default)  ask for each host, before anything is collected.
      Update         replace the logs that are collected now and keep the others.
      NewVersion     move the earlier logs to previous\<host>\<time> and save the new ones.
      Skip           do not collect from that host.
    Earlier logs are kept when the new ones cannot be collected.

.PARAMETER ComputerName
    Remote hosts. Without it the local computer is used.

.PARAMETER Method
    Export or FileCopy.

.PARAMETER LogDirectory
    Use with FileCopy: copy from this folder instead, for example a mounted disk or files
    that somebody else has copied. Give the host name with -ComputerName.

.PARAMETER Channel
    Channels to collect. A channel that is missing on a host is an error.

.PARAMETER StartUtc
    Leave out events before this time. A time without a time zone is read as UTC.

.PARAMETER Credential
    Another account for the remote hosts.

.EXAMPLE
    .\Export-HostEvtx.ps1 -Destination C:\golden-A -StartUtc '2027-01-02T08:00:00Z'
    .\Export-HostEvtx.ps1 -Destination C:\golden-A -ComputerName gold01, gold02
    .\Export-HostEvtx.ps1 -Destination C:\golden-A -ComputerName gold01 -IfExists NewVersion
    .\Export-HostEvtx.ps1 -Destination C:\golden-A -ComputerName gold01 -Method FileCopy
    .\Export-HostEvtx.ps1 -Destination C:\golden-A -ComputerName gold01 -Method FileCopy -LogDirectory E:\Windows\System32\winevt\Logs
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)][string]$Destination,
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]*$')][string[]]$ComputerName,
    [ValidateSet('Export', 'FileCopy')][string]$Method = 'Export',
    [string]$LogDirectory,
    [ValidatePattern('^[^\\:*?"<>|]+$')]
    [string[]]$Channel = @('System', 'Application', 'Security', 'Microsoft-Windows-Sysmon/Operational'),
    [datetime]$StartUtc,
    [pscredential]$Credential,
    [ValidateSet('Ask', 'Update', 'NewVersion', 'Skip')][string]$IfExists = 'Ask'
)

$ErrorActionPreference = 'Stop'
if ($LogDirectory -and ($Method -ne 'FileCopy' -or @($ComputerName).Count -gt 1)) {
    throw 'Use -LogDirectory with -Method FileCopy and one host at a time.'
}
if ($Credential -and (!$ComputerName -or $LogDirectory)) { throw 'Use -Credential with remote hosts.' }
if (Test-Path -LiteralPath $Destination -PathType Leaf) { throw "The destination is a file: $Destination" }

$query = '*'
$startText = $null
if ($PSBoundParameters.ContainsKey('StartUtc')) {
    if ($StartUtc.Kind -eq 'Unspecified') { $StartUtc = [datetime]::SpecifyKind($StartUtc, 'Utc') }
    $startText = $StartUtc.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", [cultureinfo]::InvariantCulture)
    $query = "*[System[TimeCreated[@SystemTime >= '$startText']]]"
}

# Runs here or on the remote host. Returns an error text, or nothing when it worked.
$exportLog = {
    param([string]$Source, [string]$Target, [string]$Query, [bool]$IsFile)
    # Error text from wevtutil must not stop the script before its exit code is read.
    $ErrorActionPreference = 'Continue'
    $wevtutil = Join-Path $env:SystemRoot 'System32\wevtutil.exe'
    $text = & $wevtutil epl $Source $Target "/lf:$IsFile" "/q:$Query" 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { "wevtutil exit code ${LASTEXITCODE}: $($text.Trim())" }
}

function Get-ExistingAction {
    # Ask what to do with a host that already has logs.
    param([string]$Name, [int]$Count, [datetime]$Newest)
    $choices = [Management.Automation.Host.ChoiceDescription[]]@(
        [Management.Automation.Host.ChoiceDescription]::new('&Update', 'Replace the logs that are collected now and keep the others.')
        [Management.Automation.Host.ChoiceDescription]::new('&New version', 'Keep the earlier logs in the folder previous.')
        [Management.Automation.Host.ChoiceDescription]::new('&Skip', 'Do not collect from this host.')
    )
    $text = "The folder already has $Count log(s) from $Name, the newest from $($Newest.ToString('yyyy-MM-dd HH:mm'))."
    try {
        $answer = $Host.UI.PromptForChoice($text, 'Update them, or save a new version?', $choices, 1)
    } catch {
        throw "$text Use -IfExists Update, NewVersion or Skip when nobody can answer. ($_)"
    }
    @('Update', 'NewVersion', 'Skip')[$answer]
}

function Read-Collection {
    # An earlier collection.json, if there is one.
    param([string]$Folder)
    $manifest = Join-Path $Folder 'collection.json'
    if (Test-Path -LiteralPath $manifest) { Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json }
}

# Windows version and hardware model, which explain many differences from a baseline.
$readSystem = {
    $windows = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $bios = Get-ItemProperty -LiteralPath 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -ErrorAction SilentlyContinue
    $name = "$($windows.ProductName)"
    # Windows 11 still has the product name of Windows 10 in the registry.
    if ([int]$windows.CurrentBuildNumber -ge 22000) { $name = $name -replace '^Windows 10', 'Windows 11' }
    @{
        Windows = "$name $($windows.DisplayVersion)".Trim()
        Build = "$($windows.CurrentBuildNumber).$($windows.UBR)"
        Model = "$($bios.SystemManufacturer) $($bios.SystemProductName)".Trim()
    }
}

$root = (New-Item -ItemType Directory -Path $Destination -Force).FullName
$hosts = @(if ($ComputerName) { $ComputerName | Group-Object | ForEach-Object { $_.Group[0] } } else { $env:COMPUTERNAME })
$remote = $ComputerName -and !$LogDirectory

# Ask first, so that nobody has to wait for a question.
$actions = @{}
foreach ($name in $hosts) {
    $existing = @(Get-ChildItem -LiteralPath (Join-Path $root "evtx\$name") -Filter '*.evtx' -File -ErrorAction SilentlyContinue)
    $actions[$name] = if (!$existing.Count) { 'New' }
        elseif ($IfExists -ne 'Ask') { $IfExists }
        else { Get-ExistingAction -Name $name -Count $existing.Count -Newest ($existing | Sort-Object LastWriteTime | Select-Object -Last 1).LastWriteTime }
}

$results = @()
foreach ($name in $hosts) {
    if ($actions[$name] -eq 'Skip') { "Skipped $name, the earlier logs are kept."; continue }
    $evtx = Join-Path $root "evtx\$name"
    $original = Join-Path $root "original\$name"
    # Collect here first. Earlier logs are not touched until the new ones are complete.
    $staging = (New-Item -ItemType Directory -Path (Join-Path $root "incomplete-$([guid]::NewGuid().ToString('N'))")).FullName
    $session = $null
    $remoteFolder = $null
    $drive = $null
    $collected = @()
    $system = $null
    try {
        try {
            if ($Method -eq 'Export' -and $remote) {
                $options = @{ ComputerName = $name }
                if ($Credential) { $options.Credential = $Credential }
                $session = New-PSSession @options
                $remoteFolder = Invoke-Command -Session $session -ScriptBlock {
                    $folder = Join-Path $env:SystemRoot "Temp\dfirws-evtx-$([guid]::NewGuid().ToString('N'))"
                    (New-Item -ItemType Directory -Path $folder -ErrorAction Stop).FullName
                }
            } elseif ($Method -eq 'FileCopy') {
                $logs = Join-Path $env:SystemRoot 'System32\winevt\Logs'
                if ($LogDirectory) { $logs = (Get-Item -LiteralPath $LogDirectory).FullName }
                if ($remote) {
                    $share = @{ Name = "dfirws$PID"; PSProvider = 'FileSystem'; Root = "\\$name\C$" }
                    if ($Credential) { $share.Credential = $Credential }
                    $drive = New-PSDrive @share
                    $logs = "$($drive.Name):\Windows\System32\winevt\Logs"
                }
            }
        } catch {
            $results += [pscustomobject]@{ Host = $name; Channel = ''; Length = 0; Error = "Could not connect: $_ Check the name, the firewall and that the account is administrator there." }
            continue
        }

        # A share or a copied folder does not give access to the registry of the host.
        if ($Method -eq 'Export') {
            try {
                $system = if ($session) { Invoke-Command -Session $session -ScriptBlock $readSystem } else { & $readSystem }
            } catch { Write-Warning "The Windows version and hardware model of $name could not be read: $_" }
        }

        foreach ($log in $Channel) {
            # The same names as Windows uses for its log files.
            $file = $log.Replace('/', '%4') + '.evtx'
            $target = Join-Path $staging $file
            $problem = $null
            try {
                if ($Method -eq 'FileCopy') {
                    $copy = $target
                    if ($startText) { $copy = "$target.original" }
                    Copy-Item -LiteralPath (Join-Path $logs $file) -Destination $copy
                    if ($startText) { $problem = & $exportLog $copy $target $query $true }
                } elseif ($session) {
                    $remoteFile = Join-Path $remoteFolder $file
                    $problem = Invoke-Command -Session $session -ScriptBlock $exportLog -ArgumentList $log, $remoteFile, $query, $false
                    if (!$problem) { Copy-Item -FromSession $session -LiteralPath $remoteFile -Destination $target }
                } else {
                    $problem = & $exportLog $log $target $query $false
                }
                if (!$problem -and !(Test-Path -LiteralPath $target -PathType Leaf)) { $problem = 'No file was written.' }
            } catch { $problem = "$_" }
            $result = [pscustomobject]@{
                Host = $name; Channel = $log; File = $file; Length = 0; SHA256 = ''; Method = $Method; LogDirectory = $LogDirectory
                StartUtc = $startText; CollectedUtc = [datetime]::UtcNow.ToString('o'); Error = "$problem"
            }
            if (!$problem) {
                $result.Length = (Get-Item -LiteralPath $target).Length
                $result.SHA256 = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
            }
            $collected += $result
        }
        $results += $collected

        $succeeded = @($collected | Where-Object { !$_.Error })
        if (!$succeeded.Count -and $actions[$name] -ne 'New') { continue }
        if ($actions[$name] -eq 'NewVersion') {
            $version = Join-Path $root "previous\$name\$([datetime]::UtcNow.ToString('yyyyMMddTHHmmssfffZ'))"
            New-Item -ItemType Directory -Path $version -Force | Out-Null
            Move-Item -LiteralPath $evtx -Destination (Join-Path $version 'evtx')
            if (Test-Path -LiteralPath $original) { Move-Item -LiteralPath $original -Destination (Join-Path $version 'original') }
        }
        New-Item -ItemType Directory -Path $evtx -Force | Out-Null
        $previous = Read-Collection $evtx
        $entries = @(if ($previous) { $previous.Files })
        if (!$system -and $previous) { $system = $previous.System }
        foreach ($result in $collected) {
            $earlier = $entries | Where-Object { $_.Channel -eq $result.Channel } | Select-Object -First 1
            $entries = @($entries | Where-Object { $_.Channel -ne $result.Channel })
            $keptOriginal = Join-Path $original $result.File
            if (!$result.Error) {
                Move-Item -LiteralPath (Join-Path $staging $result.File) -Destination (Join-Path $evtx $result.File) -Force
                # An earlier original does not belong to the new log.
                if (Test-Path -LiteralPath $keptOriginal) { Remove-Item -LiteralPath $keptOriginal -Force }
            } elseif (Test-Path -LiteralPath (Join-Path $evtx $result.File)) {
                $result.Error += ' The earlier log was kept.'
                if ($earlier) {
                    $earlier.Error = $result.Error
                    $entries += $earlier
                    continue
                }
            }
            $stagedOriginal = Join-Path $staging "$($result.File).original"
            if ((Test-Path -LiteralPath $stagedOriginal) -and !(Test-Path -LiteralPath $keptOriginal)) {
                New-Item -ItemType Directory -Path $original -Force | Out-Null
                Move-Item -LiteralPath $stagedOriginal -Destination $keptOriginal
            }
            $entries += $result
        }
        $systemEntry = $null
        if ($system) { $systemEntry = [ordered]@{ Windows = $system.Windows; Build = $system.Build; Model = $system.Model } }
        [ordered]@{
            Host = $name
            Status = if (@($entries | Where-Object Error).Count) { 'Partial' } else { 'Completed' }
            System = $systemEntry
            Files = $entries
        } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $evtx 'collection.json') -Encoding UTF8
    } finally {
        if ($session) {
            if ($remoteFolder) {
                Invoke-Command -Session $session -ErrorAction Continue -ScriptBlock {
                    Remove-Item -LiteralPath $using:remoteFolder -Recurse -Force
                }
            }
            Remove-PSSession $session
        }
        if ($drive) { Remove-PSDrive -Name $drive.Name }
        Remove-Item -LiteralPath $staging -Recurse -Force
    }
}

$failed = @($results | Where-Object Error)
$results | Format-Table Host, Channel, Length, Error -AutoSize -Wrap | Out-String -Width 160
"Saved in $root"
if ($failed.Count) {
    Write-Warning "$($failed.Count) logs could not be collected. Do not use an incomplete capture as a baseline."
    exit 1
}
"Compare with: Invoke-EvtxBaseline.ps1 Compare '<folder in the sandbox>\evtx'"
# Without this, the exit code of the last wevtutil remains.
exit 0
