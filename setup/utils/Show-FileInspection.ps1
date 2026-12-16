# Native Explorer actions. Read metadata from the path as visible in the sandbox.
param(
    [Parameter(Mandatory)]
    [ValidateSet('Times','Streams','Zone','Permissions','Signature','Hex','Base64','StreamReport')]
    [string]$Action,
    [Parameter(Mandatory)][string]$Path
)

$ErrorActionPreference = 'Stop'
$item = Get-Item -LiteralPath $Path -Force

function Get-NamedStream {
    param([string]$File)
    Get-Item -LiteralPath $File -Force -Stream '*' | Where-Object Stream -ne ':$DATA'
}

switch ($Action) {
    'Times' {
        foreach ($name in 'CreationTime', 'LastWriteTime', 'LastAccessTime') {
            [pscustomobject]@{
                Timestamp = $name
                Local = $item.$name.ToString('o')
                UTC = $item.$name.ToUniversalTime().ToString('o')
            }
        }
    }
    'Permissions' {
        Get-Acl -LiteralPath $Path | Format-List Path, Owner, Group, AccessToString, Sddl
    }
    'Signature' {
        $signature = Get-AuthenticodeSignature -LiteralPath $Path
        $signature | Format-List Path, Status, StatusMessage, SignatureType
        $signature.SignerCertificate | Format-List Subject, Issuer, Thumbprint, NotBefore, NotAfter
    }
    'Streams' {
        $streams = @(Get-NamedStream $Path)
        if (!$streams.Count) { 'No named streams visible in this sandbox.' }
        $streams | Select-Object Stream, Length
    }
    'Zone' {
        if ((Get-NamedStream $Path).Stream -contains 'Zone.Identifier') {
            Get-Content -LiteralPath $Path -Stream Zone.Identifier -TotalCount 100
        } else {
            'No Zone.Identifier stream visible in this sandbox.'
        }
    }
    'Hex' {
        Format-Hex -LiteralPath $Path -Count 256
    }
    'Base64' {
        if ($item.Length -gt 1MB) { throw 'Base64 preview is limited to 1 MiB.' }
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($item.FullName))
    }
    'StreamReport' {
        $output = Join-Path $PWD "streams-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv"
        $files = Get-ChildItem -LiteralPath $Path -File -Recurse -Force -ErrorAction Continue
        $rows = foreach ($file in $files) {
            try {
                foreach ($stream in Get-NamedStream $file.FullName) {
                    [pscustomobject]@{ Path = $file.FullName; Stream = $stream.Stream; Length = $stream.Length; Error = '' }
                }
            } catch {
                [pscustomobject]@{ Path = $file.FullName; Stream = ''; Length = $null; Error = $_.Exception.Message }
            }
        }
        if ($rows) {
            $rows | Export-Csv -LiteralPath $output -NoClobber
            "Saved $output"
        } else {
            'No named streams visible in this sandbox.'
        }
    }
}
