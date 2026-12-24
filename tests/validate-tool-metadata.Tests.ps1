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

Describe "Intentional menu exclusions" {
    It "counts a documented exemption separately from the review backlog" {
        $definition = (New-Definition).Replace('    Tips =', @'
    FileExtensions = @(".csv")
    ContextMenuSkipReason = "Library consumed by a separate viewer."
    Tips =
'@)
        $result = Invoke-Validator (New-FixtureRepo $definition)
        $result.ExitCode | Should -Be 0
        $result.Output | Should -Match '1 intentionally skipped, 0 with file extensions'
    }

    It "rejects an empty reason and a conflicting menu" {
        $definition = (New-Definition).Replace('    Tips =', @'
    ContextMenuSkipReason = " "
    ContextMenu = @(@{ Name = "Inspect"; Extension = "csv"; Command = 'tool "%1"'; RequiresInstal = "Foo" })
    Tips =
'@)
        $result = Invoke-Validator (New-FixtureRepo $definition)
        $result.ExitCode | Should -Be 1
        $result.Output | Should -Match 'non-empty literal'
        $result.Output | Should -Match 'both a menu and ContextMenuSkipReason'
        $result.Output | Should -Match 'invalid menu extension'
        $result.Output | Should -Match 'unknown menu field'
    }
}

Describe "On-demand menu validation" {
    It "requires an import in the matching installer even for a valid switch" {
        $definition = (New-Definition).Replace('    Tips =', @'
    FileExtensions = @(".csv")
    ContextMenu = @(@{ Name = "Inspect"; Extension = ".csv"; Command = 'tool "%1"'; RequiresInstall = "Viewer" })
    Tips =
'@)
        $root = New-FixtureRepo $definition
        New-Item -ItemType Directory -Path "$root/setup/utils" | Out-Null
        'param([switch]$Viewer)' | Set-Content "$root/setup/utils/dfirws-install.ps1"
        'function Install-Other { Import-OnDemandContextMenu -Name Viewer }' | Set-Content "$root/setup/wscommon.ps1"
        $result = Invoke-Validator $root
        $result.ExitCode | Should -Be 1
        $result.Output | Should -Match 'Install-Viewer must call Import-OnDemandContextMenu'
        'function Install-Viewer { Import-OnDemandContextMenu -Name Viewer }' | Set-Content "$root/setup/wscommon.ps1"
        (Invoke-Validator $root).ExitCode | Should -Be 0
    }
}

Describe "Context menu groups" {
    It "accepts a group label and rejects registry separators and ambiguous labels" {
        $definition = (New-Definition).Replace('    Tips =', @'
    FileExtensions = @(".csv")
    ContextMenu = @(@{ Name = "Inspect"; Extension = ".csv"; Group = "File types"; Command = 'tool "%1"' })
    Tips =
'@)
        (Invoke-Validator (New-FixtureRepo $definition)).ExitCode | Should -Be 0
        $invalid = $definition.Replace('File types', 'File\types')
        $result = Invoke-Validator (New-FixtureRepo $invalid)
        $result.Output | Should -Match 'invalid menu group'
        $result.ExitCode | Should -Be 1
    }
}

Describe "Menu coverage report" {
    It "rejects a missing extension, relative command and inconsistent group label" {
        $definition = (New-Definition).Replace('    Tips =', @'
    FileExtensions = @(".log")
    ContextMenu = @(@{
        Extension = ".csv"
        Name = "Inspect"
        Group = "file types"
        Command = (New-ExplorerCommand 'tool.exe $args[0]')
    })
    Tips =
'@)
        $result = Invoke-Validator (New-FixtureRepo $definition)
        $result.ExitCode | Should -Be 1
        $result.Output | Should -Match 'missing from FileExtensions'
        $result.Output | Should -Match 'absolute program path'
        $result.Output | Should -Match 'invalid menu group capitalization'
    }

    It "accepts <Name> before an absolute program path" -ForEach @(
        @{ Name = 'a new output folder'; Prefix = 'Set-Location (New-Item -ItemType Directory -Path out-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop)' }
        @{ Name = 'the folder of the tool'; Prefix = 'Push-Location C:\Tools\tool' }
    ) {
        $command = "$Prefix && PROGRAM `$args[0]"
        $template = (New-Definition).Replace('    Tips =', @'
    FileExtensions = @(".csv")
    ContextMenu = @(@{ Extension = ".csv"; Name = "Inspect"; Command = (New-ExplorerCommand 'COMMAND') })
    Tips =
'@)
        $valid = $template.Replace('COMMAND', $command.Replace('PROGRAM', 'C:\Tools\tool.exe'))
        (Invoke-Validator (New-FixtureRepo $valid)).ExitCode | Should -Be 0
        $relative = $template.Replace('COMMAND', $command.Replace('PROGRAM', 'tool.exe'))
        $result = Invoke-Validator (New-FixtureRepo $relative)
        $result.ExitCode | Should -Be 1
        $result.Output | Should -Match 'absolute program path'
    }

    It "detects normalized collisions across files in the same group" {
        $definition = (New-Definition).Replace('    Tips =', @'
    FileExtensions = @(".csv")
    ContextMenu = @(@{ Extension = ".csv"; Name = "One-two"; Group = "View"; Command = 'tool "%1"' })
    Tips =
'@)
        $root = New-FixtureRepo $definition
        $second = $definition.Replace('fixture','second').Replace('One-two','One two')
        $second | Set-Content "$root/resources/download/other.ps1"
        $result = Invoke-Validator $root
        $result.ExitCode | Should -Be 1
        $result.Output | Should -Match 'registry key collision'
        $second.Replace('View','Identify') | Set-Content "$root/resources/download/other.ps1"
        (Invoke-Validator $root).ExitCode | Should -Be 0
    }

    It "summarizes sources, categories and sample mappings without executing scripts" {
        $definition = (New-Definition).Replace('    Tips =', @'
    FileExtensions = @(".csv", ".log")
    ContextMenu = @(
        foreach ($ext in @(".csv", ".log")) {
            @{ Extension = $ext; Name = "Inspect"; Command = (New-ExplorerCommand 'C:\Tools\tool.exe $args[0]') }
        }
    )
    Tips =
'@)
        $root = New-FixtureRepo $definition
        New-Item -ItemType Directory -Path "$root/setup/utils" | Out-Null
        @'
throw "This file must never be executed"
$SAMPLE_MAP = [ordered]@{ ".csv" = @("$SAMPLES/sample.csv") }
'@ | Set-Content "$root/setup/utils/test-context-menus.ps1"
        $path = Join-Path $root 'coverage report.json'
        & pwsh -NoProfile -File $script:validator -RepoRoot $root -Strict -CoveragePath $path
        $LASTEXITCODE | Should -Be 0
        $report = Get-Content -Raw -LiteralPath $path | ConvertFrom-Json
        $report.Total | Should -Be 1
        $report.BySource[0].Name | Should -Be 'fixture'
        $report.ByCategory[0].Name | Should -Be 'Network'
        $report.ByCategory[0].WithMenu | Should -Be 1
        $report.UnmappedExtensions.Count | Should -Be 1
        $report.UnmappedExtensions[0] | Should -Be '.log'
        $report.Tools[0].Actions[0].SampleMapped | Should -BeTrue
    }
}
