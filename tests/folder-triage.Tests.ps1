BeforeAll {
    $scriptPath = Join-Path $PSScriptRoot '../setup/utils/Export-FolderReport.ps1'
}

Describe 'Folder triage' {
    It 'writes inventory, hashes and duplicates to a single run inside the scanned folder' {
        $folder = Join-Path $TestDrive "Analyst's evidence [1]"
        [IO.Directory]::CreateDirectory("$folder/sub") | Out-Null
        $first = "$folder/évidence.txt"
        $second = "$folder/sub/copy.txt"
        $unique = "$folder/unique.txt"
        [IO.File]::WriteAllText($first, 'abc')
        [IO.File]::WriteAllText($second, 'abc')
        [IO.File]::WriteAllText($unique, '1234')
        $utc = [datetime]::new(2026, 1, 2, 3, 4, 5, [DateTimeKind]::Utc)
        [IO.File]::SetLastWriteTimeUtc($first, $utc)

        Push-Location -LiteralPath $folder
        try {
            $message = & $scriptPath triage $folder
        } finally {
            Pop-Location
        }

        $run = Get-ChildItem -LiteralPath $folder -Directory -Filter 'folder-triage-*'
        @($run).Count | Should -Be 1
        $message | Should -Match ([regex]::Escape($run.FullName))
        $manifest = Get-Content -LiteralPath "$($run.FullName)/run.json" -Raw | ConvertFrom-Json
        $manifest.Status | Should -Be 'Completed'
        $manifest.InputPath | Should -Be $folder
        $manifest.FileCount | Should -Be 3
        $manifest.DuplicateFileCount | Should -Be 2
        ($manifest.Outputs -join ',') | Should -Be 'inventory.csv,sha256.csv,duplicates.csv'

        $inventory = Import-Csv -LiteralPath "$($run.FullName)/inventory.csv"
        ($inventory.Path | Sort-Object) -join ',' | Should -Be ((@($first, $second, $unique) | ForEach-Object {
            (Get-Item -LiteralPath $_).FullName
        } | Sort-Object) -join ',')
        $entry = $inventory | Where-Object Path -EQ (Get-Item -LiteralPath $first).FullName
        $entry.Length | Should -Be '3'
        $entry.LastWriteTimeUtc | Should -Be $utc.ToString('o')

        $hashes = Import-Csv -LiteralPath "$($run.FullName)/sha256.csv"
        $duplicates = Import-Csv -LiteralPath "$($run.FullName)/duplicates.csv"
        $duplicates.Count | Should -Be 2
        $expectedHash = 'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD'
        $duplicates.Hash | Should -Not -Contain ''
        @($duplicates | Where-Object Hash -NE $expectedHash).Count | Should -Be 0
        ($duplicates.Path | Sort-Object) -join ',' | Should -Be (($hashes | Where-Object Hash -EQ $expectedHash |
            Select-Object -ExpandProperty Path | Sort-Object) -join ',')
        ($hashes | Where-Object Length -EQ '4').Hash | Should -Be '03AC674216F3E15C761EE1A5E255F067953623C8B388B4459E13F978D7C846F4'
    }

    It 'writes readable empty reports and rejects an invalid input path' {
        $folder = Join-Path $TestDrive 'empty evidence'
        [IO.Directory]::CreateDirectory($folder) | Out-Null
        Push-Location $TestDrive
        try {
            & $scriptPath triage $folder
            { & $scriptPath triage "$folder/missing" } | Should -Throw
        } finally {
            Pop-Location
        }
        $run = Get-ChildItem -LiteralPath $TestDrive -Directory -Filter 'folder-triage-*'
        @($run).Count | Should -Be 1
        $manifest = Get-Content -LiteralPath "$($run.FullName)/run.json" -Raw | ConvertFrom-Json
        $manifest.FileCount | Should -Be 0
        $manifest.DuplicateFileCount | Should -Be 0
        $manifest.Status | Should -Be 'Completed'
        foreach ($name in $manifest.Outputs) {
            @(Import-Csv -LiteralPath "$($run.FullName)/$name").Count | Should -Be 0
        }
    }
}
