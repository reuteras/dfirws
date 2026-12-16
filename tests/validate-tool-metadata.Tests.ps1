BeforeAll {
    $script:validator = Join-Path $PSScriptRoot "..\scripts\validate-tool-metadata.ps1"

    function New-FixtureRepo {
        param([string]$Definition)
        $root = Join-Path $TestDrive ([guid]::NewGuid().ToString())
        New-Item -ItemType Directory -Path "$root\docs", "$root\resources\download", "$root\setup\install" | Out-Null
        @'
# Canonical Categories and Tags

## Canonical Categories

| Category | Description |
|----------|-------------|
| `Network` | Network tools |
| `Utilities` | Utilities |

## Canonical Tag List

| Tag | Description |
|-----|-------------|
| `network-analysis` | Network analysis |
| `pcap` | Packet captures |
| `cli` | Command line |

## Source Types

| Source | Label |
|--------|-------|
| `notatag` | Not a tag |
'@ | Set-Content -Path "$root\docs\categories-and-tags.md"
        Set-Content -Path "$root\resources\download\fixture.ps1" -Value $Definition
        return $root
    }

    function New-Definition {
        param(
            [string]$Category = "Network",
            [string]$Tags = '"network-analysis", "pcap"',
            [string]$Lnk = "",
            [string]$Homepage = "https://example.com/"
        )
        $shortcuts = if ($Lnk) { "@(@{ Lnk = `"``${HOME}\Desktop\dfirws\$Lnk`"; Target = `"x`" })" } else { "@()" }
        @"
`$TOOL_DEFINITIONS += @{
    Name = "fixture"
    Category = "$Category"
    Shortcuts = $shortcuts
    Tags = @($Tags)
    Homepage = "$Homepage"
    Vendor = "vendor"
    License = "MIT"
    LicenseUrl = "https://example.com/license"
    Usage = "fixture"
    Tips = "fixture"
}
"@
    }

    function Invoke-Validator {
        param([string]$Root)
        $output = & pwsh -NoProfile -File $script:validator -RepoRoot $Root -Strict 2>&1
        return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = ($output -join "`n") }
    }
}

Describe "validate-tool-metadata.ps1" {
    It "passes a valid definition" {
        $result = Invoke-Validator (New-FixtureRepo (New-Definition -Lnk "Network\fixture.lnk"))
        $result.Output | Should -Match "0 error\(s\), 0 warning\(s\)"
        $result.ExitCode | Should -Be 0
    }

    It "fails on a category that is not canonical" {
        $result = Invoke-Validator (New-FixtureRepo (New-Definition -Category "Bogus"))
        $result.Output | Should -Match "Category 'Bogus' is not in"
        $result.ExitCode | Should -Be 1
    }

    It "fails when Category differs from the shortcut folder" {
        $result = Invoke-Validator (New-FixtureRepo (New-Definition -Lnk "Utilities\fixture.lnk"))
        $result.Output | Should -Match "differs from the shortcut folder 'Utilities'"
        $result.ExitCode | Should -Be 1
    }

    It "fails without tags" {
        $result = Invoke-Validator (New-FixtureRepo (New-Definition -Tags ""))
        $result.Output | Should -Match "0 tags, use 2-6"
        $result.ExitCode | Should -Be 1
    }

    It "fails with a single tag" {
        $result = Invoke-Validator (New-FixtureRepo (New-Definition -Tags '"pcap"'))
        $result.Output | Should -Match "1 tags, use 2-6"
        $result.ExitCode | Should -Be 1
    }

    It "fails on a tag that is not canonical" {
        $result = Invoke-Validator (New-FixtureRepo (New-Definition -Tags '"pcap", "notatag"'))
        $result.Output | Should -Match "tag 'notatag' is not in"
        $result.ExitCode | Should -Be 1
    }

    It "fails on a tag that is not lowercase and hyphenated" {
        $result = Invoke-Validator (New-FixtureRepo (New-Definition -Tags '"pcap", "Network_Analysis"'))
        $result.Output | Should -Match "tag 'Network_Analysis' is not lowercase"
        $result.ExitCode | Should -Be 1
    }

    It "fails in strict mode on a warning such as an empty Homepage" {
        $result = Invoke-Validator (New-FixtureRepo (New-Definition -Homepage ""))
        $result.Output | Should -Match "empty Homepage"
        $result.ExitCode | Should -Be 1
    }
}

Describe "Menu validation" {
    It "detects duplicate loop entries, missing paths, invalid switches and working directories" {
        $menus = @'
    ContextMenu = @(
        foreach ($ext in @(".csv", ".txt")) {
            @{ Extension = $ext; Name = "Inspect"; Command = 'wt.exe tool'; RequiresInstall = 'Unknown' }
        }
        @{ Extension = ".csv"; Name = "Inspect"; Command = 'tool "%1"' }
    )
'@
        $result = Invoke-Validator (New-FixtureRepo ((New-Definition).Replace('    Tips =', "$menus`n    Tips =")))
        $result.ExitCode | Should -Be 1
        $result.Output | Should -Match "duplicate menu '.csv/Inspect'"
        $result.Output | Should -Match 'missing %1'
        $result.Output | Should -Match 'missing readwrite'
        $result.Output | Should -Match 'invalid RequiresInstall'
    }

    It "keeps missing menus advisory under Strict" {
        $definition = (New-Definition).Replace('    Tips =', '    FileExtensions = @(".csv")' + "`n    Tips =")
        $result = Invoke-Validator (New-FixtureRepo $definition)
        $result.ExitCode | Should -Be 0
        $result.Output | Should -Match '1 info'
    }
}
