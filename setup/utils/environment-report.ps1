# First-boot environment report for dfirws sandboxes and VMs.
# Collects the installed tool inventory (downloads\dfirws\tools_*.json), boot
# warnings from the start_sandbox log, enrichment data, optional installs and
# Python environments, then writes a single self-contained HTML file to the
# Desktop and opens it in Edge. The HTML has no external dependencies so it
# also works in the offline analysis sandbox.
#
# Dot-sourcing only defines the functions (used by Pester tests); the report
# is generated when the script is executed directly.

. (Join-Path $PSScriptRoot "findtool.ps1")

function ConvertTo-EscapedHtml {
    param (
        [AllowEmptyString()]
        [string]$Text
    )
    return [System.Net.WebUtility]::HtmlEncode($Text)
}

function Get-NetworkStatus {
    $profiles = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue)
    if ($profiles.Count -eq 0) {
        return "Offline"
    }
    $online = @($profiles | Where-Object { $_.IPv4Connectivity -eq "Internet" -or $_.IPv6Connectivity -eq "Internet" })
    if ($online.Count -gt 0) {
        return "Online"
    }
    return "No internet connectivity"
}

function Format-BootDuration {
    param (
        $Start,
        $End
    )
    if ($null -eq $Start -or $null -eq $End) {
        return ""
    }
    $span = $End - $Start
    if ($span.TotalMinutes -ge 1) {
        return ("{0}m {1}s" -f [int][math]::Floor($span.TotalMinutes), $span.Seconds)
    }
    return ("{0}s" -f $span.Seconds)
}

