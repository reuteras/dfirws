# Pester tests for setup/utils/findtool.ps1 (findtool and dfirws-install.ps1 -List).
# The script is dot-sourced (which only defines the functions) and exercised
# with fixture files instead of real sandbox paths.
# Run with: pwsh -Command "Invoke-Pester tests"

BeforeAll {
    . (Join-Path $PSScriptRoot "../setup/utils/findtool.ps1")

    $script:fixtureDir = Join-Path $TestDrive "dfirws"
    New-Item -ItemType Directory -Path $script:fixtureDir -Force | Out-Null

    # Wrapper format written by New-CreateToolFiles.
    @'
{
  "GeneratedAt": "2026-01-01T10:00:00",
  "SourceScript": "resources/download/release.ps1",
  "Tools": [
    {
      "Name": "hayabusa",
      "Category": "Files and apps\\Log",
      "Tags": ["sigma", "event-logs"],
      "Notes": "Timeline generator for Windows event logs. Second sentence.",
      "SampleCommands": ["hayabusa.exe csv-timeline -d logs -o out.csv"],
      "FileExtensions": [".evtx"],
      "ContextMenu": [ { "Extension": ".evtx", "Name": "hayabusa", "Command": "x" } ],
      "SourceType": "release"
    },
    {
      "Name": "capa",
      "Category": "File Analysis",
      "Tags": ["malware-analysis"],
      "Notes": "Finds capabilities in executables, for example event log tampering."
    }
  ]
}
'@ | Set-Content -Path (Join-Path $script:fixtureDir "tools_release.json")

    @'
{
  "Tools": [
    {
      "Name": "Wireshark",
      "Category": "Network",
      "Tags": ["pcap"],
      "Notes": "Network protocol analyzer.",
      "InstallVerifyCommand": "dfirws-install.ps1 -Wireshark",
      "Usage": "dfirws-install.ps1 -Wireshark",
      "FileExtensions": [".pcap", ".pcapng"],
      "ContextMenu": [ { "Extension": ".pcap", "Name": "Wireshark", "Command": "x", "RequiresInstall": "Wireshark" } ]
    },
    {
      "Name": "Wireshark Manuf",
      "Category": "Enrichment\\Network",
      "Notes": "OUI file.",
      "InstallVerifyCommand": "dfirws-install.ps1 -Wireshark"
    },
    {
      "Name": "OSFMount",
      "Category": "Files and apps",
      "Notes": "Mounts disk images.",
      "InstallVerifyCommand": "",
      "Usage": "dfirws-install.ps1 -OSFMount"
    },
    {
      "Name": "Visual Studio Build Tools",
      "Category": "Programming",
      "Notes": "MSVC compilers."
    }
  ]
}
'@ | Set-Content -Path (Join-Path $script:fixtureDir "tools_http.json")

    Set-Content -Path (Join-Path $script:fixtureDir "tools_broken.json") -Value "{ not json"

    $script:tools = Get-DfirwsToolEntry -ToolsJsonPath $script:fixtureDir
}

Describe "Get-DfirwsToolEntry" {
    It "Reads all tools and skips broken files" {
        $script:tools.Count | Should -Be 6
    }

    It "Derives SourceType from the file name when it is missing" {
        ($script:tools | Where-Object Name -eq "Wireshark").SourceType | Should -Be "http"
        ($script:tools | Where-Object Name -eq "capa").SourceType | Should -Be "release"
    }

    It "Returns nothing for a missing directory" {
        @(Get-DfirwsToolEntry -ToolsJsonPath (Join-Path $TestDrive "missing")).Count | Should -Be 0
    }
}

