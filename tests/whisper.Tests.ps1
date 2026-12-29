BeforeAll {
    $script:transcribe = Join-Path $PSScriptRoot '../setup/utils/Invoke-Transcription.ps1'
    . (Join-Path $PSScriptRoot '../resources/download/whisper-models.ps1')
}

Describe 'Whisper model selection' {
    BeforeAll {
        function Get-FileFromUri { param($Uri, $FilePath, $CheckURL, $Sha256) }
        function Write-SynchronizedLog { param($Message) }
    }

    BeforeEach {
        $script:folder = (New-Item -ItemType Directory -Path (Join-Path $TestDrive ([guid]::NewGuid()))).FullName
        Mock Write-SynchronizedLog { }
        Mock Get-FileFromUri { 'model' | Set-Content -LiteralPath $FilePath }
    }

    It 'uses fixed versions, checksums and valid defaults' {
        foreach ($model in @($WHISPER_MODEL_CATALOG.Values) + $WHISPER_VAD_MODEL) {
            $model.Uri | Should -Match '^https://huggingface\.co/[^/]+/[^/]+/resolve/[0-9a-f]{40}/[^/]+\.bin$'
            $model.Sha256 | Should -Match '^[0-9a-f]{64}$'
        }
        foreach ($name in $WHISPER_DEFAULT_MODELS) { $WHISPER_MODEL_CATALOG.Contains($name) | Should -BeTrue }
        "$PSScriptRoot/../dfirws-config.ps1.template" |
            Should -FileContentMatch ([regex]::Escape("`$WHISPER_MODELS = @(`"$($WHISPER_DEFAULT_MODELS -join '", "')`")"))
    }

    It 'downloads the selected models with their checksum' {
        Update-WhisperModel -Selected 'kb-small-q5', 'KB-small-q5' -Directory $folder | Should -Be 'kb-small-q5'
        (Get-ChildItem $folder).Name | Should -Be 'whisper-kb-small-q5.bin', 'whisper-vad.bin'
        Should -Invoke Get-FileFromUri -Times 1 -Exactly -ParameterFilter {
            $Sha256 -eq $WHISPER_MODEL_CATALOG['kb-small-q5'].Sha256 -and $CheckURL -eq 'Yes'
        }
    }

    It 'removes models that are not selected, but not other files' {
        foreach ($name in 'whisper-kb-large.bin', 'whisper-my-own.bin') { 'model' | Set-Content "$folder/$name" }
        Update-WhisperModel -Selected 'small-q5' -Directory $folder | Should -Be 'small-q5'
        "$folder/whisper-kb-large.bin" | Should -Not -Exist
        "$folder/whisper-my-own.bin" | Should -Exist
    }

    It 'downloads nothing for an empty selection' {
        'model' | Set-Content "$folder/whisper-small-q5.bin"
        Update-WhisperModel -Selected @() -Directory $folder | Should -BeNullOrEmpty
        Get-ChildItem $folder | Should -BeNullOrEmpty
        Should -Invoke Get-FileFromUri -Times 0 -Exactly
    }

    It 'keeps the models when the only name is misspelled' {
        'model' | Set-Content "$folder/whisper-small-q5.bin"
        Update-WhisperModel -Selected 'smal-q5' -Directory $folder | Should -BeNullOrEmpty
        "$folder/whisper-small-q5.bin" | Should -Exist
        Should -Invoke Write-SynchronizedLog -Times 1 -ParameterFilter { $Message -like "Error: Unknown model 'smal-q5'*" }
    }

    It 'does not report a model that could not be downloaded' {
        Mock Get-FileFromUri { }
        Update-WhisperModel -Selected 'small-q5' -Directory $folder | Should -BeNullOrEmpty
    }
}

Describe 'Transcription' {
    BeforeEach {
        $script:case = Join-Path $TestDrive ([guid]::NewGuid())
        New-Item -ItemType Directory -Path "$case/out", "$case/models" | Out-Null
        $script:recording = "$case/Analyst's recording [1].m4a"
        'sound' | Set-Content -LiteralPath $recording
        'a' * 10 | Set-Content "$case/models/whisper-kb-small.bin"
        'a' * 20 | Set-Content "$case/models/whisper-kb-large.bin"
        'a' * 30 | Set-Content "$case/models/whisper-large-v3.bin"
        '' | Set-Content "$case/models/whisper-vad.bin"
        '"wav" | Set-Content audio.wav; exit 0' | Set-Content "$case/ffmpeg.ps1"
        '$args -join " " | Set-Content arguments.txt; "Hej" | Set-Content transcript.txt; exit 0' | Set-Content "$case/whisper.ps1"
        $script:options = @{ OutputRoot = "$case/out"; ModelRoot = "$case/models"; Ffmpeg = "$case/ffmpeg.ps1"; Whisper = "$case/whisper.ps1" }
    }

    It 'uses <Expected> for <Language>' -ForEach @(
        @{ Language = 'sv'; Expected = 'whisper-kb-large' }
        @{ Language = 'en'; Expected = 'whisper-large-v3' }
        @{ Language = 'auto'; Expected = 'whisper-large-v3' }
    ) {
        & $transcribe $Language $recording @options | Out-Null
        $run = Get-ChildItem "$case/out" -Directory
        $manifest = Get-Content "$run/run.json" -Raw | ConvertFrom-Json
        $manifest.Status | Should -Be 'Completed'
        $manifest.Model | Should -Be $Expected
        $manifest.InputSHA256 | Should -Be (Get-FileHash -LiteralPath $recording).Hash
        "$run/arguments.txt" | Should -FileContentMatch "$Expected\.bin -l $Language .*--vad"
        "$run/transcript.txt" | Should -FileContentMatch '^MACHINE TRANSCRIPT'
        "$run/transcript.txt" | Should -FileContentMatch '^Hej'
        "$run/audio.wav" | Should -Not -Exist
    }

    It 'can use a chosen model and all of the sound' {
        & $transcribe sv $recording -Model kb-small -AllAudio @options | Out-Null
        $run = Get-ChildItem "$case/out" -Directory
        "$run/arguments.txt" | Should -FileContentMatch 'whisper-kb-small\.bin'
        "$run/arguments.txt" | Should -Not -FileContentMatch '--vad'
    }

    It 'says when there is no speech' {
        '"" | Set-Content transcript.txt; exit 0' | Set-Content "$case/whisper.ps1"
        & $transcribe sv $recording @options | Out-Null
        (Get-Content "$case/out/*/run.json" -Raw | ConvertFrom-Json).Status | Should -Be 'No speech found'
    }

    It 'explains that a model is missing' {
        Remove-Item "$case/models/whisper-large-v3.bin"
        { & $transcribe en $recording @options } | Should -Throw '*No model for ''en''*WHISPER_MODELS*'
        Get-ChildItem "$case/out" | Should -BeNullOrEmpty
    }

    It 'saves a failed run and removes the temporary sound file' {
        'exit 3' | Set-Content "$case/whisper.ps1"
        { & $transcribe sv $recording @options } | Should -Throw '*whisper-cli exited with code 3*'
        (Get-Content "$case/out/*/run.json" -Raw | ConvertFrom-Json).Status | Should -Be 'Failed'
        "$case/out/*/audio.wav" | Should -Not -Exist
    }
}
