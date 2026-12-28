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

    The output folder gets:
      evtx\<host>\      the event logs to compare. Give the evtx folder to Invoke-EvtxBaseline.ps1.
      original\<host>\  with FileCopy and -StartUtc: the files before older events were removed.
      collection.json   host, method, channels, SHA256 and errors.

    Nothing is changed on the hosts. With Export on a remote host, a temporary folder is
    made there and removed again.

.PARAMETER Destination
    New folder for the result.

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
    [pscredential]$Credential
)

$ErrorActionPreference = 'Stop'
if ($LogDirectory -and ($Method -ne 'FileCopy' -or @($ComputerName).Count -gt 1)) {
    throw 'Use -LogDirectory with -Method FileCopy and one host at a time.'
}
if ($Credential -and (!$ComputerName -or $LogDirectory)) { throw 'Use -Credential with remote hosts.' }
if (Test-Path -LiteralPath $Destination) { throw "The destination already exists: $Destination" }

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

$root = (New-Item -ItemType Directory -Path $Destination).FullName
$hosts = if ($ComputerName) { @($ComputerName | Select-Object -Unique) } else { @($env:COMPUTERNAME) }
$remote = $ComputerName -and !$LogDirectory
$results = @()

foreach ($name in $hosts) {
    $evtx = (New-Item -ItemType Directory -Path (Join-Path $root "evtx\$name")).FullName
    $session = $null
    $remoteFolder = $null
    $drive = $null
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
            $results += [pscustomobject]@{ Host = $name; Channel = ''; File = ''; Length = 0; SHA256 = ''; Error = "Could not connect: $_ Check the name, the firewall and that the account is administrator there." }
            continue
        }

        foreach ($log in $Channel) {
            # The same names as Windows uses for its log files.
            $file = $log.Replace('/', '%4') + '.evtx'
            $target = Join-Path $evtx $file
            $problem = $null
            try {
                if ($Method -eq 'FileCopy') {
                    $copy = $target
                    if ($startText) {
                        $original = Join-Path $root "original\$name"
                        New-Item -ItemType Directory -Path $original -Force | Out-Null
                        $copy = Join-Path $original $file
                    }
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
            $result = [pscustomobject]@{ Host = $name; Channel = $log; File = ''; Length = 0; SHA256 = ''; Error = "$problem" }
            if (!$problem) {
                $result.File = "evtx\$name\$file"
                $result.Length = (Get-Item -LiteralPath $target).Length
                $result.SHA256 = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
            }
            $results += $result
        }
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
    }
}

$failed = @($results | Where-Object Error)
[ordered]@{
    CollectedUtc = [datetime]::UtcNow.ToString('o')
    Method = $Method
    LogDirectory = $LogDirectory
    StartUtc = $startText
    Status = if ($failed.Count) { 'Partial' } else { 'Completed' }
    Files = $results
} | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $root 'collection.json') -Encoding UTF8

$results | Format-Table Host, Channel, Length, Error -AutoSize -Wrap | Out-String -Width 160
"Saved $root"
if ($failed.Count) {
    Write-Warning "$($failed.Count) logs could not be collected. Do not use an incomplete capture as a baseline."
    exit 1
}
"Compare it with: Invoke-EvtxBaseline.ps1 Compare '<folder in the sandbox>\evtx'"
# Without this, the exit code of the last wevtutil remains.
exit 0
