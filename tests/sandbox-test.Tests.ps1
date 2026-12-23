BeforeAll {
    . "$PSScriptRoot/../scripts/lib/SandboxLock.ps1"
    . "$PSScriptRoot/../scripts/lib/SandboxTest.ps1"
    # Stands in for wsb.exe, which is missing on CI runners.
    function wsb.exe { }
}

Describe 'Sandbox lock' {
    It 'refuses a second holder until the first is disposed' {
        $first = Enter-SandboxLock -Root $TestDrive
        $first | Should -Not -BeNullOrEmpty
        try { Enter-SandboxLock -Root $TestDrive | Should -BeNullOrEmpty } finally { $first.Dispose() }
        $second = Enter-SandboxLock -Root $TestDrive
        $second | Should -Not -BeNullOrEmpty
        $second.Dispose()
    }
}

Describe 'Test sandbox configuration' {
    It 'is offline and only the work directory is writable' {
        $root = (Resolve-Path "$PSScriptRoot/..").Path
        $config = New-TestSandboxConfig -Root $root -WorkDirectory 'work'
        $config.Configuration.Networking | Should -Be 'Disable'
        $writable = @($config.Configuration.MappedFolders.MappedFolder | Where-Object ReadOnly -ne 'true')
        $writable.Count | Should -Be 1
        $writable[0].HostFolder | Should -Be 'work'
        $writable[0].SandboxFolder | Should -Be 'C:\log'
        $config.Configuration.LogonCommand.Command | Should -Match 'bootstrap\.ps1$'
    }
}

Describe 'Test commands' {
    It 'escapes the filter and allows missing on-demand menus until they are installed' {
        Get-SandboxTestCommand -Test menus -Filter "*it's*" | Should -Match "-Filter '\*it''s\*' -AllowMissingOnDemand$"
        Get-SandboxTestCommand -Test menus -InstalledAll | Should -Not -Match 'AllowMissingOnDemand'
    }
}

Describe 'Invoke-SandboxCommand' {
    It 'returns the exit code from the sandbox, not from wsb' {
        Mock wsb.exe { $global:LASTEXITCODE = 0; '{ "ExitCode": 7 }' }
        Invoke-SandboxCommand -Id x -WorkDirectory $TestDrive -Command 'exit 7' 6>$null | Should -Be 7
    }
    It 'throws when wsb cannot run the command' {
        Mock wsb.exe { $global:LASTEXITCODE = -1; 'no logon session' }
        { Invoke-SandboxCommand -Id x -WorkDirectory $TestDrive -Command 'x' 6>$null } | Should -Throw '*no logon session*'
    }
}

Describe 'Get-TestSandboxId' {
    It 'ignores the saved ID when that sandbox is gone' {
        Mock wsb.exe { $global:LASTEXITCODE = 0; '{ "WindowsSandboxEnvironments": [ { "Id": "other" } ] }' }
        Set-Content "$TestDrive/sandbox-id" 'mine'
        Get-TestSandboxId -WorkDirectory $TestDrive | Should -BeNullOrEmpty
        Set-Content "$TestDrive/sandbox-id" 'other'
        Get-TestSandboxId -WorkDirectory $TestDrive | Should -Be 'other'
    }
}
