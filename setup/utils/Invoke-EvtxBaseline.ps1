<#
.SYNOPSIS
    Compare event logs with logs from a known-good computer.

.DESCRIPTION
    Create   make a baseline from one or more captures.
    Compare  show what a capture has that the baseline does not have. Open summary.html in the result first.
    Add      add a compared capture to the baseline, so that rare but normal events stop showing up as new.
    Promote  replace the baseline with a compared capture.
    History  list the baselines in the database.
    Publish  save the active baseline as a new database for other analysts.

    See docs\evtx-baselines.md.

.PARAMETER Capture
    Folder with EVTX files (several for Create), candidate ID for Add and Promote, or the new file for Publish.

.PARAMETER Against
    The baseline ID that Compare printed. Used with Add and Promote.

.EXAMPLE
    Invoke-EvtxBaseline.ps1 Create "$HOME\Desktop\readonly\golden-A\evtx", "$HOME\Desktop\readonly\golden-B\evtx"
    Invoke-EvtxBaseline.ps1 Compare "$HOME\Desktop\readonly\host01\evtx"
#>
param(
    [Parameter(Mandatory, Position = 0)][ValidateSet('Create', 'Compare', 'Add', 'Promote', 'History', 'Publish')][string]$Action,
    [Parameter(Position = 1)][string[]]$Capture,
    [string]$Against,
    [string]$Database = (Join-Path $HOME 'Desktop/readwrite/evtx-baseline.sqlite3'),
    [string]$OutputRoot = (Join-Path $HOME 'Desktop/readwrite'),
    [string]$Rules,
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]*$')][string]$GoldenName,
    [string]$GoldenRoot = 'C:\enrichment\golden-images',
    [string]$Python = 'C:\venv\default\Scripts\python.exe'
)

$ErrorActionPreference = 'Stop'
if ($GoldenName) {
    if ($Action -notin 'Compare', 'History' -or $PSBoundParameters.ContainsKey('Database')) {
        throw 'Use -GoldenName with Compare or History, without -Database.'
    }
    $seed = Join-Path (Join-Path $GoldenRoot $GoldenName) 'evtx-baseline.sqlite3'
    $digest = (Get-FileHash -LiteralPath $seed -Algorithm SHA256).Hash
    $Database = Join-Path $OutputRoot "golden-$GoldenName-$digest.sqlite3"
    if (!(Test-Path -LiteralPath $Database -PathType Leaf)) {
        $staged = Join-Path $OutputRoot "golden-$([guid]::NewGuid().ToString('N')).tmp"
        try {
            Copy-Item -LiteralPath $seed -Destination $staged
            if ((Get-FileHash -LiteralPath $staged -Algorithm SHA256).Hash -ne $digest) {
                throw 'The published baseline changed during sync. Retry after sync finishes.'
            }
            try {
                [IO.File]::Move($staged, $Database)
            } catch [IO.IOException] {
                if (!(Test-Path -LiteralPath $Database -PathType Leaf)) { throw }
            }
        } finally {
            Remove-Item -LiteralPath $staged -Force -ErrorAction SilentlyContinue
        }
    }
}
$arguments = @('--db', $Database, $Action.ToLowerInvariant())
if ($Action -ne 'History') {
    if (!$Capture) { throw 'Supply a capture directory, candidate ID, or publication destination.' }
    if ($Capture.Count -gt 1 -and $Action -ne 'Create') { throw 'Only Create takes more than one capture.' }
    $arguments += $Capture
}
if ($Action -eq 'Compare') { $arguments += @('--output-root', $OutputRoot) }
if ($Action -in 'Add', 'Promote') {
    if (!$Against) { throw 'Use -Against with the baseline ID printed by Compare.' }
    $arguments += @('--against', $Against)
}
if ($Rules -and $Action -in 'Create', 'Compare') { $arguments += @('--rules', $Rules) }

& $Python (Join-Path $PSScriptRoot 'evtx-baseline.py') @arguments
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
