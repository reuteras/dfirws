param(
    [string]$Root = (Join-Path $HOME 'Desktop/readwrite'),
    [switch]$NoOpen
)

$ErrorActionPreference = 'Stop'
$caseRoot = Get-Item -LiteralPath $Root -Force
if ($caseRoot -isnot [IO.DirectoryInfo]) { throw "Expected a case results directory: $Root" }

function ConvertTo-CaseHtmlText {
    param([string]$Text)
    [Net.WebUtility]::HtmlEncode($Text)
}

$rows = foreach ($directory in (Get-ChildItem -LiteralPath $caseRoot.FullName -Directory | Sort-Object Name -Descending)) {
    if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
    $manifest = Get-Item -LiteralPath (Join-Path $directory.FullName 'run.json') -ErrorAction SilentlyContinue
    if (!$manifest -or $manifest.PSIsContainer -or ($manifest.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
    try {
        $run = Get-Content -LiteralPath $manifest.FullName -Raw | ConvertFrom-Json
    } catch {
        Write-Warning "Could not read $($manifest.FullName): $_"
        continue
    }
    $links = foreach ($name in $run.Outputs) {
        if ($name -isnot [string] -or $name -in '.', '..' -or $name -match '[\\/:]') { continue }
        $file = Get-Item -LiteralPath (Join-Path $directory.FullName $name) -ErrorAction SilentlyContinue
        if (!$file -or $file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
        $href = [uri]::EscapeDataString($directory.Name) + '/' + [uri]::EscapeDataString($name)
        "<a href=`"$href`">$(ConvertTo-CaseHtmlText $name)</a>"
    }
    $notes = Get-Item -LiteralPath (Join-Path $directory.FullName 'notes.txt') -ErrorAction SilentlyContinue
    $noteHtml = if ($notes -and !$notes.PSIsContainer -and !($notes.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        $noteText = Get-Content -LiteralPath $notes.FullName -Raw
        "<details><summary>Run notes</summary><div class=`"notes`">$(ConvertTo-CaseHtmlText $noteText)</div></details>"
    }
    $started = if ($run.StartedUtc -is [datetime]) {
        $run.StartedUtc.ToUniversalTime().ToString('o')
    } else {
        [string]$run.StartedUtc
    }
    [pscustomobject]@{
        StartedUtc = $started
        Html = "<tr><td>$(ConvertTo-CaseHtmlText $started)</td><td>$(ConvertTo-CaseHtmlText $run.Action)</td><td>$(ConvertTo-CaseHtmlText $run.InputPath)</td><td>$(ConvertTo-CaseHtmlText $run.Status)</td><td>$($links -join ', ')$noteHtml</td></tr>"
    }
}

$body = if ($rows) {
    $rowHtml = ($rows | Sort-Object StartedUtc -Descending | ForEach-Object Html) -join "`n"
    "<table><thead><tr><th>Started (UTC)</th><th>Action</th><th>Input</th><th>Status</th><th>Results</th></tr></thead><tbody>$rowHtml</tbody></table>"
} else {
    '<p>No analysis runs found in this folder.</p>'
}
$index = Join-Path $caseRoot.FullName 'case-results.html'
@"
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>DFIRWS Case Results</title>
<style>
body { font: 1rem system-ui, sans-serif; margin: 2rem; }
table { border-collapse: collapse; width: 100%; }
th, td { padding: .6rem; text-align: left; vertical-align: top; border-bottom: 1px solid #888; overflow-wrap: anywhere; }
.notes { white-space: pre-wrap; }
</style>
</head>
<body>
<h1>Case Results</h1>
$body
</body>
</html>
"@ | Set-Content -LiteralPath $index

if (!$NoOpen) { Invoke-Item -LiteralPath $index }
Write-Output $index
