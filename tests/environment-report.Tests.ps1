# Pester tests for the environment report generator in setup/utils/environment-report.ps1.
# The script is dot-sourced (which only defines the functions) and exercised
# with fixture files instead of real sandbox paths.
# Run with: pwsh -Command "Invoke-Pester tests"

BeforeAll {
    . (Join-Path $PSScriptRoot "../setup/utils/environment-report.ps1")

    # Fixture tool metadata in the wrapper format written by New-CreateToolFiles,
    # including HTML that must be escaped and a tool without SourceType (derived
    # from the tools_*.json file name).
    $script:fixtureToolJson = @'
{
  "GeneratedAt": "2026-01-01T10:00:00",
  "SourceScript": "resources/download/http.ps1",
  "Tools": [
    {
      "Name": "capa",
      "Category": "File Analysis\\Malware",
      "Tags": ["malware-analysis", "pe-analysis"],
      "Notes": "Detects capabilities. <script>alert(1)</script> & \"quotes\"",
      "SampleCommands": ["capa.exe suspicious.exe"],
      "SourceType": "release"
    },
    {
      "Name": "regshot",
      "Category": "OS\\Windows\\Registry",
      "Tags": ["registry"],
      "Notes": "Registry compare tool"
    }
  ]
}
'@

    $script:fixtureLog = @'
2026-01-01 10:00:00 - Start Sandbox configuration
2026-01-01 10:01:00 - WARNING: Python installation may have failed after 3 attempts
2026-01-01 10:02:00 - Setup done.
'@

    # Creates a fixture tree with a tools_*.json metadata file and a start_sandbox log.
    function Initialize-ReportFixture {
        param(
            [string]$ToolJson,
            [string]$LogContent
        )
        $root = Join-Path ([System.IO.Path]::GetTempPath()) "dfirws-report-test-$([guid]::NewGuid())"
        $toolsDir = Join-Path $root "downloads/dfirws"
        New-Item -ItemType Directory -Force -Path $toolsDir | Out-Null
        if ($ToolJson) {
            Set-Content -Path (Join-Path $toolsDir "tools_http.json") -Value $ToolJson
        }
        if ($LogContent) {
            Set-Content -Path (Join-Path $root "start_sandbox.log") -Value $LogContent
        }
        return $root
    }

    # Runs New-DfirwsReport against a fixture tree and returns the HTML.
    function Get-ReportHtml {
        param(
            [string]$Root,
            [string]$LogName = "start_sandbox.log",
            [string]$ToolsSub = "downloads/dfirws"
        )
        $output = Join-Path $Root "report.html"
        New-DfirwsReport -ToolsJsonPath (Join-Path $Root $ToolsSub) `
            -LogPath (Join-Path $Root $LogName) `
            -EnrichmentPath (Join-Path $Root "missing") -VenvPath (Join-Path $Root "missing") `
            -InstalledMarkersPath (Join-Path $Root "missing") `
            -OutputPath $output -Environment "Sandbox" -NetworkStatus "Offline" | Out-Null
        return (Get-Content -Path $output -Raw)
    }
}

