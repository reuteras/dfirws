<#
.SYNOPSIS
    Show and save the source of an encoded script (.vbe or .jse).

.DESCRIPTION
    Decodes with decode-vbe.py from the Didier Stevens Suite and never runs the script.
    JScript.Encode uses the same encoding as VBScript.Encode. The source is saved as
    decoded-<time>.txt in the current folder (Desktop\readwrite from the Explorer menu).

    decode-vbe.py 0.0.2 only works with Python 3 when it reads the script from stdin.
#>
param (
    [Parameter(Mandatory)][string]$Path,
    [string]$Python = 'C:\venv\default\Scripts\python.exe',
    [string]$Decoder = 'C:\Tools\bin\decode-vbe.py'
)

$ErrorActionPreference = 'Stop'
$env:PYTHONIOENCODING = 'utf-8'
$OutputEncoding = [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$encoded = Get-Content -Raw -Encoding latin1 -LiteralPath $Path
$source = ($encoded | & $Python $Decoder) -join "`n"
if ($LASTEXITCODE -ne 0) { throw "decode-vbe.py failed with exit code $LASTEXITCODE." }
if (!$source -or $source -eq 'No encoded script found!') {
    Write-Output 'No encoded script found.'
    exit 1
}
$file = Join-Path (Get-Location) "decoded-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).txt"
[IO.File]::WriteAllText($file, $source)
# The script can hold terminal escape sequences.
Write-Output ($source -replace '[\p{C}-[\r\n\t]]', '?')
Write-Output "`nSaved to $file"
