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

    It 'copies log files with the file names Windows uses' {
        & $collect $output -Method FileCopy -LogDirectory $logs -ComputerName $testHost -Channel System, 'Microsoft-Windows-Sysmon/Operational' | Out-Null
        $manifest = Get-Content -LiteralPath "$output/collection.json" -Raw | ConvertFrom-Json
        $manifest.Status | Should -Be 'Completed'
        $manifest.Files.File | Should -Be @('evtx\host01\System.evtx', 'evtx\host01\Microsoft-Windows-Sysmon%4Operational.evtx')
        $manifest.Files[1].SHA256 | Should -Be (Get-FileHash -LiteralPath "$logs/Microsoft-Windows-Sysmon%4Operational.evtx").Hash
        Test-Path "$output/original" | Should -BeFalse
    }

    It 'reports a missing log and keeps the others' {
        pwsh -NoProfile -File $collect $output -Method FileCopy -LogDirectory $logs 3>&1 | Out-Null
        $LASTEXITCODE | Should -Be 1
        $manifest = Get-Content -LiteralPath "$output/collection.json" -Raw | ConvertFrom-Json
        $manifest.Status | Should -Be 'Partial'
        @($manifest.Files | Where-Object Error).Channel | Should -Be @('Application', 'Security')
    }

    It 'keeps the original apart from the capture and reports a file that cannot be filtered' {
        & $collect $output -Method FileCopy -LogDirectory $logs -Channel System -StartUtc '2027-01-02 08:00' 3>&1 | Out-Null
        $manifest = Get-Content -LiteralPath "$output/collection.json" -Raw | ConvertFrom-Json
        $manifest.StartUtc | Should -Be ([datetime]::new(2027, 1, 2, 8, 0, 0, [DateTimeKind]::Utc))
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

    It 'rejects an existing destination and unsafe names' {
        { & $collect $logs -Method FileCopy -LogDirectory $logs } | Should -Throw '*already exists*'
        { & $collect $output -ComputerName $badHost } | Should -Throw
        { & $collect $output -Channel '..\x' } | Should -Throw
        { & $collect $output -LogDirectory $logs } | Should -Throw '*FileCopy*'
        Test-Path $output | Should -BeFalse
    }
}
