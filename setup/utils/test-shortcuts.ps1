# Check DFIRWS shortcuts after on-demand installers have replaced their links.
param([switch]$StartMenu)

$ErrorActionPreference = 'Stop'
$shell = New-Object -ComObject WScript.Shell
$programs = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs"
$roots = @("$HOME\Desktop\dfirws")
if ($StartMenu) {
    $roots += Get-ChildItem -LiteralPath $programs -Directory -Filter 'dfirws - *' | ForEach-Object FullName
}
# Most shortcuts start Windows Terminal, so check the program that runs in it too.
# Commands are looked up like in a terminal: PATH and the default Python environment.
$env:Path = 'C:\venv\default\Scripts;' + [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
$checkedCommands = @{}
function Get-MissingCommand {
    param($Shortcut)
    if ($Shortcut.Arguments -notmatch '-command\s+(?:&\s*)?(?:''([^'']+)''|"([^"]+)"|(\S+))') { return }
    $name = "$($Matches[1])$($Matches[2])$($Matches[3])"
    $key = "$($Shortcut.WorkingDirectory)|$name"
    if (!$checkedCommands.ContainsKey($key)) {
        Push-Location -LiteralPath $(if (Test-Path -LiteralPath "$($Shortcut.WorkingDirectory)") { $Shortcut.WorkingDirectory } else { $HOME })
        try { $checkedCommands[$key] = [bool](Get-Command $name -ErrorAction SilentlyContinue) } finally { Pop-Location }
    }
    if (!$checkedCommands[$key]) { $name }
}
$results = @(
    if ($StartMenu -and $roots.Count -eq 1) {
        [pscustomobject]@{ Name = $programs; Program = ''; Status = 'FAIL (missing Start Menu folders)' }
    }
    foreach ($root in $roots) {
        $links = @(Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.lnk')
        if (!$links -and $root -eq $roots[0]) {
            [pscustomobject]@{ Name = $root; Program = ''; Status = 'FAIL (no desktop shortcuts)' }
        }
        foreach ($link in $links) {
            $target = ''
            try {
                $shortcut = $shell.CreateShortcut($link.FullName)
                $target = [Environment]::ExpandEnvironmentVariables($shortcut.TargetPath)
                $status = if (!$target -or !(Test-Path -LiteralPath $target)) { 'FAIL (missing target)' }
                          elseif ($link.FullName.Length -gt 250) { 'FAIL (path too long)' }
                          elseif ($command = Get-MissingCommand $shortcut) { "FAIL (command not found: $command)" }
                          else { 'OK' }
            } catch { $status = "FAIL ($_)" }
            [pscustomobject]@{ Name = $link.FullName; Program = $target; Status = $status }
        }
    }
)
$results | Export-Csv C:\log\shortcut-results.csv -NoTypeInformation -Encoding utf8
$results | Where-Object Status -like 'FAIL*' | ForEach-Object { "$($_.Status): $($_.Name) -> $($_.Program)" }
if ($results.Status -like 'FAIL*') { exit 1 }
