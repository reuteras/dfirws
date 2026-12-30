# Host-side checks. Keep individual failures independent so one bad source
# does not hide the rest of the report.
function New-VerificationResult {
    param([string]$Check, [ValidateSet('Passed','Failed','Warning','Skipped')]$Status, [string]$Detail)
    [pscustomobject]@{ Check = $Check; Status = $Status; Detail = $Detail }
}

function Test-ScriptSyntax {
    param([System.IO.FileInfo[]]$Files)
    foreach ($file in $Files) {
        $parseErrors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$parseErrors)
        foreach ($issue in $parseErrors) {
            "$($file.FullName):$($issue.Extent.StartLineNumber) $($issue.Message)"
        }
    }
}

function ConvertTo-RegKeyBlocks {
    # One string per registry key (header and its values), sorted ordinally.
    param([AllowEmptyCollection()][string[]]$Lines)
    $blocks = [System.Collections.Generic.List[string]]::new()
    $current = $null
    foreach ($line in @($Lines) -notmatch '^(;|$)') {
        if ($line.StartsWith('[')) {
            if ($null -ne $current) { $blocks.Add($current) }
            $current = $line
        } elseif ($null -ne $current) {
            $current += "`n$line"
        } else {
            $blocks.Add($line)
        }
    }
    if ($null -ne $current) { $blocks.Add($current) }
    $blocks.Sort([System.StringComparer]::Ordinal)
    return $blocks -join "`n`n"
}