Describe "New-DfirwsReport" {
    It "writes a self-contained HTML report with the tool inventory" {
        $root = Initialize-ReportFixture -ToolJson $script:fixtureToolJson -LogContent $script:fixtureLog
        $output = Join-Path $root "report.html"
        $result = Get-ReportHtml -Root $root
        $result | Should -BeLike "<!DOCTYPE html>*"
        $result | Should -Match "capa"
        $result | Should -Match "regshot"
        $result | Should -Match "File Analysis"
        $result | Should -Match "Environment: Sandbox"
        $result | Should -Match "Network: Offline"
        Test-Path $output | Should -BeTrue
    }

    It "escapes HTML in tool metadata" {
        $root = Initialize-ReportFixture -ToolJson $script:fixtureToolJson
        $html = Get-ReportHtml -Root $root
        $html | Should -Not -Match "<script>alert"
        $html | Should -Match "&lt;script&gt;"
        $html | Should -Match "&amp;"
    }

    It "derives SourceType from the tools_*.json file name when missing" {
        $root = Initialize-ReportFixture -ToolJson $script:fixtureToolJson
        $html = Get-ReportHtml -Root $root
        $html | Should -Match "release"
        $html | Should -Match ">http<"
    }

    It "summarizes boot warnings and boot duration from the log" {
        $root = Initialize-ReportFixture -ToolJson $script:fixtureToolJson -LogContent $script:fixtureLog
        $html = Get-ReportHtml -Root $root
        $html | Should -Match "1 warning\(s\)"
        $html | Should -Match "Python installation may have failed"
        $html | Should -Match "Boot time: 2m 0s"
    }

    It "reports a clean boot when the log has no warnings" {
        $root = Initialize-ReportFixture -ToolJson $script:fixtureToolJson -LogContent "2026-01-01 10:00:00 - Setup done."
        $html = Get-ReportHtml -Root $root
        $html | Should -Match "No warnings or errors during boot"
    }

    It "survives missing input paths" {
        $root = Initialize-ReportFixture
        $html = Get-ReportHtml -Root $root -LogName "missing.log" -ToolsSub "missing-tools"
        $html | Should -Match "No tool metadata found"
        $html | Should -Match "No enrichment data synced"
        $html | Should -Match "No Python environments found"
        $html | Should -Match "No optional installs recorded yet"
    }

    It "deduplicates tools delivered via multiple channels" {
        $root = Initialize-ReportFixture
        $toolsDir = Join-Path $root "downloads/dfirws"
        Set-Content -Path (Join-Path $toolsDir "tools_release.json") -Value '{ "Tools": [{ "Name": "yara", "Category": "File Analysis", "Notes": "from release" }] }'
        Set-Content -Path (Join-Path $toolsDir "tools_git.json") -Value '{ "Tools": [{ "Name": "yara", "Category": "File Analysis", "Notes": "from git" }] }'
        $html = Get-ReportHtml -Root $root -LogName "missing.log"
        ($html | Select-String -Pattern "<td>yara</td>" -AllMatches).Matches.Count | Should -Be 1
    }

    It "shows the same tool data as findtool and searches in it" {
        $root = Initialize-ReportFixture -ToolJson '{ "Tools": [{ "Name": "viewer", "Category": "Network", "Notes": "Shows captures.",
            "Tips": "Start with statistics.", "SampleCommands": ["viewer a.pcap", "viewer -s a.pcap"], "FileExtensions": [".pcap"],
            "InstallVerifyCommand": "dfirws-install.ps1 -Viewer",
            "ContextMenu": [{ "Name": "viewer (open)", "Extension": ".pcap" }, { "Name": "viewer (open)", "Extension": "*" }] },
            { "Name": "left-out", "Category": "Network", "Notes": "Not in this profile." }] }'
        $arguments = @{
            ToolsJsonPath = Join-Path $root "downloads/dfirws"; LogPath = Join-Path $root "missing"; EnrichmentPath = Join-Path $root "missing"
            VenvPath = Join-Path $root "missing"; InstalledMarkersPath = Join-Path $root "markers"; OutputPath = Join-Path $root "report.html"
            ExcludedTools = "left-out"; InstallSwitches = "Viewer", "Other"
        }
        $html = Get-Content (New-DfirwsReport @arguments) -Raw
        $html | Should -Match "Start with statistics"
        $html | Should -Match "viewer -s a.pcap"
        $html | Should -Match "viewer \(open\): .*\.pcap"
        $html | Should -Match 'data-search="[^"]*\.pcap'
        $html | Should -Match "Available to install \(2\)"
        $html | Should -Match ">not installed<"
        $html | Should -Not -Match "left-out"
        New-Item -ItemType Directory -Force -Path $arguments.InstalledMarkersPath | Out-Null
        Set-Content -Path (Join-Path $arguments.InstalledMarkersPath "installed-viewer.txt") -Value ""
        $html = Get-Content (New-DfirwsReport @arguments) -Raw
        $html | Should -Match ">installed<"
        $html | Should -Match "Available to install \(1\)"
    }

    It "lists enrichment data, Python environments and optional installs as chips" {
        $root = Initialize-ReportFixture
        New-Item -ItemType Directory -Force -Path (Join-Path $root "enrichment/maxmind") | Out-Null
        New-Item -ItemType Directory -Force -Path (Join-Path $root "venv/default") | Out-Null
        New-Item -ItemType Directory -Force -Path (Join-Path $root "markers") | Out-Null
        Set-Content -Path (Join-Path $root "markers/installed-ghidra.txt") -Value ""
        $output = Join-Path $root "report.html"
        New-DfirwsReport -ToolsJsonPath (Join-Path $root "downloads/dfirws") `
            -LogPath (Join-Path $root "missing.log") `
            -EnrichmentPath (Join-Path $root "enrichment") -VenvPath (Join-Path $root "venv") `
            -InstalledMarkersPath (Join-Path $root "markers") `
            -OutputPath $output -Environment "Sandbox" -NetworkStatus "Offline" | Out-Null
        $html = Get-Content -Path $output -Raw
        $html | Should -Match '<span class="chip">maxmind</span>'
        $html | Should -Match '<span class="chip">default</span>'
        $html | Should -Match '<span class="chip">ghidra</span>'
        $html | Should -Not -Match '\[string\]'
    }
}
