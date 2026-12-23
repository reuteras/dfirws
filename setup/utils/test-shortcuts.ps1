# Check DFIRWS shortcuts after on-demand installers have replaced their links.
param([switch]$StartMenu)

$ErrorActionPreference = 'Stop'
$shell = New-Object -ComObject WScript.Shell
$programs = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs"
$roots = @("$HOME\Desktop\dfirws")
if ($StartMenu) {
    $roots += Get-ChildItem -LiteralPath $programs -Directory -Filter 'dfirws - *' | ForEach-Object FullName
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
                          else { 'OK' }
            } catch { $status = "FAIL ($_)" }
            [pscustomobject]@{ Name = $link.FullName; Program = $target; Status = $status }
        }
    }
)
$results | Export-Csv C:\log\shortcut-results.csv -NoTypeInformation -Encoding utf8
$results | Where-Object Status -like 'FAIL*' | ForEach-Object { "$($_.Status): $($_.Name) -> $($_.Program)" }
if ($results.Status -like 'FAIL*') { exit 1 }
