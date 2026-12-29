BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Verification.ps1"
    . "$PSScriptRoot/../setup/shared.ps1"
    function Write-SynchronizedLog { param($Message) }
}

Describe 'Generated verification files' {
    BeforeEach {
        Push-Location $TestDrive
        $DFIRWS_EXCLUDE_TOOLS = @('excluded')
        New-CreateToolFiles -Source test -ToolDefinitions @(
            @{ Name = 'included'
               Verify = @(@{ Type = 'command'; Name = 'tool.exe'; Expect = 'PE32' })
               ContextMenu = @(@{ Extension = '.txt'; Name = 'Open'; Command = 'tool "%1"'; RequiresInstall = 'Tool' })
            }
            @{ Name = 'excluded'; Verify = @(@{ Type = 'command'; Name = 'skip.exe'; Expect = 'PE32' }) }
        )
    }
    AfterEach { Pop-Location }

    It 'checks generated scripts against the active profile' {
        $results = Test-GeneratedFiles downloads/dfirws $DFIRWS_EXCLUDE_TOOLS
        $results[0].Detail | Should -Be '1 included tools'
        $results[1].Status | Should -Be Skipped
    }

    It 'accepts a source without commands or menus' {
        New-CreateToolFiles -Source data -ToolDefinitions @(@{ Name = 'data' })
        (Test-GeneratedFiles downloads/dfirws $DFIRWS_EXCLUDE_TOOLS).Status | Should -Not -Contain Failed
    }

    It 'detects changed <field> even when the verb count is unchanged' -ForEach @(
        @{ field = 'command'; original = 'tool '; replacement = 'other ' }
        @{ field = 'extension'; original = '.txt'; replacement = '.log' }
        @{ field = 'label'; original = 'Open'; replacement = 'OPEN' }
    ) {
        $path = 'downloads/dfirws/ondemand_right_click_test_tool.reg'
        $content = Get-Content -Raw $path
        Set-Content $path $content.Replace($original, $replacement)
        (Test-GeneratedFiles downloads/dfirws $DFIRWS_EXCLUDE_TOOLS).Status | Should -Contain Failed
    }

    It 'accepts a fragment whose keys were written in another order' {
        # Build sandboxes run Windows PowerShell 5.1, which sorted keys differently.
        New-CreateToolFiles -Source order -ToolDefinitions @(@{ Name = 'menus'; ContextMenu = @(
            @{ Extension = '.apk'; Name = 'Apk'; Command = 'apk "%1"' }
            @{ Extension = '*'; Name = 'All'; Command = 'all "%1"' }
        ) })
        $path = 'downloads/dfirws/right_click_order.reg'
        $blocks = (Get-Content -Raw $path) -split '(?=\r?\n\[)'
        Set-Content $path -NoNewline (@($blocks[0]) + @($blocks[1..($blocks.Count - 1)] | Sort-Object -Descending) -join '')
        (Test-GeneratedFiles downloads/dfirws $DFIRWS_EXCLUDE_TOOLS).Status | Should -Not -Contain Failed
    }

    It 'sorts menu keys ordinally' {
        Get-OrdinalSorted -Items @('.apk', 'directory', '*', 'Zed', 'alpha') -Key { param($x) $x } |
            Should -Be @('*', '.apk', 'Zed', 'alpha', 'directory')
    }

    It 'rejects a stale fragment for <name>' -ForEach @(
        @{ name = 'test_old' }
        @{ name = 'removed_tool' }
    ) {
        Copy-Item downloads/dfirws/ondemand_right_click_test_tool.reg "downloads/dfirws/ondemand_right_click_$name.reg"
        (Test-GeneratedFiles downloads/dfirws $DFIRWS_EXCLUDE_TOOLS).Status | Should -Contain Failed
    }

    It 'rejects incomplete or malformed <file>' -ForEach @(
        @{ file = 'verify_test.ps1' }
        @{ file = 'install_test.ps1' }
        @{ file = 'dfirws_folder_test.ps1' }
        @{ file = 'tools_test.json' }
        @{ file = 'ondemand_right_click_test_tool.reg' }
    ) {
        Set-Content "downloads/dfirws/$file" $(if ($file -like 'verify*') { '# empty' } else { '{' })
        (Test-GeneratedFiles downloads/dfirws $DFIRWS_EXCLUDE_TOOLS).Status | Should -Contain Failed
    }
}