Describe "Find-DfirwsTool" {
    It "Puts a match in the tags or category before one in the notes" {
        $result = Find-DfirwsTool -Tools $script:tools -Keyword "event"
        $result.Name | Should -Be @("hayabusa", "capa")
    }

    It "Matches every word in any order, with hyphens and plurals ignored" {
        (Find-DfirwsTool -Tools $script:tools -Keyword "generator logs sigma").Name | Should -Be "hayabusa"
        @(Find-DfirwsTool -Tools $script:tools -Keyword "sigma wireshark").Count | Should -Be 0
    }

    It "Adds synonyms after direct matches" {
        (Find-DfirwsTool -Tools $script:tools -Keyword "eventlog").Name | Should -Contain "hayabusa"
        $example = @(
            [pscustomobject]@{ Name = "a"; Notes = "Reads credential stores." }
            [pscustomobject]@{ Name = "b"; Notes = "Reads password stores." }
        )
        (Find-DfirwsTool -Tools $example -Keyword "password").Name | Should -Be @("b", "a")
    }

    It "Matches short words as whole words" {
        $example = @(
            [pscustomobject]@{ Name = "jsdom"; Notes = "" }
            [pscustomobject]@{ Name = "other"; Notes = "Reads JSON and the BIOS." }
        )
        (Find-DfirwsTool -Tools $example -Keyword "js").Name | Should -Be "jsdom"
        @(Find-DfirwsTool -Tools $example -Keyword "ios").Count | Should -Be 0
    }

    It "Puts a name match first" {
        $result = Find-DfirwsTool -Tools $script:tools -Keyword "wireshark"
        $result[0].Name | Should -Be "Wireshark"
        @($result).Count | Should -Be 2
    }

    It "Filters on tag" {
        $result = Find-DfirwsTool -Tools $script:tools -Tag "SIGMA"
        @($result).Count | Should -Be 1
        $result[0].Name | Should -Be "hayabusa"
    }

    It "Filters on extension with or without the dot" {
        (Find-DfirwsTool -Tools $script:tools -Extension "evtx")[0].Name | Should -Be "hayabusa"
        (Find-DfirwsTool -Tools $script:tools -Extension ".PCAPNG")[0].Name | Should -Be "Wireshark"
        (Find-DfirwsTool -Tools $script:tools -Extension "*.pcapng")[0].Name | Should -Be "Wireshark"
        (Find-DfirwsTool -Tools $script:tools -Keyword "*.pcapng")[0].Name | Should -Be "Wireshark"
    }

    It "Returns an empty result when nothing matches" {
        @(Find-DfirwsTool -Tools $script:tools -Keyword "no-such-tool").Count | Should -Be 0
    }
}

Describe "Format-DfirwsTool" {
    It "Shows the first sentence, the sample command and the right-click extensions" {
        $lines = Format-DfirwsTool -Tool ($script:tools | Where-Object Name -eq "hayabusa")
        $lines[0] | Should -Be "hayabusa  [Files and apps\Log]  (release)"
        $lines | Should -Contain "  Timeline generator for Windows event logs."
        $lines | Should -Contain "  Run:     hayabusa.exe csv-timeline -d logs -o out.csv"
        $lines | Should -Contain "  Right-click: .evtx"
    }

    It "Shows the install command once and the full notes with -Detailed" {
        $lines = Format-DfirwsTool -Tool ($script:tools | Where-Object Name -eq "Wireshark") -Detailed
        $lines | Should -Contain "  Install: dfirws-install.ps1 -Wireshark"
        @($lines | Where-Object { $_ -like "  Usage:*" }).Count | Should -Be 0
        $lines | Should -Contain "  Tags:    pcap"
        $lines | Should -Contain "  Files:   .pcap .pcapng"
    }
}

Describe "Get-DfirwsInstallList" {
    BeforeAll {
        $script:markerDir = Join-Path $TestDrive "markers"
        New-Item -ItemType Directory -Path $script:markerDir -Force | Out-Null
        New-Item -ItemType File -Path (Join-Path $script:markerDir "installed-wireshark.txt") | Out-Null
        New-Item -ItemType File -Path (Join-Path $script:markerDir "installed-vsbuildtools.txt") | Out-Null
        $script:list = @(Get-DfirwsInstallList -Switches @("Wireshark", "OSFMount", "VisualStudioBuildTools", "Kanvas") -Tools $script:tools -MarkerPath $script:markerDir)
    }

    It "Returns one sorted entry per switch" {
        $script:list.Switch | Should -Be @("-Kanvas", "-OSFMount", "-VisualStudioBuildTools", "-Wireshark")
    }

    It "Prefers the tool with the same name as the switch" {
        ($script:list | Where-Object Switch -eq "-Wireshark").Description | Should -Be "Network protocol analyzer."
    }

    It "Falls back to Usage and to the tool name without spaces" {
        ($script:list | Where-Object Switch -eq "-OSFMount").Description | Should -Be "Mounts disk images."
        ($script:list | Where-Object Switch -eq "-VisualStudioBuildTools").Description | Should -Be "MSVC compilers."
    }

    It "Leaves the description empty for switches without metadata" {
        ($script:list | Where-Object Switch -eq "-Kanvas").Description | Should -Be ""
    }

    It "Reports installed tools from the marker files" {
        ($script:list | Where-Object Switch -eq "-Wireshark").Installed | Should -BeTrue
        ($script:list | Where-Object Switch -eq "-VisualStudioBuildTools").Installed | Should -BeTrue
        ($script:list | Where-Object Switch -eq "-OSFMount").Installed | Should -BeFalse
    }
}

