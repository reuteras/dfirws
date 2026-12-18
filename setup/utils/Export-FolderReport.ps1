# Explorer starts this script in Desktop\readwrite. Enumerate before creating
# the report so a scan of readwrite never includes its own output.
param(
    [Parameter(Mandatory)][ValidateSet('triage', 'inventory', 'sha256', 'duplicates', 'extensions', 'tree', 'empty', 'types', 'mismatch')][string]$Report,
    [Parameter(Mandatory)][string]$Folder,
    [string]$ExifTool = 'C:\Tools\exiftool\exiftool.exe'
)

$output = Join-Path $PWD "$Report-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv"
if ($Report -in 'types', 'mismatch') {
    # Ask for unknown extensions too. A preferred suffix is a triage hint,
    # particularly for container formats with multiple valid extensions.
    $aliases = @{
        jpg = @('jpeg', 'jpe')
        tif = @('tiff')
        htm = @('html')
        mpg = @('mpeg')
    }
    $rows = & $ExifTool -r -ext '*' -csv -FileType -FileTypeExtension -MIMEType $Folder |
        ConvertFrom-Csv | ForEach-Object {
            $actual = [IO.Path]::GetExtension($_.SourceFile).TrimStart('.')
            $expected = $_.FileTypeExtension
            if ($Report -eq 'types' -or ($expected -and $expected -ne '-' -and
                $actual -ne $expected -and $actual -notin $aliases[$expected])) {
                [pscustomobject]@{
                    Path = $_.SourceFile
                    Extension = $actual
                    SuggestedExtension = $expected
                    FileType = $_.FileType
                    MIMEType = $_.MIMEType
                }
            }
        }
    if ($LASTEXITCODE) { Write-Warning 'ExifTool reported errors. Review the messages for skipped files.' }
} elseif ($Report -in 'tree', 'empty') {
    $root = Get-Item -LiteralPath $Folder -Force
    $items = Get-ChildItem -LiteralPath $Folder -Recurse -Force
    if ($Report -eq 'tree') {
        $output = [IO.Path]::ChangeExtension($output, 'txt')
        $lines = foreach ($item in ($items | Sort-Object FullName)) {
            [IO.Path]::GetRelativePath($root.FullName, $item.FullName) + $(if ($item.PSIsContainer) { '/' })
        }
        @($root.FullName) + @($lines) | Out-File -LiteralPath $output -NoClobber -ErrorAction Stop
        Write-Output "Saved $output"
        return
    }
    $rows = foreach ($item in $items) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($item.PSIsContainer) {
            try {
                if (Get-ChildItem -LiteralPath $item.FullName -Force -ErrorAction Stop | Select-Object -First 1) { continue }
            } catch {
                Write-Warning $_
                continue
            }
        } elseif ($item.Length) { continue }
        [pscustomobject]@{ Path = $item.FullName; Directory = $item.PSIsContainer }
    }
} elseif ($Report -eq 'extensions') {
    $rows = Get-ChildItem -LiteralPath $Folder -Recurse -File -Force |
        Group-Object Extension | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{
                Extension = $_.Name
                Count = $_.Count
                Bytes = ($_.Group | Measure-Object Length -Sum).Sum
            }
        }
} else {
    if ($Report -eq 'triage') {
        $ErrorActionPreference = 'Stop'
        $started = [datetime]::UtcNow
        $root = Get-Item -LiteralPath $Folder -Force
        if ($root -isnot [IO.DirectoryInfo]) { throw "Expected a filesystem folder: $Folder" }
    }
    $files = @(Get-ChildItem -LiteralPath $Folder -File -Recurse -Force)
    $rows = @(foreach ($file in $files) {
        $row = [ordered]@{
            Path = $file.FullName
            Length = $file.Length
            LastWriteTimeUtc = $file.LastWriteTimeUtc.ToString('o')
        }
        if ($Report -ne 'inventory') {
            $row.Hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        }
        [pscustomobject]$row
    })
    if ($Report -in 'triage', 'duplicates') {
        $duplicates = @($rows | Where-Object Hash | Group-Object Hash |
            Where-Object Count -gt 1 | ForEach-Object Group)
        if ($Report -eq 'duplicates') { $rows = $duplicates }
    }
    if ($Report -eq 'triage') {
        $runName = "folder-triage-$($started.ToString('yyyyMMddTHHmmssZ'))-$([guid]::NewGuid().ToString('N'))"
        $run = Join-Path $PWD.ProviderPath $runName
        [IO.Directory]::CreateDirectory($run) | Out-Null
        $manifestPath = Join-Path $run 'run.json'
        $manifest = [ordered]@{
            Action = 'Folder triage'
            InputPath = $root.FullName
            StartedUtc = $started.ToString('o')
            Status = 'Partial'
            FileCount = $rows.Count
            DuplicateFileCount = $duplicates.Count
            Outputs = @('inventory.csv', 'sha256.csv', 'duplicates.csv')
        }
        $manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath
        try {
            if ($rows) {
                $rows | Select-Object Path, Length, LastWriteTimeUtc |
                    Export-Csv -LiteralPath (Join-Path $run 'inventory.csv')
                $rows | Export-Csv -LiteralPath (Join-Path $run 'sha256.csv')
            } else {
                '"Path","Length","LastWriteTimeUtc"' | Set-Content -LiteralPath (Join-Path $run 'inventory.csv')
                '"Path","Length","LastWriteTimeUtc","Hash"' | Set-Content -LiteralPath (Join-Path $run 'sha256.csv')
            }
            if ($duplicates) {
                $duplicates | Export-Csv -LiteralPath (Join-Path $run 'duplicates.csv')
            } else {
                '"Path","Length","LastWriteTimeUtc","Hash"' | Set-Content -LiteralPath (Join-Path $run 'duplicates.csv')
            }
        } catch {
            throw "Could not finish saving folder triage to '$run': $_"
        }
        $manifest.Status = 'Completed'
        $manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath
        $destination = $run
        if ($IsWindows -and $Host.UI.SupportsVirtualTerminal -and ![Console]::IsOutputRedirected) {
            $destination = "`e]8;;$(([uri]$destination).AbsoluteUri)`e\$destination`e]8;;`e\"
        }
        Write-Output "Saved reports for $($manifest.FileCount) files ($($manifest.DuplicateFileCount) with matching hashes) to $destination"
        return
    }
}
if ($rows) {
    $rows | Export-Csv -LiteralPath $output -NoClobber -ErrorAction Stop
    Write-Output "Saved $output"
} else {
    Write-Output "No matching files."
}
