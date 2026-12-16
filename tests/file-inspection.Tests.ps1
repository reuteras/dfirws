BeforeAll {
    $script:inspect = Join-Path $PSScriptRoot '../setup/utils/Show-FileInspection.ps1'
    $script:sample = Join-Path $TestDrive "Analyst's [case].bin"
    [IO.File]::WriteAllBytes($sample, [byte[]](0..255 + 0..15))
}

Describe 'Native file inspection' {
    It 'uses literal paths and only previews the first 256 bytes' {
        $hex = & $inspect Hex $sample
        ($hex.Bytes | Measure-Object).Count | Should -Be 256
    }

    It 'returns local and UTC timestamps' {
        $times = & $inspect Times $sample
        $times.Count | Should -Be 3
        $times[0].UTC | Should -Match 'Z$'
        $times[0].Local | Should -Match '[+-]\d\d:\d\d$'
    }

    It 'encodes only small files' {
        (& $inspect Base64 $sample) | Should -BeExactly ([Convert]::ToBase64String([IO.File]::ReadAllBytes($sample)))
        $large = Join-Path $TestDrive 'large'
        [IO.File]::WriteAllBytes($large, [byte[]]::new(1MB + 1))
        { & $inspect Base64 $large } | Should -Throw '*1 MiB*'
    }

    It 'lists Zone.Identifier without the default stream on NTFS' -Skip:(-not $IsWindows) {
        Set-Content -LiteralPath $sample -Stream Zone.Identifier -Value '[ZoneTransfer]', 'ZoneId=3'
        (& $inspect Streams $sample).Stream | Should -Be 'Zone.Identifier'
        (& $inspect Zone $sample) | Should -Contain 'ZoneId=3'
        Push-Location $TestDrive
        try {
            & $inspect StreamReport $TestDrive
            (Import-Csv streams-*.csv).Stream | Should -Contain 'Zone.Identifier'
        } finally { Pop-Location }
    }
}
