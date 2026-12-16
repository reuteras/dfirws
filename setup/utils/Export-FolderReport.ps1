# Explorer starts this script in Desktop\readwrite. Enumerate before creating
# the report so a scan of readwrite never includes its own output.
param(
    [Parameter(Mandatory)][ValidateSet('inventory', 'sha256', 'duplicates')][string]$Report,
    [Parameter(Mandatory)][string]$Folder
)

$files = @(Get-ChildItem -LiteralPath $Folder -File -Recurse -Force)
$output = Join-Path $PWD "$Report-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv"
$rows = foreach ($file in $files) {
    $row = [ordered]@{
        Path = $file.FullName
        Length = $file.Length
        LastWriteTimeUtc = $file.LastWriteTimeUtc.ToString('o')
    }
    if ($Report -ne 'inventory') {
        $row.Hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    }
    [pscustomobject]$row
}
if ($Report -eq 'duplicates') {
    $rows = $rows | Where-Object Hash | Group-Object Hash |
        Where-Object Count -gt 1 | ForEach-Object Group
}
if ($rows) {
    $rows | Export-Csv -LiteralPath $output -NoClobber -ErrorAction Stop
    Write-Output "Saved $output"
} else {
    Write-Output "No matching files."
}
