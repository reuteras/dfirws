# Pester tests for the "Install <name>" menu entries in setup/wscommon.ps1. Only the
# function under test is loaded, since wscommon.ps1 expects the sandbox.

Describe 'Get-InstallMenuEntry' {
    BeforeAll {
        $ast = [Management.Automation.Language.Parser]::ParseFile("$PSScriptRoot/../setup/wscommon.ps1", [ref]$null, [ref]$null)
        $function = $ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Get-InstallMenuEntry' }, $true)
        . ([scriptblock]::Create($function.Extent.Text))
        . "$PSScriptRoot/../setup/shared.ps1"
        $menus = @(
            @{ Extension = '.cap'; Name = 'Wireshark'; Command = 'a "%1"'; RequiresInstall = 'Wireshark' }
            @{ Extension = '.cap'; Group = 'Statistics'; Name = 'capinfos'; Command = 'b "%1"'; RequiresInstall = 'Wireshark' }
            @{ Extension = '.scap'; Name = 'Wireshark'; Command = 'a "%1"'; RequiresInstall = 'Wireshark' }
            @{ Extension = '*'; Name = 'ClamAV'; Command = 'c "%1"'; RequiresInstall = 'ClamAV' }
        )
        $entries = Get-ContextMenuEntry -ToolDefinitions @(@{ Name = 'tool'; ContextMenu = $menus }) -Source 'test'
        Write-ContextMenuFiles -Entries $entries -Source 'test' -Directory $TestDrive
        $script:files = @(Get-ChildItem $TestDrive -Filter 'ondemand_*.reg').FullName
    }

    It 'returns one entry per extension with the actions, not the group names' {
        $result = @(Get-InstallMenuEntry -Path $files -Switches 'ClamAV', 'Wireshark')
        $result.Count | Should -Be 2
        $cap = $result | Where-Object Extension -eq '.cap'
        $cap.Switch | Should -BeExactly 'Wireshark'
        $cap.Name | Should -Match '^Install Wireshark: '
        $cap.Name | Should -Match 'capinfos'
        $cap.Name | Should -Not -Match 'Statistics|dfirws'
    }

    It 'skips files without an install switch and accepts no files' {
        @(Get-InstallMenuEntry -Path $files -Switches 'Other').Count | Should -Be 0
        @(Get-InstallMenuEntry -Path @() -Switches 'Other').Count | Should -Be 0
    }
}
