# Pester tests for resources/contrib/evtx/Export-HostEvtx.ps1. Export and remote hosts need
# an elevated terminal and are tested in the sandbox.

BeforeAll {
    $script:collect = Join-Path $PSScriptRoot '../resources/contrib/evtx/Export-HostEvtx.ps1'
    $script:testHost = 'host01'
    $script:badHost = '..\x'
}

Describe 'Export-HostEvtx.ps1' -Skip:(!$IsWindows) {
    BeforeEach {
        $script:logs = Join-Path $TestDrive "logs-$([guid]::NewGuid())"
        $script:output = Join-Path $TestDrive "out-$([guid]::NewGuid())"
        New-Item -ItemType Directory $logs | Out-Null
        Set-Content -LiteralPath "$logs/System.evtx" 'system'
        Set-Content -LiteralPath "$logs/Microsoft-Windows-Sysmon%4Operational.evtx" 'sysmon'
    }

    BeforeAll {
        function Read-Manifest { param([string]$Name = $testHost) Get-Content -LiteralPath "$output/evtx/$Name/collection.json" -Raw | ConvertFrom-Json }
        function Invoke-Collection {
            # A copy of $logs with -IfExists and other arguments.
            param([hashtable]$Options = @{})
            $all = @{ Destination = $output; Method = 'FileCopy'; LogDirectory = $logs; ComputerName = $testHost; Channel = 'System' }
            foreach ($key in $Options.Keys) { $all[$key] = $Options[$key] }
            & $collect @all 3>&1 | Out-Null
        }
    }

    It 'copies log files with the file names Windows uses' {
        & $collect $output -Method FileCopy -LogDirectory $logs -ComputerName $testHost -Channel System, 'Microsoft-Windows-Sysmon/Operational' | Out-Null
        $manifest = Read-Manifest
        $manifest.Status | Should -Be 'Completed'
        $manifest.Files.File | Should -Be @('System.evtx', 'Microsoft-Windows-Sysmon%4Operational.evtx')
        $manifest.Files[1].SHA256 | Should -Be (Get-FileHash -LiteralPath "$logs/Microsoft-Windows-Sysmon%4Operational.evtx").Hash
        Test-Path "$output/original" | Should -BeFalse
    }

    It 'reports a missing log and keeps the others' {
        pwsh -NoProfile -File $collect $output -Method FileCopy -LogDirectory $logs 3>&1 | Out-Null
        $LASTEXITCODE | Should -Be 1
        $manifest = Read-Manifest $env:COMPUTERNAME
        $manifest.Status | Should -Be 'Partial'
        @($manifest.Files | Where-Object Error).Channel | Should -Be @('Application', 'Security')
    }

    It 'keeps the original apart from the capture and reports a file that cannot be filtered' {
        & $collect $output -Method FileCopy -LogDirectory $logs -Channel System -StartUtc '2027-01-02 08:00' 3>&1 | Out-Null
        $manifest = Read-Manifest $env:COMPUTERNAME
        $manifest.Files[0].StartUtc | Should -Be ([datetime]::new(2027, 1, 2, 8, 0, 0, [DateTimeKind]::Utc))
        $manifest.Files[0].Error | Should -Match 'wevtutil exit code'
        Get-Content -LiteralPath "$output/original/$env:COMPUTERNAME/System.evtx" | Should -Be 'system'
    }

    It 'reads the log folder on the admin share and removes the drive' {
        # A local folder stands in for the share. The script itself has a variable $share.
        $script:standIn = Join-Path $TestDrive 'share'
        New-Item -ItemType Directory "$standIn/Windows/System32/winevt/Logs" | Out-Null
        Copy-Item -LiteralPath "$logs/System.evtx" "$standIn/Windows/System32/winevt/Logs"
        Mock New-PSDrive {
            Microsoft.PowerShell.Management\New-PSDrive -Name $Name -PSProvider FileSystem -Root $standIn -Scope Global
        }
        & $collect $output -Method FileCopy -ComputerName $testHost -Channel System | Out-Null
        Should -Invoke New-PSDrive -Times 1 -Exactly -ParameterFilter { $Root -eq '\\host01\C$' }
        Get-Content -LiteralPath "$output/evtx/$testHost/System.evtx" | Should -Be 'system'
        Get-PSDrive -Name "dfirws$PID" -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It 'adds another host to the same folder without a question' {
        Invoke-Collection
        Invoke-Collection @{ ComputerName = 'host02' }
        (Get-ChildItem "$output/evtx").Name | Should -Be @('host01', 'host02')
        (Read-Manifest 'host02').Status | Should -Be 'Completed'
        (Get-ChildItem $output).Name | Should -Be 'evtx'
    }

    It 'updates the collected logs and keeps the others' {
        Invoke-Collection @{ Channel = 'System', 'Microsoft-Windows-Sysmon/Operational' }
        Set-Content -LiteralPath "$logs/System.evtx" 'newer'
        Invoke-Collection @{ IfExists = 'Update' }
        Get-Content -LiteralPath "$output/evtx/$testHost/System.evtx" | Should -Be 'newer'
        Get-Content -LiteralPath "$output/evtx/$testHost/Microsoft-Windows-Sysmon%4Operational.evtx" | Should -Be 'sysmon'
        (Read-Manifest).Files | Should -HaveCount 2
        ((Read-Manifest).Files | Where-Object Channel -eq 'System').SHA256 | Should -Be (Get-FileHash -LiteralPath "$logs/System.evtx").Hash
        Test-Path "$output/previous" | Should -BeFalse
    }

    It 'saves a new version and keeps the earlier one outside the capture' {
        Invoke-Collection
        Set-Content -LiteralPath "$logs/System.evtx" 'newer'
        Invoke-Collection @{ IfExists = 'NewVersion' }
        Get-Content -LiteralPath "$output/evtx/$testHost/System.evtx" | Should -Be 'newer'
        @(Get-ChildItem "$output/evtx" -Recurse -Filter *.evtx) | Should -HaveCount 1
        $earlier = @(Get-ChildItem "$output/previous/$testHost" -Recurse -File)
        $earlier.Name | Sort-Object | Should -Be @('collection.json', 'System.evtx')
        Get-Content -LiteralPath ($earlier | Where-Object Name -eq 'System.evtx').FullName | Should -Be 'system'
    }

    It 'keeps the earlier logs with <_> when the new ones cannot be collected' -ForEach 'Update', 'NewVersion', 'Skip' {
        Invoke-Collection
        Remove-Item -LiteralPath "$logs/System.evtx"
        Invoke-Collection @{ IfExists = $_ }
        Get-Content -LiteralPath "$output/evtx/$testHost/System.evtx" | Should -Be 'system'
        (Get-ChildItem $output).Name | Should -Be 'evtx'
    }

    It 'shows in the manifest that a log could not be updated' {
        Invoke-Collection @{ Channel = 'System', 'Microsoft-Windows-Sysmon/Operational' }
        $before = (Read-Manifest).Files[0].SHA256
        Remove-Item -LiteralPath "$logs/System.evtx"
        Invoke-Collection @{ Channel = 'System', 'Microsoft-Windows-Sysmon/Operational'; IfExists = 'Update' }
        (Read-Manifest).Status | Should -Be 'Partial'
        $system = (Read-Manifest).Files | Where-Object Channel -eq 'System'
        $system.Error | Should -BeLike '*The earlier log was kept.'
        $system.SHA256 | Should -Be $before
    }

    It 'follows the answer <answer> in <shell>' -ForEach @(
        foreach ($shell in 'pwsh', 'powershell') {
            @{ shell = $shell; answer = ''; content = 'newer'; versions = 1 }
            @{ shell = $shell; answer = 'N'; content = 'newer'; versions = 1 }
            @{ shell = $shell; answer = 'U'; content = 'newer'; versions = 0 }
            @{ shell = $shell; answer = 'S'; content = 'system'; versions = 0 }
        }
    ) {
        Invoke-Collection
        Set-Content -LiteralPath "$logs/System.evtx" 'newer'
        # PowerShell writes the question to the console, also when the output is redirected.
        # Without a window it does not show up in the output of downloadFiles.ps1 -Verify.
        $start = [Diagnostics.ProcessStartInfo]::new($shell)
        $start.CreateNoWindow = $true
        $start.UseShellExecute = $false
        $start.RedirectStandardInput = $true
        $start.RedirectStandardOutput = $true
        $start.RedirectStandardError = $true
        # Windows PowerShell cannot use the modules of PowerShell 7.
        if ($shell -eq 'powershell') { $start.Environment.Remove('PSModulePath') | Out-Null }
        foreach ($argument in '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $collect, $output, '-Method', 'FileCopy',
            '-LogDirectory', $logs, '-ComputerName', $testHost, '-Channel', 'System') { $start.ArgumentList.Add($argument) }
        $process = [Diagnostics.Process]::Start($start)
        $text = $process.StandardOutput.ReadToEndAsync(), $process.StandardError.ReadToEndAsync()
        $process.StandardInput.WriteLine($answer)
        $process.StandardInput.Close()
        if (!$process.WaitForExit(60000)) {
            $process.Kill($true)
            throw 'The script did not finish within 60 seconds.'
        }
        $process.ExitCode | Should -Be 0 -Because ($text.Result -join '')
        Get-Content -LiteralPath "$output/evtx/$testHost/System.evtx" | Should -Be $content
        @(Get-ChildItem "$output/previous/$testHost" -ErrorAction SilentlyContinue) | Should -HaveCount $versions
    }

    It 'stops before collecting when nobody can answer' {
        Invoke-Collection
        pwsh -NoProfile -NonInteractive -File $collect $output -Method FileCopy -LogDirectory $logs -ComputerName $testHost -Channel System 2>&1 |
            Out-String | Should -Match 'IfExists'
        $LASTEXITCODE | Should -Not -Be 0
        (Get-ChildItem $output).Name | Should -Be 'evtx'
    }

    It 'saves Windows version and hardware model with an export in <_>, and keeps them in a later file copy' -ForEach 'pwsh', 'powershell' {
        $name = $env:COMPUTERNAME
        & $_ -NoProfile -ExecutionPolicy Bypass -File $collect $output -Channel Application -StartUtc ([datetime]::UtcNow.AddMinutes(-5).ToString('o')) | Out-Null
        $LASTEXITCODE | Should -Be 0
        $system = (Read-Manifest $name).System
        $system.Windows | Should -Match '^Windows '
        $system.Build | Should -Match '^\d+\.\d+$'
        $system.Model | Should -Not -BeNullOrEmpty
        Invoke-Collection @{ ComputerName = $name; IfExists = 'Update' }
        (Read-Manifest $name).System.Model | Should -Be $system.Model
        (Read-Manifest $name).Files | Should -HaveCount 2
    }

    It 'does not guess the Windows version in a file copy' {
        Invoke-Collection
        (Read-Manifest).System | Should -BeNullOrEmpty
    }

    It 'rejects a file as destination and unsafe names' {
        { & $collect "$logs/System.evtx" -Method FileCopy -LogDirectory $logs } | Should -Throw '*is a file*'
        { & $collect $output -ComputerName $badHost } | Should -Throw
        { & $collect $output -Channel '..\x' } | Should -Throw
        { & $collect $output -LogDirectory $logs } | Should -Throw '*FileCopy*'
        Test-Path $output | Should -BeFalse
    }
}

Describe 'Invoke-EvtxBaseline.ps1' {
    It 'names List when a baseline does not exist' {
        { & (Join-Path $PSScriptRoot '../setup/utils/Invoke-EvtxBaseline.ps1') Compare x -GoldenName missing -GoldenRoot $TestDrive } |
            Should -Throw '*no published baseline called missing. Use List*'
    }

    It 'accepts a description only for Publish' {
        { & (Join-Path $PSScriptRoot '../setup/utils/Invoke-EvtxBaseline.ps1') Create x -Description text } | Should -Throw '*with Publish*'
    }
}
