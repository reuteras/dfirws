param(
    [Parameter(Mandatory, Position = 0)][string]$Path,
    [string]$OutputRoot = $PWD.ProviderPath,
    [string]$EvtxDump = 'C:\Tools\bin\evtx_dump.exe',
    [ValidateSet('Jsonl', 'Csv')][string]$Format = 'Jsonl',
    [string]$EvtxECmd = 'C:\Tools\Zimmerman\EvtxeCmd\EvtxECmd.exe',
    [switch]$OpenTimeline
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
if ($OpenTimeline -and $Format -ne 'Csv') { throw 'Timeline Explorer requires -Format Csv.' }
$outputName = if ($Format -eq 'Csv') { 'events.csv' } else { 'events.jsonl' }
$started = [datetime]::UtcNow
$inputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$runName = "evtx-export-$($started.ToString('yyyyMMddTHHmmssZ'))-$([guid]::NewGuid().ToString('N'))"
$run = Join-Path (Get-Item -LiteralPath $OutputRoot -ErrorAction Stop).FullName $runName
[IO.Directory]::CreateDirectory($run) | Out-Null
$events = Join-Path $run $outputName
$log = Join-Path $run 'export.log'
$manifest = [ordered]@{
    Action = 'EVTX export'
    InputPath = $inputPath
    StartedUtc = $started.ToString('o')
    Status = 'Partial'
    Tool = if ($Format -eq 'Csv') { 'EvtxECmd' } else { 'evtx_dump' }
    ExitCode = $null
    Outputs = @($outputName, 'export.log')
}
$manifestPath = Join-Path $run 'run.json'
$manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath

try {
    if (!(Test-Path -LiteralPath $inputPath -PathType Leaf)) { throw "EVTX input file not found: $inputPath" }
    $parserPath = if ($Format -eq 'Csv') { $EvtxECmd } else { $EvtxDump }
    $parser = Get-Command $parserPath -ErrorAction Stop
    Push-Location -LiteralPath $run
    try {
        if ($Format -eq 'Csv') {
            & $parser -f $inputPath --csv $run --csvf $outputName > export.log 2>&1
        } else {
            & $parser -o jsonl --stop-after-one-error $inputPath > events.jsonl 2> export.log
        }
        $manifest.ExitCode = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($manifest.ExitCode -ne 0) { throw "$($manifest.Tool) exited with code $($manifest.ExitCode)." }
    if (!(Test-Path -LiteralPath $events -PathType Leaf)) { throw "$($manifest.Tool) did not produce $outputName." }
    # EvtxECmd exits with 0 and writes only the CSV header when it skips an invalid file.
    if ($Format -eq 'Csv' -and (Select-String -LiteralPath $log -Pattern '^Processed 0 files\b' -Quiet)) {
        throw 'EvtxECmd could not read the input as an EVTX file.'
    }
    $hasRecords = if ($Format -eq 'Csv') {
        @(Get-Content -LiteralPath $events -TotalCount 2).Count -eq 2
    } else {
        (Get-Item -LiteralPath $events).Length -gt 0
    }
    $manifest.Status = if ($Format -eq 'Csv' -and (Select-String -LiteralPath $log -Pattern ' error count: [1-9][0-9,.]*\s*$' -Quiet)) {
        'Partial'
    } elseif ($hasRecords) { 'Completed' } else { 'No events' }
} catch {
    $manifest.Status = 'Failed'
    Add-Content -LiteralPath $log -Value $_.Exception.Message
    throw "EVTX export failed. See '$log'."
} finally {
    $manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath
}

Write-Output "EVTX export ($($manifest.Status)): $run"
if ($OpenTimeline -and $hasRecords) {
    try {
        $viewer = Join-Path $env:ProgramFiles 'TimelineExplorer/TimelineExplorer.exe'
        Start-Process -FilePath $viewer -ArgumentList ('"{0}"' -f $events)
    } catch {
        Write-Warning "Could not open Timeline Explorer. Open '$events' manually. $_"
    }
}
