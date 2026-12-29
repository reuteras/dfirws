# Transcribe the speech in an audio or video file with whisper.cpp, offline.
param(
    # sv, en, another language code, or auto to detect the language.
    [Parameter(Mandatory, Position = 0)][ValidatePattern('^([a-z]{2,3}|auto)$')][string]$Language,
    [Parameter(Mandatory, Position = 1)][string]$Path,
    # Name of a model in ModelRoot, for example large-v3. Default: the largest one that fits the language.
    [string]$Model,
    # Also transcribe parts where no speech was detected. Can find quiet speech, but adds more invented words.
    [switch]$AllAudio,
    [string]$OutputRoot = $PWD.ProviderPath,
    [string]$ModelRoot = 'C:\Tools\whisper-models',
    [string]$Whisper = 'C:\Tools\whisper\whisper-cli.exe',
    [string]$Ffmpeg = 'C:\Tools\ffmpeg\bin\ffmpeg.exe'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$inputFile = Get-Item -LiteralPath $Path -Force
if ($inputFile -isnot [IO.FileInfo]) { throw "Expected a file: $Path" }

$models = @(Get-ChildItem -LiteralPath $ModelRoot -Filter 'whisper-*.bin' -File -ErrorAction SilentlyContinue |
    Where-Object Name -ne 'whisper-vad.bin' | Sort-Object Length -Descending)
$modelFile = if ($Model) {
    $models | Where-Object BaseName -eq "whisper-$Model"
} else {
    $general = $models | Where-Object Name -notlike 'whisper-kb-*'
    if ($Language -eq 'sv') { @($models | Where-Object Name -like 'whisper-kb-*') + @($general) | Select-Object -First 1 }
    else { $general | Select-Object -First 1 }
}
if (!$modelFile) {
    throw "No model for '$Language' in $ModelRoot. Select models with WHISPER_MODELS in dfirws-config.ps1 and run downloadFiles.ps1 -Release."
}

$started = [datetime]::UtcNow
$runName = "transcript-$Language-$($started.ToString('yyyyMMddTHHmmssZ'))-$([guid]::NewGuid().ToString('N'))"
$run = Join-Path (Get-Item -LiteralPath $OutputRoot).FullName $runName
[IO.Directory]::CreateDirectory($run) | Out-Null
$manifestPath = Join-Path $run 'run.json'
$manifest = [ordered]@{
    Action = "Transcription ($Language)"
    InputPath = $inputFile.FullName
    InputSHA256 = (Get-FileHash -LiteralPath $inputFile.FullName -Algorithm SHA256).Hash
    StartedUtc = $started.ToString('o')
    FinishedUtc = $null
    Status = 'Partial'
    Model = $modelFile.BaseName
    SpeechDetection = !$AllAudio
    Outputs = @('transcript.txt', 'transcript.srt', 'transcription.log')
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath

$encoding = [Console]::OutputEncoding
Push-Location -LiteralPath $run
try {
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    & $Ffmpeg -hide_banner -nostdin -i $inputFile.FullName -vn -ar 16000 -ac 1 -c:a pcm_s16le -rf64 auto audio.wav 2> transcription.log
    if ($LASTEXITCODE -ne 0) { throw "ffmpeg could not read the sound (exit code $LASTEXITCODE)." }

    Write-Output "Transcribing with $($modelFile.BaseName). This can take longer than the recording."
    # The text files are relative names, so the path of the case folder does not matter.
    $options = @('-m', $modelFile.FullName, '-l', $Language, '-t', [Environment]::ProcessorCount, '-otxt', '-osrt', '-of', 'transcript')
    if (!$AllAudio) { $options += '--vad', '-vm', (Join-Path $ModelRoot 'whisper-vad.bin') }
    & $Whisper @options audio.wav 2>> transcription.log
    if ($LASTEXITCODE -ne 0) { throw "whisper-cli exited with code $LASTEXITCODE." }
    if (!(Test-Path -LiteralPath transcript.txt)) { throw 'whisper-cli did not save a transcript.' }

    $text = (Get-Content -LiteralPath transcript.txt -Raw) ?? ''
    $manifest.Status = if ($text.Trim()) { 'Completed' } else { 'No speech found' }
    @(
        'MACHINE TRANSCRIPT. It can miss speech and contain words that were never said. Check it against the recording.'
        "File: $($inputFile.FullName)"
        "SHA256: $($manifest.InputSHA256)"
        "Model: $($modelFile.BaseName), language: $Language, speech detection: $(if ($AllAudio) { 'off' } else { 'on' })"
        ''
        $(if ($text.Trim()) { $text.TrimEnd() } else { 'No speech found.' })
    ) | Set-Content -LiteralPath transcript.txt
} catch {
    $manifest.Status = 'Failed'
    Add-Content -LiteralPath transcription.log -Value $_.Exception.Message
    throw "Transcription failed. See '$(Join-Path $run 'transcription.log')'. $($_.Exception.Message)"
} finally {
    Remove-Item -LiteralPath audio.wav -Force -ErrorAction SilentlyContinue
    Pop-Location
    [Console]::OutputEncoding = $encoding
    $manifest.FinishedUtc = [datetime]::UtcNow.ToString('o')
    $manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath
}

Write-Output "Transcription ($($manifest.Status)): $run"
Write-Output 'The transcript can contain errors. Check the important parts against the recording.'