function Test-GeneratedFiles {
    param([string]$Directory, [string[]]$ExcludedTools)
    $ErrorActionPreference = 'Stop'
    $files = Get-ChildItem -LiteralPath $Directory -File
    $sources = @($files | ForEach-Object {
        if ($_.Name -match '^(?:tools|verify|install|dfirws_folder|right_click)_(.+)\.(?:ps1|json|reg)$') { $Matches[1] }
    } | Sort-Object -Unique)
    if (!$sources) { throw "No generated tool files in $Directory" }
    $remainingMenus = @{}
    foreach ($file in $files) {
        if ($file.Name -like 'ondemand_right_click_*.reg') { $remainingMenus[$file.Name] = $true }
    }
    foreach ($source in $sources) {
        try {
            $doc = Get-Content -Raw -LiteralPath "$Directory/tools_$source.json" | ConvertFrom-Json
            if ($doc.Tools -isnot [array] -or !$doc.Tools.Count) { throw 'Missing or empty Tools array' }
            $tools = @($doc.Tools | Where-Object { $_.Name -notin $ExcludedTools })
            $scripts = foreach ($prefix in 'install','verify','dfirws_folder') {
                Get-Item -LiteralPath "$Directory/$($prefix)_$source.ps1"
            }
            $issues = @(Test-ScriptSyntax $scripts)
            if ($issues) { throw ($issues -join [Environment]::NewLine) }
            $commands = @(Get-Content -LiteralPath "$Directory/verify_$source.ps1" | Where-Object { $_ -match '^Test-Command ' })
            $expected = @(foreach ($tool in $tools) {
                foreach ($test in $tool.Verify) {
                    if ($test.Type -eq 'command') { 'Test-Command "{0}" "{1}"' -f $test.Name, $test.Expect }
                }
            })
            if (Compare-Object $expected $commands) { throw "verify_$source.ps1 does not match the included tools" }

            $installs = @(Get-Content -LiteralPath "$Directory/install_$source.ps1" | ForEach-Object { $_.Trim() })
            foreach ($tool in $tools) {
                if ($tool.InstallVerifyCommand -and $tool.InstallVerifyCommand.Trim() -notin $installs) {
                    throw "Missing install command for $($tool.Name)"
                }
            }
            $links = @(Get-Content -LiteralPath "$Directory/dfirws_folder_$source.ps1" | Where-Object { $_ -match '^Add-Shortcut ' })
            $expectedLinks = @(foreach ($tool in $tools) { $tool.Shortcuts | Where-Object { $_.Lnk } })
            if ($links.Count -ne $expectedLinks.Count) { throw "Incomplete dfirws_folder_$source.ps1" }
            # Rebuild the expected registry keys and values in memory. Counts alone
            # miss a changed command or a verb moved to the wrong extension.
            # Same entry checks as New-CreateToolFiles and Update-ContextMenuFiles.
            $menus = Get-ContextMenuEntry -ToolDefinitions $tools -Source $source
            $groups = @('') + @($menus.RequiresInstall | Where-Object { $_ } | Sort-Object -Unique)
            foreach ($group in $groups) {
                if ($group -and $group -notmatch '^[a-z0-9]+$') { throw "Invalid install switch $group" }
                $name = if ($group) { "ondemand_right_click_$($source)_$group.reg" } else { "right_click_$source.reg" }
                $remainingMenus.Remove($name)
                $entries = @($menus | Where-Object RequiresInstall -eq $group)
                $expectedLines = ConvertTo-ContextMenuRegLines -Entries $entries -Header ';' -Source $source
                $lines = Get-Content -LiteralPath "$Directory/$name"
                # Ignore generated comments, blank lines, platform line endings and the
                # order of keys: build sandboxes (Windows PowerShell 5.1) sorted keys
                # differently from the host before sorting became ordinal.
                $expectedText = ConvertTo-RegKeyBlocks $expectedLines
                $actualText = ConvertTo-RegKeyBlocks $lines
                if ($actualText -cne $expectedText) { throw "$name does not match the included tools" }
            }
            New-VerificationResult -Check "Generated $source" -Status Passed -Detail "$($tools.Count) included tools"
            foreach ($tool in $doc.Tools) {
                if ($tool.Name -in $ExcludedTools) { New-VerificationResult -Check $tool.Name -Status Skipped -Detail 'Excluded by profile' }
            }
        } catch { New-VerificationResult -Check "Generated $source" -Status Failed -Detail "$_" }
    }
    $archive = "$Directory/shortcuts.zip"
    if (!(Test-Path -LiteralPath $archive)) {
        New-VerificationResult -Check 'Desktop shortcuts' -Status Warning -Detail 'No shortcuts.zip, so the sandbox creates the shortcuts at startup'
    } else {
        try {
            $expectedPaths = @(foreach ($source in $sources) {
                $doc = Get-Content -Raw -LiteralPath "$Directory/tools_$source.json" | ConvertFrom-Json
                (Get-ShortcutEntry -ToolDefinitions @($doc.Tools | Where-Object { $_.Name -notin $ExcludedTools }) -Terminal 'wt.exe').Path
            }) | Sort-Object -Unique
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $archive).Path)
            try { $paths = @($zip.Entries.FullName | Where-Object { $_ -like '*.lnk' } | ForEach-Object { $_.Replace('/', '\') }) } finally { $zip.Dispose() }
            if (Compare-Object @($expectedPaths) $paths) { throw 'shortcuts.zip does not match the included tools' }
            New-VerificationResult -Check 'Desktop shortcuts' -Status Passed -Detail "$($paths.Count) shortcuts"
        } catch { New-VerificationResult -Check 'Desktop shortcuts' -Status Failed -Detail "$_" }
    }
    foreach ($name in $remainingMenus.Keys) {
        New-VerificationResult -Check 'Generated menus' -Status Failed -Detail "Unexpected $name"
    }
}

$MAX_MENU_ENTRIES = 16

# Explorer shows at most 16 entries (verbs and groups together) in a registry
# cascade menu and silently drops the rest. Several fragments add to the same
# menu, so count the merged keys of every fragment, on-demand menus included.
function Get-ContextMenuEntryCount {
    param([string[]]$Path)
    $entries = @{}
    foreach ($file in $Path) {
        foreach ($line in Get-Content -LiteralPath $file) {
            if ($line -match '^\[(HKEY_.+?\\shell\\[^\\\]]+)\\shell\\(.+)\]$' -and $Matches[2] -notmatch '(^|\\)command$') {
                $entries["$($Matches[1])`n$($Matches[2])"] = $Matches[1]
            }
        }
    }
    $entries.Values | Group-Object | ForEach-Object {
        [pscustomobject]@{ Menu = $_.Name; Entries = $_.Count }
    }
}

function Test-ContextMenuSize {
    param([string[]]$Path)
    $menus = @(Get-ContextMenuEntryCount $Path)
    $large = @($menus | Where-Object Entries -gt $MAX_MENU_ENTRIES)
    foreach ($menu in $large) {
        New-VerificationResult -Check 'Menu size' -Status Failed -Detail "$($menu.Menu) has $($menu.Entries) entries, Explorer shows $MAX_MENU_ENTRIES"
    }
    if (!$large) {
        New-VerificationResult -Check 'Menu size' -Status Passed -Detail "$($menus.Count) menus with at most $MAX_MENU_ENTRIES entries"
    }
}

function Invoke-HostVerification {
    param([string[]]$ExcludedTools)
    $ErrorActionPreference = 'Stop'
    try {
        Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - [Verify] Checking PowerShell syntax"
        $files = @(Get-ChildItem -File -Filter '*.ps1')
        $files += Get-ChildItem resources,setup,scripts,tests,local/defaults -File -Recurse -Filter '*.ps1'
        $issues = @(Test-ScriptSyntax $files)
        if ($issues) { throw ($issues -join [Environment]::NewLine) }
        New-VerificationResult -Check Syntax -Status Passed -Detail "$($files.Count) scripts"
    } catch { New-VerificationResult -Check Syntax -Status Failed -Detail "$_" }

    try {
        Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - [Verify] Checking metadata and menu coverage"
        & pwsh -NoProfile -File scripts/validate-tool-metadata.ps1 -Strict -CoveragePath log/menu-coverage.json *> log/metadata-validation.txt
        if ($LASTEXITCODE -ne 0 -or !(Test-Path log/menu-coverage.json)) { throw 'See log/metadata-validation.txt' }
        New-VerificationResult -Check Metadata -Status Passed -Detail 'See log/menu-coverage.json'
    } catch { New-VerificationResult -Check Metadata -Status Failed -Detail "$_" }

    try {
        Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - [Verify] Running Pester tests"
        & pwsh -NoProfile -NonInteractive -File scripts/Invoke-VerificationTests.ps1 *> log/pester-output.txt
        $pesterExit = $LASTEXITCODE
        if (!(Test-Path log/pester-results.xml)) { throw 'See log/pester-output.txt (requires Pester 5)' }
        [xml]$tests = Get-Content -Raw log/pester-results.xml
        foreach ($case in $tests.SelectNodes('//test-case')) {
            $status = if ($case.result -in 'Ignored','Skipped','Inconclusive') { 'Skipped' }
                      elseif ($case.success -eq 'True' -or $case.result -eq 'Passed') { 'Passed' }
                      else { 'Failed' }
            New-VerificationResult -Check Pester -Status $status -Detail $case.name
        }
        if ($pesterExit -ne 0) { throw 'See log/pester-output.txt and log/pester-results.xml' }
    } catch { New-VerificationResult -Check Pester -Status Failed -Detail "$_" }

    Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - [Verify] Checking generated tool files"
    try { Test-GeneratedFiles downloads/dfirws $ExcludedTools }
    catch { New-VerificationResult -Check 'Generated files' -Status Failed -Detail "$_" }

    try {
        $fragments = @('setup/reg/right-click.reg') + @(Get-ChildItem downloads/dfirws -File -Filter '*right_click_*.reg' | ForEach-Object FullName)
        Test-ContextMenuSize $fragments
    } catch { New-VerificationResult -Check 'Menu size' -Status Failed -Detail "$_" }
}

function Get-SandboxVerification {
    param([string]$Directory)
    $ErrorActionPreference = 'Stop'
    foreach ($line in Get-Content -LiteralPath "$Directory/verify.txt") {
        if ($line -match '^(?:[\d: -]+ - )?(ERROR|WARNING|SUCCESS)\b') {
            $status = @{ ERROR = 'Failed'; WARNING = 'Warning'; SUCCESS = 'Passed' }[$Matches[1]]
            New-VerificationResult -Check Sandbox -Status $status -Detail $line
        }
    }
    if (!(Test-Path "$Directory/verify-complete")) {
        New-VerificationResult -Check Sandbox -Status Failed -Detail 'No completion record. Check for an interrupted or timed-out sandbox.'
        return
    }
    foreach ($report in 'shortcut','context-menu') {
        try { $rows = @(Import-Csv -LiteralPath "$Directory/$report-results.csv") }
        catch {
            New-VerificationResult -Check $report -Status Failed -Detail "$_"
            continue
        }
        if (!$rows) { New-VerificationResult -Check $report -Status Failed -Detail 'Empty report' }
        foreach ($row in $rows) {
            $status = switch -Regex ([string]$row.Status) {
                '^(OK|SAMPLE OK|PATH OK)' { 'Passed' }
                '^(MISSING SAMPLE|WARN)' { 'Warning' }
                '^SKIP' { 'Skipped' }
                default { 'Failed' }
            }
            New-VerificationResult -Check $report -Status $status -Detail "$($row.Extension) $($row.Name) $($row.Status) $($row.Program)"
        }
    }
    New-VerificationResult -Check Sandbox -Status Passed -Detail 'Reached end of sandbox checks'
}

function Invoke-Verification {
    param([switch]$OnlyOnSuccess, [switch]$SkipFunctionalTests, $DownloadIssues, [string[]]$ExcludedTools)
    $ErrorActionPreference = 'Stop'
    foreach ($file in 'verify-progress.txt','dotnet-tools.txt','dotnet-tools.csv','java-tools.txt','java-tools.csv','python-tools.txt','python-tools.csv',
        'verify-complete','verify-summary.json','shortcut-results.csv','context-menu-results.csv',
        'menu-coverage.json','metadata-validation.txt','pester-results.xml','pester-output.txt','menu-output.txt','skip-functional-tests') {
        if (Test-Path "log/$file") { Remove-Item -LiteralPath "log/$file" }
    }
    $results = @(
        if ($DownloadIssues.Errors -or $DownloadIssues.Failed) {
            New-VerificationResult -Check Downloads -Status Failed -Detail 'Download errors or failures. Run -ShowErrors for details.'
        }
        if ($DownloadIssues.Warnings) { New-VerificationResult -Check Downloads -Status Warning -Detail 'Download warnings. Run -ShowErrors for details.' }
        if ($OnlyOnSuccess -and ($DownloadIssues.Errors -or $DownloadIssues.Failed -or $DownloadIssues.Warnings)) {
            New-VerificationResult -Check Verification -Status Skipped -Detail 'Download issues prevented verification'
        } else {
            $hostResults = @(Invoke-HostVerification -ExcludedTools $ExcludedTools)
            $hostResults
            $invalidCache = $hostResults | Where-Object { $_.Check -like 'Generated *' -and $_.Status -eq 'Failed' }
            try {
                if ($SkipFunctionalTests -or $invalidCache) {
                    Set-Content log/skip-functional-tests 'Skip'
                    $reason = if ($invalidCache) { 'Generated file validation failed' } else { 'Requested with -SkipFunctionalTests' }
                    New-VerificationResult -Check 'Functional tests' -Status Skipped -Detail $reason
                }
                & ./resources/download/verify.ps1 | Out-Null
                Get-SandboxVerification log
            } catch { New-VerificationResult -Check Sandbox -Status Failed -Detail "$_" }
        }
    )
    $counts = [ordered]@{}
    foreach ($status in 'Passed','Failed','Warning','Skipped') {
        $counts[$status] = @($results | Where-Object Status -eq $status).Count
    }
    $summary = [pscustomobject]@{ Counts = $counts; Results = $results }
    $summary | ConvertTo-Json -Depth 5 | Set-Content log/verify-summary.json -Encoding UTF8
    $messages = foreach ($result in $results) {
        if ($result.Check -eq 'Sandbox' -and $result.Detail -match '^[\d: -]+ - ') { continue }
        $label = if ($result.Status -eq 'Failed') { 'ERROR' } else { $result.Status }
        "$label - $($result.Check) - $($result.Detail)"
    }
    if ($messages) { Add-Content log/verify.txt -Value $messages }
    Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - Verification $($counts.Passed) passed, $($counts.Failed) failed, $($counts.Warning) warnings, $($counts.Skipped) skipped. See log/verify-summary.json."
    return $summary
}
