# Pester tests for the desktop shortcuts: generator, archive and the names used by
# the installers in setup/wscommon.ps1.

BeforeAll {
    . "$PSScriptRoot/../setup/shared.ps1"
    $script:repo = Split-Path $PSScriptRoot -Parent
}

Describe 'Get-ShortcutEntry' {
    It 'replaces the variables and keeps other dollar signs' {
        $tool = @{ Name = 'tool'; Shortcuts = @(@{
            Lnk = '${HOME}\Desktop\dfirws\Forensics\tool ($Ixxxxx).lnk'
            Target = '${CLI_TOOL}'; Args = '${CLI_TOOL_ARGS} -command tool.exe -h'; Icon = '${TOOLS}\tool.exe'; WorkDir = ''
        }) }
        $entry = Get-ShortcutEntry -ToolDefinitions @($tool) -Terminal 'C:\wt.exe'
        $entry.Path | Should -BeExactly 'Forensics\tool ($Ixxxxx).lnk'
        $entry.Target | Should -BeExactly 'C:\wt.exe'
        $entry.Args | Should -Match '--reloadEnvironment .*pwsh\.exe -NoExit -command tool\.exe -h$'
        $entry.Icon | Should -BeExactly 'C:\Tools\tool.exe'
        $entry.WorkDir | Should -BeExactly 'C:\Users\WDAGUtilityAccount\Desktop'
    }

    It 'stops on an unknown variable' {
        $tool = @{ Name = 'tool'; Shortcuts = @(@{ Lnk = '${HOME}\Desktop\dfirws\a.lnk'; Target = '${NOPE}\a.exe' }) }
        { Get-ShortcutEntry -ToolDefinitions @($tool) -Terminal 'C:\wt.exe' } | Should -Throw '*Unknown variable NOPE*'
    }
}

Describe 'Shortcut archive' -Skip:($IsLinux -or $IsMacOS) {
    BeforeAll {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $script:data = Join-Path $TestDrive 'data'
        $terminal = Join-Path $TestDrive 'terminal'
        New-Item -ItemType Directory -Force $data, "$terminal\terminal-1.2.3" | Out-Null
        Set-Content "$terminal\terminal-1.2.3\wt.exe" 'x'
        $script:terminalZip = Join-Path $TestDrive 'terminal.zip'
        [IO.Compression.ZipFile]::CreateFromDirectory($terminal, $terminalZip)
        $tools = foreach ($name in 'one', 'two', 'excluded') {
            @{ Name = $name; Shortcuts = @(@{ Lnk = "`${HOME}\Desktop\dfirws\OS\Windows\$name.lnk"; Target = "`${TOOLS}\missing\$name.exe"; Args = '--help' }) }
        }
        @{ Tools = @($tools) } | ConvertTo-Json -Depth 8 | Set-Content "$data\tools_test.json"
        $script:count = Update-ShortcutArchive -Directory $data -TerminalArchive $terminalZip -ExcludedTools 'excluded'
        $script:arguments = @{
            Path = "$data\shortcuts.zip"; Destination = "$TestDrive\desktop"; StartMenu = "$TestDrive\menu"
            UserHome = 'C:\Users\WDAGUtilityAccount'; Terminal = 'C:\Program Files\Windows Terminal\terminal-1.2.3\wt.exe'
        }
    }

    It 'has the shortcuts of the included tools' {
        $count | Should -Be 2
        Expand-ShortcutArchive @arguments | Should -BeTrue
        (Get-ChildItem "$TestDrive\desktop" -Recurse -File).Name | Should -Be 'one.lnk', 'two.lnk'
        (Get-ChildItem "$TestDrive\menu\dfirws - OS - Windows" -File).Name | Should -Be 'one.lnk', 'two.lnk'
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut("$TestDrive\desktop\OS\Windows\one.lnk")
        $link.TargetPath | Should -Be 'C:\Tools\missing\one.exe'
        $link.Arguments | Should -Be '--help'
    }

    It 'can be unpacked again over existing files' {
        Expand-ShortcutArchive @arguments | Should -BeTrue
    }

    It 'is not used for another user or terminal version' {
        $other = $arguments.Clone(); $other.Destination = "$TestDrive\other"
        $other.UserHome = 'C:\Users\dfirws'
        Expand-ShortcutArchive @other | Should -BeFalse
        $other.UserHome = $arguments.UserHome; $other.Terminal = 'C:\Program Files\Windows Terminal\terminal-9\wt.exe'
        Expand-ShortcutArchive @other | Should -BeFalse
        Test-Path "$TestDrive\other" | Should -BeFalse
    }

    It 'removes the old archive when a new one cannot be made' {
        { Update-ShortcutArchive -Directory $data -TerminalArchive "$TestDrive\none.zip" } | Should -Throw
        Test-Path "$data\shortcuts.zip" | Should -BeFalse
    }
}

Describe 'Shortcut names' {
    BeforeAll {
        $pattern = 'Desktop\\dfirws\\([^"]+\.lnk)"'
        $script:defined = @(Get-ChildItem "$repo/resources/download/*.ps1", "$repo/setup/install/*.ps1" |
            Select-String -Pattern "Lnk\s*=\s*""[^""]*$pattern" | ForEach-Object { $_.Matches[0].Groups[1].Value })
        $script:removed = @(Select-String -Path "$repo/setup/wscommon.ps1" -Pattern "Remove-InstallerShortcut -DesktopLnk ""[^""]*$pattern" |
            ForEach-Object { $_.Matches[0].Groups[1].Value })
    }

    It 'dfirws_folder.ps1 has no shortcuts of its own' {
        Get-Content "$repo/setup/utils/dfirws_folder.ps1" | Should -Not -Match '^\s*Add-Shortcut'
    }

    It 'installers remove shortcuts that exist' {
        $removed.Count | Should -BeGreaterThan 20
        $removed | Where-Object { $_ -notin $defined -and $_ -notmatch '\$\{lnkName\}' } | Should -BeNullOrEmpty
    }

    It 'every "runs dfirws-install" shortcut is removed after the installation' {
        # Neo4j removes its shortcuts in a loop.
        $defined | Where-Object { $_ -match 'runs dfirws-install' -and $_ -notin $removed -and $_ -notmatch '\\Neo4j ' } | Should -BeNullOrEmpty
    }
}
