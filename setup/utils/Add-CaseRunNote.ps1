param(
    [Parameter(Mandatory, Position = 0)][string]$Run,
    [Parameter(Mandatory, Position = 1)][ValidateNotNullOrWhiteSpace()][string]$Note
)

$ErrorActionPreference = 'Stop'
$directory = Get-Item -LiteralPath $Run -Force
if ($directory -isnot [IO.DirectoryInfo] -or
    ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
    !(Test-Path -LiteralPath (Join-Path $directory.FullName 'run.json') -PathType Leaf)) {
    throw "Expected a DFIRWS run folder: $Run"
}

$notes = Join-Path $directory.FullName 'notes.txt'
$existing = Get-Item -LiteralPath $notes -Force -ErrorAction SilentlyContinue
if ($existing -and ($existing.PSIsContainer -or ($existing.Attributes -band [IO.FileAttributes]::ReparsePoint))) {
    throw "Cannot append a run note to '$notes'."
}
$timestamp = [datetime]::UtcNow.ToString('o')
Add-Content -LiteralPath $notes -Value "[$timestamp]`n$($Note.Trim())`n"
Write-Output "Note saved to $notes"