Describe 'findtool evidence path' {
    It 'finds actions for a literal file path and keeps metadata directory searches working' {
        $file = Join-Path $TestDrive "Analyst's System [1].EVTX"
        Set-Content -LiteralPath $file 'fixture'
        $scriptPath = Join-Path $PSScriptRoot '../setup/utils/findtool.ps1'
        $lines = & $scriptPath -Path $file -ToolsJsonPath $script:fixtureDir
        $lines | Should -Contain '  Action: hayabusa (included in profile)'
        $legacy = & $scriptPath -Path $script:fixtureDir -Extension evtx
        ($legacy -join ' ') | Should -Match 'hayabusa'
    }

    It 'lists the actions for an extension, also when it is the search word' {
        $scriptPath = Join-Path $PSScriptRoot '../setup/utils/findtool.ps1'
        foreach ($word in 'evtx', '.evtx', '*.evtx') {
            & $scriptPath $word -ToolsJsonPath $script:fixtureDir | Should -Contain '  Action: hayabusa (included in profile)'
        }
        $result = & $scriptPath -Extension '*.evtx' -ToolsJsonPath $script:fixtureDir -Json | ConvertFrom-Json
        ($result.Tools | Where-Object Name -eq 'hayabusa').Actions[0].Extension | Should -Be '.evtx'
        & $scriptPath -Extension plist -ToolsJsonPath $script:fixtureDir | Should -Contain '  Action: Display as JSON (included in profile)'
        (& $scriptPath timeline -ToolsJsonPath $script:fixtureDir) -match 'Action:' | Should -BeNullOrEmpty
    }

    It 'uses the content of a renamed file' {
        $file = Join-Path $TestDrive 'notes.txt'
        [IO.File]::WriteAllText($file, "ElfFile$([char]0)")
        $lines = & (Join-Path $PSScriptRoot '../setup/utils/findtool.ps1') -Path $file -ToolsJsonPath $script:fixtureDir
        $lines | Should -Contain "WARNING: The content is 'Windows event log (EVTX)', but the extension is .txt."
        $lines | Should -Contain '  Action: hayabusa (included in profile)'
    }

    It 'returns JSON with the query, the file and the tools' {
        $file = Join-Path $TestDrive 'System.evtx'
        [IO.File]::WriteAllText($file, "ElfFile$([char]0)")
        $scriptPath = Join-Path $PSScriptRoot '../setup/utils/findtool.ps1'
        $result = & $scriptPath -Path $file -ToolsJsonPath $script:fixtureDir -Json | ConvertFrom-Json
        $result.File.Category | Should -Be 'EventLog'
        $result.Tools[0].Name | Should -Be 'hayabusa'
        $result.Tools[0].Actions[0].Extension | Should -Be '.evtx'
        $none = & $scriptPath no such tool -ToolsJsonPath $script:fixtureDir -Json | ConvertFrom-Json
        $none.Query.Keyword | Should -Be 'no such tool'
        @($none.Tools).Count | Should -Be 0
    }

    It 'lists the actions in right-click.reg' {
        $menus = (Get-DfirwsMenuTool).ContextMenu
        ($menus | Where-Object Extension -eq '.plist').Name | Should -Be 'Display as JSON'
        ($menus | Where-Object Name -like 'Triage folder*').Group | Should -Be 'Inventory'
    }
}
