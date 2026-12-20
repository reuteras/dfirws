param(
    [Parameter(Mandatory, Position = 0)][string]$Path,
    [string]$OutputRoot = $PWD.ProviderPath,
    [string]$EvtxDump = 'C:\Tools\bin\evtx_dump.exe'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$started = [datetime]::UtcNow
$inputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$runName = "evtx-export-$($started.ToString('yyyyMMddTHHmmssZ'))-$([guid]::NewGuid().ToString('N'))"
$run = Join-Path (Get-Item -LiteralPath $OutputRoot -ErrorAction Stop).FullName $runName
[IO.Directory]::CreateDirectory($run) | Out-Null
$events = Join-Path $run 'events.jsonl'
$log = Join-Path $run 'export.log'
$manifest = [ordered]@{
    Action = 'EVTX export'
    InputPath = $inputPath
    StartedUtc = $started.ToString('o')
    Status = 'Partial'
    Tool = 'evtx_dump'
    ExitCode = $null
    Outputs = @('events.jsonl', 'export.log')
}
$manifestPath = Join-Path $run 'run.json'
$manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath

try {
    if (!(Test-Path -LiteralPath $inputPath -PathType Leaf)) { throw "EVTX input file not found: $inputPath" }
    $parser = Get-Command $EvtxDump -ErrorAction Stop
    Push-Location -LiteralPath $run
    try {
        & $parser -o jsonl --stop-after-one-error $inputPath > events.jsonl 2> export.log
        $manifest.ExitCode = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($manifest.ExitCode -ne 0) { throw "evtx_dump exited with code $($manifest.ExitCode)." }
    $manifest.Status = if ((Get-Item -LiteralPath $events).Length) { 'Completed' } else { 'No events' }
} catch {
    $manifest.Status = 'Failed'
    Add-Content -LiteralPath $log -Value $_.Exception.Message
    throw "EVTX export failed. See '$log'."
} finally {
    $manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath
}

Write-Output "EVTX export ($($manifest.Status)): $run"
