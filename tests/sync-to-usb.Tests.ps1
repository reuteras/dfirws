BeforeAll {
    $script:repo = (Resolve-Path "$PSScriptRoot/../resources/contrib/sync").Path
    # Run in a separate process with another $HOME and without copying any data.
    function Invoke-SyncScript {
        $code = "Set-Variable HOME '$TestDrive' -Force; function Robocopy.exe { Write-Host `"robocopy `$args`" }; " +
            "function Start-Process { 'zip ran' }; function Copy-Item { if (`$args[0] -like '*.zip') { return }; Microsoft.PowerShell.Management\Copy-Item @args }; " +
            "Set-Location '$TestDrive/usb'; & ./sync_to_usb.ps1 $args"
        pwsh -NoProfile -Command $code 2>&1 | ForEach-Object { "$_" }
    }
}

Describe 'sync_to_usb.ps1 self-update' {
    BeforeEach {
        Remove-Item "$TestDrive/*" -Recurse -Force
        $script:source = "$TestDrive/Documents/workspace/dfirws/resources/contrib/sync"
        $script:usb = "$TestDrive/usb"
        New-Item -ItemType Directory -Force $source, "$usb/sync", "$TestDrive/Documents/workspace/dfirws/tmp" | Out-Null
        Copy-Item "$repo/*.ps1" $source
        Copy-Item "$repo/sync_to_usb.ps1" $usb
    }

    It 'does nothing when the scripts are current' {
        $output = Invoke-SyncScript
        $output | Should -Not -Match 'Updated|Restarting'
        $output | Should -Contain 'Done'
    }

    It 'updates existing copies, restarts once and keeps the arguments' {
        Add-Content "$source/sync_to_usb.ps1" "Write-Output 'new version'"
        Set-Content "$usb/sync/sync_from_usb.ps1" 'old'
        $output = Invoke-SyncScript --zip
        @($output -like 'Restarting*').Count | Should -Be 1
        @($output -eq 'new version').Count | Should -Be 1
        @($output -eq 'zip ran').Count | Should -Be 1
        @($output -eq 'Done').Count | Should -Be 1
        (Get-FileHash "$usb/sync/sync_from_usb.ps1").Hash | Should -Be (Get-FileHash "$source/sync_from_usb.ps1").Hash
        Test-Path "$usb/sync/dfirws.ps1" | Should -BeFalse
    }

    It 'copies the documentation' {
        @(Invoke-SyncScript) -like 'robocopy *docs .\dfirws\docs /MIR*' | Should -HaveCount 1
    }

    It 'copies the documentation and resources from USB to the file share' {
        $script = Get-Content "$repo/sync_from_usb.ps1" -Raw
        $calls = pwsh -NoProfile -Command "function Robocopy.exe { Write-Host `"robocopy `$args`" }; $script"
        foreach ($folder in 'docs', 'resources') {
            @($calls) -like "robocopy E:\dfirws\$folder M:\IT\dfirws\dfirws\$folder /MIR*" | Should -HaveCount 1
        }
    }

    It 'keeps running without the script source' {
        Remove-Item $source -Recurse
        Invoke-SyncScript | Should -Contain 'Done'
    }
}
