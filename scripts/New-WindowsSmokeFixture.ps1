<#
.SYNOPSIS
Creates disposable Folder Triage and EVTX inputs for the DFIRWS Windows Sandbox smoke test.
#>
param(
    [string]$OutputRoot = (Join-Path $HOME 'Desktop/readwrite')
)

$ErrorActionPreference = 'Stop'
$root = Get-Item -LiteralPath $OutputRoot -Force
if ($root -isnot [IO.DirectoryInfo]) { throw "Expected a results directory: $OutputRoot" }

# Capture exactly one System record from the disposable sandbox. Use the record ID to
# pin the selection even if a newer record appears before the export.
$sampleEvent = Get-WinEvent -LogName System -MaxEvents 1
$fixtureName = "windows-smoke-$([guid]::NewGuid().ToString('N'))"
$fixture = Join-Path $root.FullName $fixtureName
[IO.Directory]::CreateDirectory($fixture) | Out-Null
$validName = "Analyst's System event.evtx"
$valid = Join-Path $fixture $validName
$PSNativeCommandUseErrorActionPreference = $false
& wevtutil.exe epl System $valid "/q:*[System[EventRecordID=$($sampleEvent.RecordId)]]"
if ($LASTEXITCODE -ne 0) { throw "Could not export the smoke-test System event to '$valid'." }

# Confirm the fixture independently before recording the expected parser output.
$exported = @(Get-WinEvent -Path $valid)
if ($exported.Count -ne 1 -or $exported[0].RecordId -ne $sampleEvent.RecordId) {
    throw "Expected one System record in '$valid'."
}
$invalidName = 'Invalid event log.evtx'
[IO.File]::WriteAllText((Join-Path $fixture $invalidName), 'This is not an EVTX file.')

$evidence = "Analyst's evidence [1]"
$nestedCopy = 'nested/copy.txt'
$evidencePath = Join-Path $fixture $evidence
[IO.Directory]::CreateDirectory((Join-Path $evidencePath 'nested')) | Out-Null
$firstName = 'évidence café.txt'
[IO.File]::WriteAllText((Join-Path $evidencePath $firstName), 'abc')
[IO.File]::WriteAllText((Join-Path $evidencePath $nestedCopy), 'abc')
[IO.File]::WriteAllText((Join-Path $evidencePath 'unique.txt'), '1234')

[ordered]@{
    EvidenceFolder = $evidence
    FileCount = 3
    DuplicateFileCount = 2
    Files = @(
        @{ Path = $firstName; Length = 3; SHA256 = 'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD' }
        @{ Path = $nestedCopy; Length = 3; SHA256 = 'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD' }
        @{ Path = 'unique.txt'; Length = 4; SHA256 = '03AC674216F3E15C761EE1A5E255F067953623C8B388B4459E13F978D7C846F4' }
    )
    EventLog = $validName
    InvalidEventLog = $invalidName
    EventCount = 1
    EventId = $sampleEvent.Id
    EventRecordId = $sampleEvent.RecordId
    TimeCreatedUtc = $sampleEvent.TimeCreated.ToUniversalTime().ToString('o')
} | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $fixture 'expected.json')

Write-Output $fixture
