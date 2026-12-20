BeforeAll {
    $export = Join-Path $PSScriptRoot '../setup/utils/Export-EvtxRun.ps1'
    $openResults = Join-Path $PSScriptRoot '../setup/utils/Open-CaseResults.ps1'
}

Describe 'EVTX export run' {
    BeforeEach {
        $root = Join-Path $TestDrive "case results [$([guid]::NewGuid().ToString('N'))]"
        [IO.Directory]::CreateDirectory($root) | Out-Null
        $inputFile = Join-Path $root "Analyst's System log.evtx"
        Set-Content -LiteralPath $inputFile 'fixture'
        $parser = Join-Path $root 'fixture-parser.ps1'
    }

    It 'preserves JSONL, a log, and run metadata' {
        @'
if ($args[0] -ne '-o' -or $args[1] -ne 'jsonl' -or $args[2] -ne '--stop-after-one-error' -or
    !(Test-Path -LiteralPath $args[3] -PathType Leaf)) { exit 2 }
'{"Event":{"System":{"EventID":7036,"TimeCreated":{"#attributes":{"SystemTime":"2026-01-02T03:04:05Z"}}}}}'
exit 0
'@ | Set-Content -LiteralPath $parser
        & $export $inputFile -OutputRoot $root -EvtxDump $parser
        $run = Get-ChildItem -LiteralPath $root -Directory
        $manifest = Get-Content -LiteralPath "$($run.FullName)/run.json" -Raw | ConvertFrom-Json
        $manifest.Status | Should -Be 'Completed'
        $manifest.InputPath | Should -Be $inputFile
        $manifest.ExitCode | Should -Be 0
        Test-Path -LiteralPath "$($run.FullName)/export.log" | Should -BeTrue
        $exportedEvent = Get-Content -LiteralPath "$($run.FullName)/events.jsonl" | ConvertFrom-Json
        $exportedEvent.Event.System.EventID | Should -Be 7036
        ([datetimeoffset]$exportedEvent.Event.System.TimeCreated.'#attributes'.SystemTime).UtcDateTime |
            Should -Be ([datetime]::new(2026, 1, 2, 3, 4, 5, [DateTimeKind]::Utc))
    }

    It 'distinguishes a successful empty export from a parser failure with partial output' {
        'exit 0' | Set-Content -LiteralPath $parser
        & $export $inputFile -OutputRoot $root -EvtxDump $parser
        @'
'{"Event":{"System":{"EventID":7036}}}'
Write-Error 'Invalid EVTX record' -ErrorAction Continue
exit 3
'@ | Set-Content -LiteralPath $parser
        { & $export $inputFile -OutputRoot $root -EvtxDump $parser } | Should -Throw '*export.log*'
        $runs = Get-ChildItem -LiteralPath $root -Directory
        $byStatus = @{}
        foreach ($run in $runs) {
            $manifest = Get-Content -LiteralPath "$($run.FullName)/run.json" -Raw | ConvertFrom-Json
            $byStatus[$manifest.Status] = $run.FullName
        }
        $byStatus.Count | Should -Be 2
        (Get-Item -LiteralPath "$($byStatus['No events'])/events.jsonl").Length | Should -Be 0
        (Get-Item -LiteralPath "$($byStatus.Failed)/events.jsonl").Length | Should -BeGreaterThan 0
        Get-Content -LiteralPath "$($byStatus.Failed)/export.log" -Raw | Should -Match 'Invalid EVTX record'
    }
}

Describe 'Case results index' {
    It 'lists both run types, escapes input names, and links only existing local outputs' {
        $root = Join-Path $TestDrive 'case'
        foreach ($name in 'folder triage', 'evtx-export') {
            [IO.Directory]::CreateDirectory("$root/$name") | Out-Null
        }
        @'
{"Action":"Folder triage","InputPath":"folder <b> & files","StartedUtc":"2026-01-01T00:00:00Z","Status":"Completed","Outputs":["inventory.csv","../outside.txt"]}
'@ | Set-Content -LiteralPath "$root/folder triage/run.json"
        @'
{"Action":"EVTX export","InputPath":"sample.evtx","StartedUtc":"2026-01-02T00:00:00Z","Status":"Failed","Outputs":["events.jsonl","export.log"]}
'@ | Set-Content -LiteralPath "$root/evtx-export/run.json"
        'a,b' | Set-Content -LiteralPath "$root/folder triage/inventory.csv"
        'parser failed' | Set-Content -LiteralPath "$root/evtx-export/export.log"
        'outside' | Set-Content -LiteralPath "$root/outside.txt"

        $html = Get-Content -LiteralPath (& $openResults -Root $root -NoOpen) -Raw
        $html | Should -Match 'folder &lt;b&gt; &amp; files'
        $html | Should -Match 'href="folder%20triage/inventory.csv"'
        $html | Should -Match 'href="evtx-export/export.log"'
        $html | Should -Match 'EVTX export.*Failed'
        $html | Should -Not -Match 'outside\.txt|events\.jsonl'
        $html | Should -Match '(?s)EVTX export.*Folder triage'
    }
}
