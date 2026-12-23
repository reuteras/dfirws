# Functions for scripts/Invoke-SandboxTest.ps1.
$SANDBOX_TOOLS = 'C:\Users\WDAGUtilityAccount\Documents\tools'

function Get-SandboxId {
    $json = wsb.exe list --raw | Out-String
    if ($LASTEXITCODE -ne 0) { throw 'wsb list failed.' }
    ($json | ConvertFrom-Json).WindowsSandboxEnvironments | ForEach-Object Id
}

# The saved ID counts only while that sandbox is still running.
function Get-TestSandboxId {
    param([string]$WorkDirectory)
    $file = Join-Path $WorkDirectory 'sandbox-id'
    if (!(Test-Path $file)) { return }
    $saved = (Get-Content $file -Raw).Trim()
    if ($saved -in @(Get-SandboxId)) { $saved }
}

# Build the configuration from the -Verify template, with its own C:\log and logon script.
function New-TestSandboxConfig {
    param([string]$Root, [string]$WorkDirectory)
    $template = Get-Content (Join-Path $Root 'resources\templates\generate_verify.wsb.template') -Raw
    $config = [xml]$template.Replace('__SANDBOX__', "$Root\")
    foreach ($folder in $config.Configuration.MappedFolders.MappedFolder) {
        $folder.HostFolder = [IO.Path]::GetFullPath($folder.HostFolder)
        if ($folder.SandboxFolder -eq 'C:\log') { $folder.HostFolder = $WorkDirectory }
        elseif ($folder.ReadOnly -ne 'true') { throw "Unexpected writable folder $($folder.HostFolder)" }
    }
    $config.Configuration.LogonCommand.Command = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\log\bootstrap.ps1'
    $config
}

function Start-TestSandbox {
    param([string]$Root, [string]$WorkDirectory, [int]$TimeoutMinutes = 45)

    New-Item -ItemType Directory -Force -Path (Join-Path $WorkDirectory 'runs') | Out-Null
    foreach ($file in 'ready', 'install-all', 'sandbox-id', 'start_sandbox.log') {
        Remove-Item (Join-Path $WorkDirectory $file) -ErrorAction SilentlyContinue
    }
    # C:\log\log.txt must not exist: start_sandbox.ps1 would then do a full -Verify run.
    if (Test-Path (Join-Path $WorkDirectory 'log.txt')) { throw "Remove log.txt from $WorkDirectory." }
    Set-Content (Join-Path $WorkDirectory 'bootstrap.ps1') @"
New-Item -ItemType Directory -Force "`$HOME\Desktop\readwrite" | Out-Null
powershell -sta -NoProfile -ExecutionPolicy Unrestricted -File $SANDBOX_TOOLS\start_sandbox.ps1 *> C:\log\start_sandbox.log
Set-Content C:\log\ready `$LASTEXITCODE
"@
    $wsb = Join-Path $WorkDirectory 'sandbox-test.wsb'
    (New-TestSandboxConfig -Root $Root -WorkDirectory $WorkDirectory).Save($wsb)
    # Opening the file also opens the window. "wsb exec" needs it for a user session.
    Start-Process $wsb

    $deadline = (Get-Date).AddMinutes(2)
    while (!($id = Get-SandboxId | Select-Object -First 1)) {
        if ((Get-Date) -gt $deadline) { throw 'The sandbox did not start.' }
        Start-Sleep 1
    }
    Set-Content (Join-Path $WorkDirectory 'sandbox-id') $id
    Write-Host "Started sandbox $id. Waiting for setup."

    $ready = Join-Path $WorkDirectory 'ready'
    $deadline = (Get-Date).AddMinutes($TimeoutMinutes)
    while (!(Test-Path $ready)) {
        if ((Get-Date) -gt $deadline) { throw "Setup did not finish in $TimeoutMinutes minutes. See start_sandbox.log in $WorkDirectory." }
        if ($id -notin @(Get-SandboxId)) { throw 'The sandbox was closed during setup.' }
        Start-Sleep 2
    }
    Start-Sleep -Milliseconds 500
    $code = "$(Get-Content $ready)".Trim()
    if ($code -ne '0') { throw "start_sandbox.ps1 ended with exit code '$code'. See start_sandbox.log in $WorkDirectory." }
    $id
}

function Get-SandboxTestCommand {
    param([string]$Test, [string]$Filter = '*', [switch]$InstalledAll)
    switch ($Test) {
        'menus' {
            $onDemand = if ($InstalledAll) { '' } else { ' -AllowMissingOnDemand' }
            "& '$SANDBOX_TOOLS\utils\test-context-menus.ps1' -Automated -Run -Filter '$($Filter.Replace("'", "''"))'$onDemand"
        }
        'shortcuts' { "& '$SANDBOX_TOOLS\utils\test-shortcuts.ps1'" }
        'fixtures' { ". '$SANDBOX_TOOLS\wscommon.ps1'`n& '$SANDBOX_TOOLS\utils\test-application-fixtures.ps1'" }
    }
}

# Run a command in the user session, print its output and return its exit code.
function Invoke-SandboxCommand {
    param([string]$Id, [string]$WorkDirectory, [string]$Command, [int]$TimeoutSeconds = 1800, [switch]$WindowsPowerShell)

    $name = Get-Date -Format 'yyyyMMdd-HHmmss-fffffff'
    $run = Join-Path $WorkDirectory "runs\$name"
    New-Item -ItemType Directory -Path $run | Out-Null
    # Windows PowerShell 5.1 needs the BOM to read non-ASCII text.
    Set-Content (Join-Path $run 'command.ps1') -Encoding utf8BOM -Value "$Command`nif (`$null -ne `$LASTEXITCODE) { exit `$LASTEXITCODE }"
    Write-Host "Output: $run"

    $job = "powershell -NoProfile -ExecutionPolicy Bypass -File $SANDBOX_TOOLS\utils\run-sandbox-job.ps1 -RunDirectory C:\log\runs\$name -TimeoutSeconds $TimeoutSeconds"
    if ($WindowsPowerShell) { $job += ' -WindowsPowerShell' }
    $reply = wsb.exe exec --id $Id --run-as ExistingLogin --command $job --raw 2>&1 | Out-String
    # wsb itself returns 0 when the command fails. The exit code is in the JSON.
    if ($LASTEXITCODE -ne 0) { throw "wsb exec failed: $reply" }
    foreach ($file in 'output.txt', 'error.txt', 'timeout.txt', 'runner-error.txt') {
        $path = Join-Path $run $file
        if (Test-Path $path) { Get-Content $path | Out-Host }
    }
    ($reply | ConvertFrom-Json).ExitCode
}
