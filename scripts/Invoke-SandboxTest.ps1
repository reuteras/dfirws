<#
.SYNOPSIS
    Run tests in an offline sandbox that stays open between runs.

.DESCRIPTION
    Starts a sandbox like the one -Verify uses and runs tests or commands in it with
    "wsb exec". Changes to scripts in setup\ are visible at once. Changes to tools,
    start_sandbox.ps1 or registry fragments need -Stop and a new -Start.

    Only tmp\sandbox-test is writable from the sandbox (C:\log). Each run saves
    command.ps1, output.txt and error.txt in tmp\sandbox-test\runs\<time>.
    This does not replace downloadFiles.ps1 -Verify.

.PARAMETER Start
    Start the sandbox and wait for setup to finish.

.PARAMETER InstallAll
    Use with -Start: also run all on-demand installers, like -Verify does.

.PARAMETER Test
    Run menus, shortcuts or fixtures.

.PARAMETER Filter
    Use with -Test menus: only test verbs whose extension, group or name matches.

.PARAMETER Command
    Run a PowerShell command in the sandbox.

.PARAMETER WindowsPowerShell
    Use with -Command: run in Windows PowerShell 5.1 instead of PowerShell 7.

.PARAMETER TimeoutSeconds
    Stop the test or command after this time. Default 1800. Exit code 124.

.PARAMETER Stop
    Stop the sandbox started by this script. Other sandboxes are not touched.

.EXAMPLE
    .\scripts\Invoke-SandboxTest.ps1 -Start
    .\scripts\Invoke-SandboxTest.ps1 -Test menus -Filter "*.evtx*"
    .\scripts\Invoke-SandboxTest.ps1 -Command "hayabusa.exe help"
    .\scripts\Invoke-SandboxTest.ps1 -Stop
#>
[CmdletBinding()]
param (
    [Parameter(Mandatory, ParameterSetName = 'Start')][switch]$Start,
    [Parameter(ParameterSetName = 'Start')][switch]$InstallAll,
    [Parameter(Mandatory, ParameterSetName = 'Test')][ValidateSet('menus', 'shortcuts', 'fixtures')][string]$Test,
    [Parameter(ParameterSetName = 'Test')][string]$Filter = '*',
    [Parameter(Mandatory, ParameterSetName = 'Command')][string]$Command,
    [Parameter(ParameterSetName = 'Command')][switch]$WindowsPowerShell,
    [Parameter(ParameterSetName = 'Test')][Parameter(ParameterSetName = 'Command')]
    [ValidateRange(1, 86400)][int]$TimeoutSeconds = 1800,
    [Parameter(Mandatory, ParameterSetName = 'Stop')][switch]$Stop
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib\SandboxLock.ps1"
. "$PSScriptRoot\lib\SandboxTest.ps1"

$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path $root 'tmp\sandbox-test'
if (!(Get-Command wsb.exe -ErrorAction SilentlyContinue)) {
    throw 'wsb.exe not found. It needs Windows 11 24H2 or later with an updated Windows Sandbox.'
}

if ($Start) {
    $lock = Enter-SandboxLock -Root $root
    if (!$lock) { throw 'downloadFiles.ps1 or another test start is running. Wait for it to finish. If a download was stopped, close its PowerShell window.' }
    try {
        if (Get-SandboxId) { throw 'A sandbox is already running. Use it, or close it first.' }
        $id = Start-TestSandbox -Root $root -WorkDirectory $work
        Write-Host "Sandbox $id is ready."
    } finally { $lock.Dispose() }
    if ($InstallAll) {
        Write-Host 'Running all on-demand installers.'
        $code = Invoke-SandboxCommand -Id $id -WorkDirectory $work -TimeoutSeconds 7200 `
            -Command '& "$HOME\Documents\tools\install\install_all.ps1"'
        if ($code -ne 0) { exit $code }
        Set-Content (Join-Path $work 'install-all') 'Done'
    }
    exit 0
}

$id = Get-TestSandboxId -WorkDirectory $work
if ($Stop) {
    if ($id) {
        wsb.exe stop --id $id | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Could not stop sandbox $id." }
    }
    Remove-Item (Join-Path $work 'sandbox-id') -ErrorAction SilentlyContinue
    exit 0
}
if (!$id -or !(Test-Path (Join-Path $work 'ready'))) { throw 'No test sandbox is ready. Run with -Start first.' }

if ($Test) {
    $Command = Get-SandboxTestCommand -Test $Test -Filter $Filter -InstalledAll:(Test-Path (Join-Path $work 'install-all'))
    # start_sandbox.ps1 runs the fixtures in Windows PowerShell 5.1.
    $WindowsPowerShell = $Test -eq 'fixtures'
} else {
    $Command = "[Console]::OutputEncoding = New-Object Text.UTF8Encoding `$false`n$Command"
}
exit (Invoke-SandboxCommand -Id $id -WorkDirectory $work -Command $Command -TimeoutSeconds $TimeoutSeconds -WindowsPowerShell:$WindowsPowerShell)