function ConvertTo-ChipList {
    # Renders a list of strings as HTML chips, or a fallback text when empty.
    param (
        [AllowEmptyCollection()]
        [object[]]$Items,
        [string]$EmptyText
    )
    if ($Items.Count -eq 0) {
        return "    <p>$EmptyText</p>"
    }
    return ($Items | ForEach-Object { "<span class=`"chip`">$(ConvertTo-EscapedHtml ([string]$_))</span>" }) -join "`n"
}

function Get-EnvironmentReportData {
    # Gathers everything shown in the report from paths that exist inside the
    # sandbox and the VM. All paths are parameters so tests can use fixtures.
    param (
        [string]$ToolsJsonPath,
        [string]$LogPath,
        [string]$EnrichmentPath,
        [string]$VenvPath,
        [string]$InstalledMarkersPath,
        [string]$Environment,
        [string]$NetworkStatus,
        [AllowEmptyCollection()] [string[]]$ExcludedTools = @(),
        [AllowEmptyCollection()] [string[]]$InstallSwitches = @()
    )

    # Same metadata as findtool. A tool can be delivered via two channels (release
    # binary and git clone), so list each tool once.
    $entries = @(if (Test-Path -Path $ToolsJsonPath) {
        Get-DfirwsToolEntry -ToolsJsonPath $ToolsJsonPath | Where-Object { $_.Name -and $_.Name -notin $ExcludedTools }
    })
    $installs = @(if ($InstallSwitches.Count) {
        Get-DfirwsInstallList -Switches $InstallSwitches -Tools $entries -MarkerPath $InstalledMarkersPath
    })
    $tools = @($entries | Sort-Object -Property Name -Unique | ForEach-Object {
        $record = ConvertTo-DfirwsToolRecord -Tool $_
        if ($_.CategoryPath) { $record.Category = $_.CategoryPath }
        if (!$record.Category) { $record.Category = "Uncategorized" }
        $record.Menus = @($_.ContextMenu | Where-Object { $_ } | Group-Object Name | ForEach-Object {
            $targets = $_.Group.Extension | Sort-Object -Unique | ForEach-Object { if ($_ -eq "*") { "all files" } elseif ($_ -eq "directory") { "folders" } else { $_ } }
            "$($_.Name): $($targets -join ' ')"
        })
        $switch = if ($record.Install -match "dfirws-install(?:\.ps1)?\s+(-\w+)") { $Matches[1] } else { "" }
        $record.InstallState = if (!$switch) { "" }
            elseif ($installs | Where-Object { $_.Switch -eq $switch -and $_.Installed }) { "installed" }
            else { "not installed" }
        [PSCustomObject]$record
    })

    $warnings = @()
    $bootStart = $null
    $bootEnd = $null
    if (Test-Path -Path $LogPath) {
        foreach ($line in (Get-Content -Path $LogPath -ErrorAction SilentlyContinue)) {
            if ($line -match "^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) - ") {
                try {
                    $timestamp = [datetime]::ParseExact($Matches[1], "yyyy-MM-dd HH:mm:ss", $null)
                    if ($null -eq $bootStart) {
                        $bootStart = $timestamp
                    }
                    $bootEnd = $timestamp
                } catch {
                    $timestamp = $null
                }
            }
            if ($line -match "WARNING:|ERROR:") {
                $warnings += $line
            }
        }
    }

    $enrichment = @()
    if (Test-Path -Path $EnrichmentPath) {
        $enrichment = @(Get-ChildItem -Path $EnrichmentPath -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
    }

    $venvs = @()
    if (Test-Path -Path $VenvPath) {
        $venvs = @(Get-ChildItem -Path $VenvPath -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
    }

    $optionalInstalls = @()
    if (Test-Path -Path $InstalledMarkersPath) {
        $optionalInstalls = @(Get-ChildItem -Path $InstalledMarkersPath -Filter "installed-*.txt" -File -ErrorAction SilentlyContinue | ForEach-Object { $_.BaseName -replace "^installed-", "" })
    }

    return [PSCustomObject]@{
        GeneratedAt      = Get-Date
        Environment      = $Environment
        NetworkStatus    = $NetworkStatus
        Tools            = $tools
        Warnings         = $warnings
        BootStart        = $bootStart
        BootEnd          = $bootEnd
        Enrichment       = $enrichment
        Venvs            = $venvs
        OptionalInstalls = $optionalInstalls
        Installs         = $installs
    }
}

function ConvertTo-ToolDescription {
    # The description cell of a tool: what it does and an example, with the rest of
    # the metadata folded.
    param ([Parameter(Mandatory = $true)] $Tool)
    $html = ConvertTo-EscapedHtml $Tool.Notes
    if ($Tool.InstallState) {
        $class = if ($Tool.InstallState -eq "installed") { "ok" } else { "warn" }
        $html += " <span class=`"badge $class`">$($Tool.InstallState)</span> <code>$(ConvertTo-EscapedHtml $Tool.Install)</code>"
    }
    if ($Tool.SampleCommands.Count) {
        $html += "<br><code>$(ConvertTo-EscapedHtml $Tool.SampleCommands[0])</code>"
    }
    $details = @()
    if ($Tool.Tips) { $details += "<p><b>Tips:</b> $(ConvertTo-EscapedHtml $Tool.Tips)</p>" }
    if ($Tool.Usage -and $Tool.Usage -ne "N/A") { $details += "<p><b>Usage:</b> $(ConvertTo-EscapedHtml $Tool.Usage)</p>" }
    foreach ($command in ($Tool.SampleCommands | Select-Object -Skip 1)) { $details += "<p><code>$(ConvertTo-EscapedHtml $command)</code></p>" }
    if ($Tool.FileExtensions.Count) { $details += "<p><b>Files:</b> $(ConvertTo-EscapedHtml ($Tool.FileExtensions -join ' '))</p>" }
    if ($Tool.Menus.Count) { $details += "<p><b>Right-click:</b> $(ConvertTo-EscapedHtml ($Tool.Menus -join '; '))</p>" }
    if ($Tool.Tags.Count) { $details += "<p><b>Tags:</b> $(ConvertTo-EscapedHtml ($Tool.Tags -join ', '))</p>" }
    if ($Tool.Homepage) { $details += "<p><b>Homepage:</b> $(ConvertTo-EscapedHtml $Tool.Homepage)</p>" }
    if ($details.Count) { $html += "<details><summary>More</summary>$($details -join '')</details>" }
    $html
}

function New-DfirwsReport {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '')]
    param (
        [string]$ToolsJsonPath = "C:\downloads\dfirws",
        [string]$LogPath = "C:\tmp\start_sandbox.log",
        [string]$EnrichmentPath = "C:\enrichment",
        [string]$VenvPath = "C:\venv",
        [string]$InstalledMarkersPath = "${env:ProgramFiles}\dfirws",
        [string]$OutputPath = "",
        [string]$Environment = "Sandbox",
        [string]$NetworkStatus = "Unknown",
        [AllowEmptyCollection()] [string[]]$ExcludedTools = @(),
        [AllowEmptyCollection()] [string[]]$InstallSwitches = @()
    )

    if (-not $OutputPath) {
        $OutputPath = Join-Path ([Environment]::GetFolderPath("Desktop")) "dfirws-report.html"
    }

    $data = Get-EnvironmentReportData -ToolsJsonPath $ToolsJsonPath -LogPath $LogPath `
        -EnrichmentPath $EnrichmentPath -VenvPath $VenvPath `
        -InstalledMarkersPath $InstalledMarkersPath -Environment $Environment -NetworkStatus $NetworkStatus `
        -ExcludedTools $ExcludedTools -InstallSwitches $InstallSwitches

    $categoryCounts = @($data.Tools | Group-Object -Property { ($_.Category -split "\\")[0] } | Sort-Object -Property Count -Descending)

    $metaParts = @("Generated $(ConvertTo-EscapedHtml ([string]$data.GeneratedAt))")
    $metaParts += "Environment: $(ConvertTo-EscapedHtml $data.Environment)"
    $metaParts += "Network: $(ConvertTo-EscapedHtml $data.NetworkStatus)"
    $bootDuration = Format-BootDuration -Start $data.BootStart -End $data.BootEnd
    if ($bootDuration) {
        $metaParts += "Boot time: $(ConvertTo-EscapedHtml $bootDuration)"
    }

    # Boot health
    if ($data.Warnings.Count -gt 0) {
        $warningItems = ($data.Warnings | ForEach-Object { "<li>$(ConvertTo-EscapedHtml $_)</li>" }) -join "`n"
        $bootHealth = @"
<section id="boot-health">
    <h2>Boot health <span class="badge warn">$($data.Warnings.Count) warning(s)</span></h2>
    <p>Review these before starting work. The full log is in <code>C:\tmp\start_sandbox.log</code>.</p>
    <ul>
$warningItems
    </ul>
</section>
"@
    } else {
        $bootHealth = @"
<section id="boot-health">
    <h2>Boot health <span class="badge ok">clean</span></h2>
    <p>No warnings or errors during boot.</p>
</section>
"@
    }

    # Category summary cards; clicking one filters the table below.
    $cards = foreach ($group in $categoryCounts) {
        $category = ConvertTo-EscapedHtml $group.Name
        "        <button type=`"button`" class=`"category-card`" data-cat=`"$category`">$category <b>$($group.Count)</b></button>"
    }
    if ($categoryCounts.Count -eq 0) {
        $cards = @("        <p>No tool metadata found (expected tools_*.json files in the downloads\dfirws folder).</p>")
    }

    $rows = foreach ($tool in $data.Tools) {
        $searchText = (@($tool.Name, $tool.Category, $tool.Tags, $tool.Notes, $tool.Tips, $tool.Usage, $tool.SampleCommands,
                $tool.FileExtensions, $tool.Menus) | ForEach-Object { $_ }) -join " "
        $searchText = $searchText.ToLowerInvariant()
        $description = ConvertTo-ToolDescription -Tool $tool
        "          <tr data-search=`"$(ConvertTo-EscapedHtml $searchText)`"><td>$(ConvertTo-EscapedHtml $tool.Name)</td><td>$(ConvertTo-EscapedHtml $tool.Category)</td><td>$(ConvertTo-EscapedHtml $tool.Source)</td><td>$description</td></tr>"
    }

    $enrichmentHtml = ConvertTo-ChipList -Items $data.Enrichment -EmptyText "No enrichment data synced."
    $venvsHtml = ConvertTo-ChipList -Items $data.Venvs -EmptyText "No Python environments found."
    $installsHtml = ConvertTo-ChipList -Items $data.OptionalInstalls -EmptyText "No optional installs recorded yet (see dfirws-install.ps1)."
    $available = @($data.Installs | Where-Object { !$_.Installed })
    if ($available.Count) {
        $items = $available | ForEach-Object { "<li><code>dfirws-install.ps1 $(ConvertTo-EscapedHtml $_.Switch)</code> $(ConvertTo-EscapedHtml $_.Description)</li>" }
        $installsHtml += "`n<details><summary>Available to install ($($available.Count))</summary><ul>`n$($items -join "`n")`n</ul></details>"
    }

    $html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>dfirws environment report</title>
<style>
:root { color-scheme: light dark; }
* { box-sizing: border-box; }
body { font-family: 'Segoe UI', sans-serif; margin: 0; padding: 2rem; background: #f5f5f7; color: #1d1d1f; }
h1 { margin: 0 0 0.25rem 0; font-size: 1.6rem; }
h2 { font-size: 1.15rem; margin: 1.5rem 0 0.5rem 0; }
.meta { color: #6e6e73; margin: 0 0 1rem 0; }
section { background: #ffffff; border: 1px solid #d2d2d7; border-radius: 10px; padding: 1rem 1.25rem; margin-bottom: 1rem; }
.badge { font-size: 0.8rem; border-radius: 999px; padding: 0.1rem 0.6rem; vertical-align: middle; }
.badge.ok { background: #d8f5d8; color: #1d6b1d; }
.badge.warn { background: #fdeacd; color: #8a5a00; }
.badge.info { background: #e3ecfd; color: #1d4e89; }
#tool-search { width: 100%; padding: 0.5rem 0.75rem; font-size: 1rem; margin: 0.5rem 0; border: 1px solid #d2d2d7; border-radius: 8px; }
#category-cards { display: flex; flex-wrap: wrap; gap: 0.4rem; margin-bottom: 0.75rem; }
.category-card { border: 1px solid #d2d2d7; background: transparent; color: inherit; border-radius: 999px; padding: 0.25rem 0.75rem; cursor: pointer; font-size: 0.9rem; }
.category-card b { margin-left: 0.25rem; }
table { width: 100%; border-collapse: collapse; font-size: 0.92rem; }
th, td { text-align: left; padding: 0.4rem 0.5rem; border-bottom: 1px solid #d2d2d7; vertical-align: top; }
th { position: sticky; top: 0; background: #ffffff; }
code { background: rgba(127,127,127,0.15); border-radius: 4px; padding: 0.05rem 0.3rem; font-size: 0.85em; word-break: break-all; }
.chip { display: inline-block; border: 1px solid #d2d2d7; border-radius: 999px; padding: 0.15rem 0.7rem; margin: 0.15rem; font-size: 0.9rem; }
details { margin-top: 0.25rem; }
details p { margin: 0.25rem 0; }
summary { cursor: pointer; color: #6e6e73; }
ul { margin: 0.25rem 0; padding-left: 1.25rem; }
li { margin: 0.2rem 0; font-size: 0.92rem; }
@media (prefers-color-scheme: dark) {
    body { background: #1c1c1e; color: #f2f2f2; }
    section { background: #2c2c2e; border-color: #3a3a3c; }
    .meta, summary { color: #a1a1a6; }
    .badge.ok { background: #1d3a1d; color: #8ef08e; }
    .badge.warn { background: #4a3300; color: #ffd479; }
    .badge.info { background: #1d2f4a; color: #9ec3f5; }
    .category-card, #tool-search { border-color: #3a3a3c; color: inherit; }
    th, td { border-bottom-color: #3a3a3c; }
    th { background: #2c2c2e; }
    .chip { border-color: #3a3a3c; }
}
</style>
</head>
<body>
<header>
    <h1>dfirws environment report</h1>
    <p class="meta">$(ConvertTo-EscapedHtml ($metaParts -join " | "))</p>
    <p class="meta"><span class="badge info">dfirws</span> <span class="badge info">$(ConvertTo-EscapedHtml $data.Environment)</span> <span class="badge info">$(ConvertTo-EscapedHtml $data.NetworkStatus)</span></p>
</header>
$bootHealth
<section id="inventory">
    <h2>Tool inventory <span class="badge info">$($data.Tools.Count) tools</span></h2>
    <input id="tool-search" type="search" placeholder="Filter tools by name, category, tag, description or file type..." autofocus>
    <div id="category-cards">
$cards
    </div>
    <table id="tool-table">
        <thead>
            <tr><th>Tool</th><th>Category</th><th>Source</th><th>Description</th></tr>
        </thead>
        <tbody>
$rows
        </tbody>
    </table>
</section>
<section id="enrichment">
    <h2>Enrichment data <span class="badge info">$($data.Enrichment.Count)</span></h2>
$enrichmentHtml
</section>
<section id="optional-installs">
    <h2>Optional installs <span class="badge info">$($data.OptionalInstalls.Count)</span></h2>
$installsHtml
</section>
<section id="venvs">
    <h2>Python environments <span class="badge info">$($data.Venvs.Count)</span></h2>
$venvsHtml
</section>
<section id="how-dfirws-works">
    <h2>How dfirws works</h2>
    <ul>
        <li>Tool folders on the Desktop mirror the wiki categories; the <code>dfirws docs</code> shortcut opens the local documentation site.</li>
        <li><code>C:\Tools</code>, <code>C:\git</code>, <code>C:\venv</code>, <code>C:\enrichment</code> and <code>C:\downloads</code> are read-only; save case output to <code>Desktop\readwrite</code>.</li>
        <li>Tools that need extra setup are installed on demand with <code>dfirws-install.ps1</code> (in <code>Documents\tools\utils</code>).</li>
        <li>This report can be regenerated with <code>environment-report.ps1</code> in the same folder.</li>
    </ul>
</section>
<script>
(function () {
    var input = document.getElementById('tool-search');
    var rows = Array.prototype.slice.call(document.querySelectorAll('#tool-table tbody tr'));
    function applyFilter(value) {
        var query = value.toLowerCase();
        rows.forEach(function (row) {
            row.style.display = row.getAttribute('data-search').indexOf(query) !== -1 ? '' : 'none';
        });
    }
    input.addEventListener('input', function () { applyFilter(input.value); });
    Array.prototype.slice.call(document.querySelectorAll('.category-card')).forEach(function (card) {
        card.addEventListener('click', function () {
            input.value = card.getAttribute('data-cat');
            applyFilter(input.value);
        });
    });
})();
</script>
</body>
</html>
"@

    [System.IO.File]::WriteAllText($OutputPath, $html, (New-Object System.Text.UTF8Encoding($false)))
    return $OutputPath
}

# Only generate the report when the script is executed directly; dot-sourcing
# (Pester tests) should only define the functions above.
if ($MyInvocation.InvocationName -ne ".") {
    $reportEnvironment = "Sandbox"
    if ($env:USERNAME -ne "WDAGUtilityAccount") {
        $reportEnvironment = "VM"
    }

    try {
        # Tools that the profile leaves out are in the metadata, but not in the sandbox.
        $DFIRWS_EXCLUDE_TOOLS = @()
        if (Test-Path -Path "C:\Tools\dfirws-profile.ps1") { . "C:\Tools\dfirws-profile.ps1" }
        $installSwitches = @((Get-Command (Join-Path $PSScriptRoot "dfirws-install.ps1")).Parameters.Values |
            Where-Object { $_.SwitchParameter -and $_.Name -ne "List" -and $_.Name -notin [System.Management.Automation.PSCmdlet]::CommonParameters } |
            ForEach-Object Name)
        $reportPath = New-DfirwsReport -Environment $reportEnvironment -NetworkStatus (Get-NetworkStatus) `
            -ExcludedTools @($DFIRWS_EXCLUDE_TOOLS) -InstallSwitches $installSwitches
        Write-Output "Environment report written to $reportPath"
        if (Test-Path -Path "C:\tmp") {
            New-Item -ItemType File -Path "C:\tmp" -Name "report_done.txt" -Force | Out-Null
        }
        # Skip auto-open in verify mode (C:\log\log.txt present) since that
        # boot runs unattended.
        if (-not (Test-Path -Path "C:\log\log.txt")) {
            $edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "${env:ProgramFiles}\Microsoft\Edge\Application\msedge.exe") |
                Where-Object { Test-Path $_ } | Select-Object -First 1
            if ($edge) {
                Start-Process -FilePath $edge -ArgumentList ([System.Uri]::new($reportPath).AbsoluteUri)
            }
        }
    } catch {
        Write-Output "WARNING: Environment report generation failed: $_"
    }
}