Describe 'Context menu size' {
    It 'keeps every menu of the static right-click.reg within the Explorer limit' {
        $result = Test-ContextMenuSize "$PSScriptRoot/../setup/reg/right-click.reg"
        $result.Status | Should -Be Passed
    }

    It 'counts merged fragments and fails a menu with more than 16 entries' {
        $key = 'HKEY_CLASSES_ROOT\Directory\shell\dfirws_folder_Big\shell'
        foreach ($part in 1, 2) {
            $lines = @('Windows Registry Editor Version 5.00')
            foreach ($i in 1..9) {
                $lines += "[$key\v$part$i]", "[$key\v$part$i\command]"
            }
            Set-Content "$TestDrive/part$part.reg" $lines
        }
        Set-Content "$TestDrive/same.reg" @("[$key\v11]", "[$key\v11\command]")
        (Get-ContextMenuEntryCount "$TestDrive/part1.reg", "$TestDrive/same.reg").Entries | Should -Be 9
        $result = @(Test-ContextMenuSize "$TestDrive/part1.reg", "$TestDrive/part2.reg")
        $result.Status | Should -Be Failed
        $result.Detail | Should -Match 'dfirws_folder_Big has 18 entries'
    }
}

Describe 'Verification pipeline' {
    BeforeEach {
        Push-Location $TestDrive
        New-Item log,resources/download -ItemType Directory -Force | Out-Null
        Set-Content log/verify.txt ''
        Mock Invoke-HostVerification { New-VerificationResult -Check Metadata -Status Passed -Detail 'OK' }
        Set-Content resources/download/verify.ps1 @'
Set-Content log/verify-complete 'Complete'
Set-Content log/shortcut-results.csv @('Name,Status','Desktop,OK')
Set-Content log/context-menu-results.csv @('Name,Status','Open,MISSING SAMPLE','Copy,SKIP (clipboard)')
'@
    }
    AfterEach { Pop-Location }

    It 'gates verification on download warnings and removes stale results' {
        Set-Content log/verify-complete 'stale'
        $summary = Invoke-Verification -OnlyOnSuccess -DownloadIssues @{ Warnings = 'warning' }
        Should -Invoke Invoke-HostVerification -Times 0
        Test-Path log/verify-complete | Should -BeFalse
        $summary.Counts.Warning | Should -Be 1
        $summary.Counts.Skipped | Should -Be 1
        $summary.Counts.Failed | Should -Be 0
    }

    It 'runs after clean downloads and reports missing fixtures without failing' {
        $summary = Invoke-Verification -OnlyOnSuccess -SkipFunctionalTests
        Test-Path log/skip-functional-tests | Should -BeTrue
        $summary.Counts.Warning | Should -Be 1
        $summary.Counts.Failed | Should -Be 0
        $summary.Counts.Skipped | Should -Be 2
    }

    It 'keeps download and host failures and still checks the sandbox under Verify' {
        Mock Invoke-HostVerification { New-VerificationResult -Check Pester -Status Failed -Detail 'broken test' }
        $summary = Invoke-Verification -DownloadIssues @{ Errors = 'error' }
        $summary.Counts.Failed | Should -Be 2
        $summary.Results.Check | Should -Contain 'shortcut'
        Get-Content log/verify.txt -Raw | Should -Match 'ERROR - Pester'
        (Get-Content log/verify-summary.json -Raw | ConvertFrom-Json).Counts.Failed | Should -Be 2
    }

    It 'prevents menu launches after generated file failures while collecting sandbox results' {
        Mock Invoke-HostVerification { New-VerificationResult -Check 'Generated menus' -Status Failed -Detail 'stale registration' }
        $summary = Invoke-Verification
        Test-Path log/skip-functional-tests | Should -BeTrue
        $summary.Counts.Failed | Should -Be 1
        $summary.Results.Check | Should -Contain 'shortcut'
    }

    It 'rejects a watchdog signal without a completion record' {
        Set-Content resources/download/verify.ps1 'Set-Content log/verify_done done'
        (Invoke-Verification).Counts.Failed | Should -Be 1
    }

    It 'recognizes tool and runtime errors, missing programs, broken links and timeouts' {
        Add-Content resources/download/verify.ps1 @'
Add-Content log/verify.txt @('2026-01-01 01:23:45 - SUCCESS: good','2026-01-01 01:23:46 - ERROR: runtime','ERROR in verify script')
Add-Content log/context-menu-results.csv @('View,TIMEOUT','Read,MISSING PROGRAM','Parse,FAIL (exit 1)')
Add-Content log/shortcut-results.csv 'Tool,FAIL (missing target)'
'@
        (Invoke-Verification).Counts.Failed | Should -Be 6
    }
}

