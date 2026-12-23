# Runs inside the sandbox for scripts/Invoke-SandboxTest.ps1. "wsb exec" returns no
# output, so save it in the run directory and return the exit code of the command.
param(
    [Parameter(Mandatory)][string]$RunDirectory,
    [int]$TimeoutSeconds = 1800,
    [switch]$WindowsPowerShell
)

$ErrorActionPreference = 'Stop'
try {
    # The session that "wsb exec" uses can be older than the PATH set during setup.
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    $shell = if ($WindowsPowerShell) { 'powershell.exe' } else { "$env:ProgramFiles\PowerShell\7\pwsh.exe" }
    $process = Start-Process -FilePath $shell -PassThru -WindowStyle Hidden -WorkingDirectory $HOME `
        -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$RunDirectory\command.ps1`"" `
        -RedirectStandardOutput "$RunDirectory\output.txt" -RedirectStandardError "$RunDirectory\error.txt"
    # Windows PowerShell 5.1 loses ExitCode unless the handle is opened early.
    $null = $process.Handle
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
        taskkill.exe /T /F /PID $process.Id | Out-Null
        Set-Content "$RunDirectory\timeout.txt" "Stopped after $TimeoutSeconds seconds."
        exit 124
    }
    exit $process.ExitCode
} catch {
    Set-Content "$RunDirectory\runner-error.txt" "$_"
    exit 125
}
