# Pester tests for setup/utils/Show-DecodedScript.ps1. A stand-in decoder replaces
# decode-vbe.py, which is a download.

Describe 'Show-DecodedScript.ps1' {
    BeforeAll {
        $script:tool = Join-Path $PSScriptRoot '../setup/utils/Show-DecodedScript.ps1'
        $script:decoder = Join-Path $TestDrive 'decoder.ps1'
        $script:sample = Join-Path $TestDrive "Analyst's [1] sample.vbe"
        [IO.File]::WriteAllText($sample, 'encoded')
        Push-Location $TestDrive
    }
    AfterAll { Pop-Location }

    It 'saves the source and removes escape sequences from the terminal output' {
        Set-Content $decoder '$null = @($input); "line 1$([char]27)[31m"; "line 2"; exit 0'
        $output = (& pwsh -NoProfile -File $tool $sample -Python $decoder -Decoder x) -join "`n"
        $LASTEXITCODE | Should -Be 0
        $output | Should -Match 'line 1\?\[31m\nline 2'
        $saved = @(Get-ChildItem $TestDrive -Filter 'decoded-*.txt')
        $saved.Count | Should -Be 1
        Get-Content -Raw $saved[0].FullName | Should -BeExactly "line 1$([char]27)[31m`nline 2"
    }

    It 'saves nothing when the file has no encoded script' {
        Remove-Item (Join-Path $TestDrive 'decoded-*.txt') -ErrorAction SilentlyContinue
        Set-Content $decoder '$null = @($input); "No encoded script found!"; exit 0'
        & pwsh -NoProfile -File $tool $sample -Python $decoder -Decoder x | Should -Be 'No encoded script found.'
        $LASTEXITCODE | Should -Be 1
        @(Get-ChildItem $TestDrive -Filter 'decoded-*.txt').Count | Should -Be 0
    }
}
