BeforeAll {
    $script:scan = Join-Path $PSScriptRoot '../setup/utils/Invoke-YaraScan.ps1'
}

Describe 'YARA folder scan' {
    BeforeEach {
        $script:case = Join-Path $TestDrive ([guid]::NewGuid())
        $script:evidence = New-Item -ItemType Directory -Path "$case/Analyst's evidence [1]"
        New-Item -ItemType Directory -Path "$case/out", "$case/rules/core" | Out-Null
        'rule Example { condition: false }' | Set-Content "$case/rules/core/yara-rules-core.yar"
        $script:options = @{ OutputRoot = "$case/out"; RulesRoot = "$case/rules"; Yara = "$case/yara.ps1" }
    }

    It 'saves the status <Status>' -ForEach @(
        @{ Status = 'No matches'; Matched = 0; Errors = 0; Body = 'exit 0' }
        @{ Status = 'Completed'; Matched = 1; Errors = 0; Body = '"Example file.txt"; exit 0' }
        @{ Status = 'Partial'; Matched = 1; Errors = 1
            Body = '"Example file.txt"; Write-Error "could not open file" -ErrorAction Continue; exit 0' }
    ) {
        $Body | Set-Content $options.Yara
        $output = & $scan core $evidence.FullName @options
        $run = @(Get-ChildItem "$case/out" -Directory)
        $run.Count | Should -Be 1
        $manifest = Get-Content "$run/run.json" -Raw | ConvertFrom-Json
        $manifest.Status | Should -Be $Status
        $manifest.InputPath | Should -Be $evidence.FullName
        $manifest.Matches | Should -Be $Matched
        $manifest.Errors | Should -Be $Errors
        $manifest.RulesSHA256 | Should -Be (Get-FileHash "$case/rules/core/yara-rules-core.yar").Hash
        "$run/results.txt" | Should -FileContentMatch "^Result: $Status, $Matched matches, $Errors error messages"
        $output[-2] | Should -Be "Result: $Status, $Matched matches, $Errors error messages"
    }

    It 'saves a failed scan' {
        'exit 1' | Set-Content $options.Yara
        { & $scan core $evidence.FullName @options } | Should -Throw '*YARA exited with code 1*'
        $run = Get-ChildItem "$case/out" -Directory
        (Get-Content "$run/run.json" -Raw | ConvertFrom-Json).Status | Should -Be 'Failed'
        "$run/results.txt" | Should -FileContentMatch '^Result: Failed'
    }

    It 'saves a scan of a missing folder as failed' {
        'exit 0' | Set-Content $options.Yara
        { & $scan core "$case/missing" @options } | Should -Throw '*Folder not found*'
        (Get-Content "$case/out/*/run.json" -Raw | ConvertFrom-Json).Status | Should -Be 'Failed'
    }
}

Describe 'VLC settings' {
    BeforeAll {
        $ast = [Management.Automation.Language.Parser]::ParseFile("$PSScriptRoot/../setup/wscommon.ps1", [ref]$null, [ref]$null)
        $script:install = $ast.Find({ $args[0] -is [Management.Automation.Language.FunctionDefinitionAst] -and
            $args[0].Name -eq 'Install-VLC' }, $true).Extent.Text
    }

    It 'turns off the privacy question and network lookups, and keeps existing settings' {
        $saved = $env:APPDATA, $env:ProgramFiles
        try {
            $env:APPDATA = "$TestDrive/appdata"
            $env:ProgramFiles = "$TestDrive/programs"
            New-Item -ItemType File -Force -Path "$env:ProgramFiles/VideoLAN/VLC/vlc.exe" | Out-Null
            New-Item -ItemType Directory -Path "$env:ProgramFiles/dfirws" | Out-Null
            . ([scriptblock]::Create($install))
            foreach ($name in 'Start-Process', 'Import-OnDemandContextMenu', 'Add-ToUserPath', 'Remove-InstallerShortcut', 'Add-Shortcut') {
                Set-Item "function:$name" { }
            }
            Install-VLC
            $settings = Get-Content "$env:APPDATA/vlc/vlcrc"
            foreach ($line in 'qt-privacy-ask=0', 'qt-updates-notif=0', 'metadata-network-access=0') { $settings | Should -Contain $line }
            'mine' | Set-Content "$env:APPDATA/vlc/vlcrc"
            Remove-Item "$env:ProgramFiles/dfirws/installed-vlc.txt"
            Install-VLC
            Get-Content "$env:APPDATA/vlc/vlcrc" | Should -Be 'mine'
        } finally {
            $env:APPDATA, $env:ProgramFiles = $saved
        }
    }
}
