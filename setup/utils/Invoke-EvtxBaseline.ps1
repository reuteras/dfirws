param(
    [Parameter(Mandatory, Position = 0)][ValidateSet('Create', 'Compare', 'Promote', 'History', 'Publish')][string]$Action,
    [Parameter(Position = 1)][string]$Capture,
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
    $arguments += $Capture
}
if ($Action -eq 'Compare') { $arguments += @('--output-root', $OutputRoot) }
if ($Action -eq 'Promote') {
    if (!$Against) { throw 'Use -Against with the baseline ID printed by Compare.' }
    $arguments += @('--against', $Against)
}
if ($Rules -and $Action -in 'Create', 'Compare') { $arguments += @('--rules', $Rules) }

& $Python (Join-Path $PSScriptRoot 'evtx-baseline.py') @arguments
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
