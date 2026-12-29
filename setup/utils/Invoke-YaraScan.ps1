# Scan a folder with YARA Forge rules. A run folder is always saved, so a scan
# without matches can be told apart from one that failed or was never run.
param(
    [Parameter(Mandatory, Position = 0)][ValidateSet('core', 'extended')][string]$Ruleset,
    [Parameter(Mandatory, Position = 1)][string]$Folder,
    [string]$OutputRoot = $PWD.ProviderPath,
    [string]$Yara = 'C:\Tools\bin\yara.exe',
    [string]$RulesRoot = 'C:\enrichment\yara\packages'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$started = [datetime]::UtcNow
$inputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Folder)
$rules = Join-Path $RulesRoot "$Ruleset/yara-rules-$Ruleset.yar"
$runName = "yara-$Ruleset-$($started.ToString('yyyyMMddTHHmmssZ'))-$([guid]::NewGuid().ToString('N'))"
$run = Join-Path (Get-Item -LiteralPath $OutputRoot).FullName $runName
[IO.Directory]::CreateDirectory($run) | Out-Null
$results = Join-Path $run 'results.txt'
$manifestPath = Join-Path $run 'run.json'
$manifest = [ordered]@{
    Action = "YARA scan (Forge $Ruleset)"
    InputPath = $inputPath
    StartedUtc = $started.ToString('o')
    FinishedUtc = $null
    Status = 'Partial'
    Rules = $rules
    RulesSHA256 = $null
    Matches = 0
    Errors = 0
    ExitCode = $null
    Outputs = @('results.txt')
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath

$writer = [IO.StreamWriter]::new($results)
$writer.AutoFlush = $true
try {
    $writer.WriteLine("YARA scan with the Forge $Ruleset rules")
    $writer.WriteLine("Folder: $inputPath")
    $writer.WriteLine("Started (UTC): $($manifest.StartedUtc)")
    $writer.WriteLine('')
    if (!(Test-Path -LiteralPath $inputPath -PathType Container)) { throw "Folder not found: $inputPath" }
    $manifest.RulesSHA256 = (Get-FileHash -LiteralPath $rules -Algorithm SHA256).Hash
    & $Yara -w -r $rules $inputPath 2>&1 | ForEach-Object {
        if ($_ -is [Management.Automation.ErrorRecord]) { $manifest.Errors++ } else { $manifest.Matches++ }
        $writer.WriteLine("$_")
        "$_"
    }
    $manifest.ExitCode = $LASTEXITCODE
    if ($manifest.ExitCode -ne 0 -and !$manifest.Matches) { throw "YARA exited with code $($manifest.ExitCode)." }
    $manifest.Status = if ($manifest.Errors -or $manifest.ExitCode -ne 0) { 'Partial' }
        elseif ($manifest.Matches) { 'Completed' } else { 'No matches' }
} catch {
    $manifest.Status = 'Failed'
    $writer.WriteLine($_.Exception.Message)
    throw "YARA scan failed. See '$results'. $($_.Exception.Message)"
} finally {
    $manifest.FinishedUtc = [datetime]::UtcNow.ToString('o')
    $writer.WriteLine('')
    $writer.WriteLine("Finished (UTC): $($manifest.FinishedUtc)")
    $writer.WriteLine("Result: $($manifest.Status), $($manifest.Matches) matches, $($manifest.Errors) error messages")
    $writer.Dispose()
    $manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath
}

Write-Output "Result: $($manifest.Status), $($manifest.Matches) matches, $($manifest.Errors) error messages"
Write-Output "Saved $results"