Describe 'Log filtering' {
    BeforeAll {
        $ast = [scriptblock]::Create((Get-Content "$PSScriptRoot/../downloadFiles.ps1" -Raw)).Ast
        $function = $ast.Find({
            param($node)
            $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Get-LogIssues'
        }, $true)
        . ([scriptblock]::Create($function.Extent.Text))
    }
    It 'uses severity instead of matching test names, report content or -ShowErrors' {
        Push-Location $TestDrive
        try {
            New-Item log -ItemType Directory -Force | Out-Null
            Set-Content log/verify.txt @('Warning - Downloads - Run -ShowErrors','Passed - Pester - reports failed tools')
            Set-Content log/pester-output.txt 'Tests failed: 0, errors: 0'
            Set-Content log/verify-summary.json '{"Failed":0,"Warning":1}'
            $issues = Get-LogIssues
            $issues.Errors | Should -BeNullOrEmpty
            $issues.Failed | Should -BeNullOrEmpty
            $issues.Warnings.Count | Should -Be 1
            Add-Content log/verify.txt '2026-01-01 01:23:46 - ERROR: missing tool'
            (Get-LogIssues).Errors.Count | Should -Be 1
        } finally { Pop-Location }
    }

    It 'ignores Rust dependency notices and advisory titles but keeps build errors' {
        Push-Location $TestDrive
        try {
            Remove-Item log -Recurse -Force -ErrorAction Ignore
            New-Item log -ItemType Directory -Force | Out-Null
            Set-Content log/rust.txt @(
                'warning: the following packages contain code that will be rejected by a future version of Rust: binrw v0.15.0, proc-macro-error2 v2.0.1'
                'warning: package `hermit-abi v0.3.1` in Cargo.lock is yanked in registry `crates-io`'
                'warning: use of deprecated module `std::usize`: all constants in this module replaced by associated constants on the type'
                'Title:     Unsoundness in `Error::downcast_mut()`'
                'Title:     Deserialization of `bool` in a map key can produce non-UTF-8 error message'
                'Warning:   yanked'
            )
            $issues = Get-LogIssues
            $issues.Errors | Should -BeNullOrEmpty
            $issues.Warnings | Should -BeNullOrEmpty
            # Tool output saved from failed menu tests is reported through verify.txt instead.
            New-Item log/context-menu-logs -ItemType Directory -Force | Out-Null
            Set-Content log/context-menu-logs/001_exe_capa.log.err @('ERROR: unsupported file type', 'warning: no rules matched')
            $issues = Get-LogIssues
            $issues.Errors | Should -BeNullOrEmpty
            $issues.Warnings | Should -BeNullOrEmpty
            Add-Content log/rust.txt @('error[E0425]: cannot find value `x` in this scope', 'warning: build failed, waiting for other jobs to finish...')
            $issues = Get-LogIssues
            @($issues.Errors).Count | Should -Be 1
            @($issues.Warnings).Count | Should -Be 1
        } finally { Pop-Location }
    }
}

Describe 'Verification sandbox' {
    It 'keeps test output off the host case directory and disables networking' {
        [xml]$template = Get-Content "$PSScriptRoot/../resources/templates/generate_verify.wsb.template" -Raw
        $template.Configuration.Networking | Should -Be Disable
        $writable = @($template.Configuration.MappedFolders.MappedFolder | Where-Object ReadOnly -eq 'false')
        $writable.Count | Should -Be 1
        $writable[0].SandboxFolder | Should -Be 'C:\log'
    }
}

Describe 'Menu test isolation' {
    BeforeAll {
        $ast = [scriptblock]::Create((Get-Content "$PSScriptRoot/../setup/utils/test-context-menus.ps1" -Raw)).Ast
        foreach ($fn in $ast.FindAll({
            param($node)
            $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -in 'Get-VerbSample','Stop-ProcessTree','Get-MenuChildId','Get-MenuChildProcess'
        }, $true)) {
            . ([scriptblock]::Create($fn.Extent.Text))
        }
        function Get-SampleFile { param($Extension) "sqlite$Extension" }
    }

    It 'never falls back to a SQLite file for Thumbcache Viewer' {
        $path = "$TestDrive/thumbcache_96.db"
        $VERB_SAMPLE_MAP = @{ 'Thumbcache Viewer' = $path }
        Get-VerbSample -Name 'Thumbcache Viewer' -Extension '.db' | Should -BeNullOrEmpty
        Get-VerbSample -Name 'DB Browser for SQLite' -Extension '.db' | Should -Be 'sqlite.db'
        Set-Content $path 'fixture'
        Get-VerbSample -Name 'Thumbcache Viewer' -Extension '.db' | Should -Be $path
    }

    It 'stops a launched process and tolerates an already exited process' {
        $child = Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList '-NoProfile -Command "Start-Sleep -Seconds 30"' -PassThru
        try {
            Stop-ProcessTree -ProcessId $child.Id
            $child.WaitForExit(5000) | Should -BeTrue
            Stop-ProcessTree -ProcessId $child.Id
        } finally {
            if (!$child.HasExited) { $child.Kill() }
        }
    }

    It 'restricts child discovery to the test launcher and launch time' {
        Mock Get-MenuChildId {
            $ParentId | Should -Be 123
            $PID
        }
        Get-MenuChildProcess -ParentId 123 -Started (Get-Date) | Should -BeNullOrEmpty
        (Get-MenuChildProcess -ParentId 123 -Started ([datetime]::MinValue)).Id | Should -Be $PID
    }
}

Describe 'Sandbox progress' {
    It 'shows the current action on the host without polluting pipeline output' {
        $ast = [scriptblock]::Create((Get-Content "$PSScriptRoot/../resources/download/common.ps1" -Raw)).Ast
        $fn = $ast.Find({
            param($node)
            $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Wait-Sandbox'
        }, $true)
        . ([scriptblock]::Create($fn.Extent.Text))
        function Stop-Sandbox {}
        function Write-SynchronizedLog { param($Message) }
        Set-Content "$TestDrive/progress" 'Explorer [12/40] .csv Timeline Explorer'
        Set-Content "$TestDrive/done" 'complete'
        $messages = @(Wait-Sandbox -WSBPath "$TestDrive/sandbox.wsb" -WaitForPath "$TestDrive/done" -ProgressLog "$TestDrive/progress" 6>&1)
        $messages.Count | Should -Be 1
        $messages[0] | Should -BeOfType System.Management.Automation.InformationRecord
        $messages[0].ToString() | Should -Match '^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d - \[Verify\] Explorer \[12/40\] \.csv Timeline Explorer$'
    }
}
