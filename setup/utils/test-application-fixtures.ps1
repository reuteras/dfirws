# Run the offline command-line smoke tests for the installed release tools.
$ErrorActionPreference = 'Stop'

function Invoke-FixtureTool {
    param([string]$Executable, [string[]]$Arguments, [string]$RunDirectory)

    $process = Start-Process -FilePath $Executable -ArgumentList $Arguments -WorkingDirectory $RunDirectory -PassThru -NoNewWindow `
        -RedirectStandardOutput (Join-Path $RunDirectory 'stdout.txt') `
        -RedirectStandardError (Join-Path $RunDirectory 'stderr.txt')
    # The sandbox runs this in Windows PowerShell 5.1, where ExitCode stays empty
    # unless the process handle was opened before the process exited.
    $null = $process.Handle
    try {
        if (-not $process.WaitForExit(90000)) {
            Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
            throw "Timed out after 90 seconds."
        }
        if ($process.ExitCode -ne 0) { throw "Exited with code $($process.ExitCode)." }
    } finally {
        $process.Dispose()
    }
}

$metadataPath = 'C:\downloads\dfirws\tools_release.json'
if (-not (Test-Path -LiteralPath $metadataPath -PathType Leaf)) { return }
$installed = (Get-Content -LiteralPath $metadataPath -Raw | ConvertFrom-Json).Tools.Name
$fixtureRoot = Join-Path $PSScriptRoot 'fixtures'
$runRoot = Join-Path 'C:\log' ("application-fixtures-" + (Get-Date -Format 'yyyyMMdd-HHmmss-fffffff'))
$failed = $false

foreach ($name in 'OneDriveExplorer', 'QELP') {
    if ($name -notin $installed) { continue }
    $runDirectory = (New-Item -ItemType Directory -Path (Join-Path $runRoot $name) -Force).FullName
    $output = Join-Path $runDirectory 'output'
    try {
        if ($name -eq 'OneDriveExplorer') {
            $database = Join-Path $fixtureRoot 'onedrive\SyncEngineDatabase.db'
            $before = (Get-FileHash -LiteralPath $database).Hash
            Invoke-FixtureTool -Executable 'C:\Tools\OneDriveExplorer\OneDriveExplorer.exe' -RunDirectory $runDirectory -Arguments @(
                '--SYNC_ENGINE', ('"{0}"' -f $database), '--csv', '--json', '--output-dir', ('"{0}"' -f $output)
            )
            # The file name starts with the account name, which comes from the folder of the database.
            $csvFiles = @(Get-ChildItem -LiteralPath $output -Filter '*_OneDrive.csv' -File)
            if ($csvFiles.Count -ne 1) { throw "Expected one CSV file, found $($csvFiles.Count)." }
            # The OneDriveExplorer CSV starts with a JSON metadata comment.
            $csv = @(Get-Content -LiteralPath $csvFiles[0].FullName |
                Select-Object -Skip 1 | ConvertFrom-Csv)
            if ('hello.txt' -notin $csv.Name -or 'Documents' -notin $csv.Name) {
                throw 'CSV is missing the synthetic file or folder.'
            }
            $jsonFiles = @(Get-ChildItem -LiteralPath $output -Filter '*.json' -File)
            $matchingJson = foreach ($file in $jsonFiles) {
                $json = Get-Content -LiteralPath $file.FullName -Raw
                $null = ConvertFrom-Json -InputObject $json
                if ($json.Contains('"Documents"') -and $json.Contains('"hello.txt"')) { $file }
            }
            if (-not $matchingJson) { throw 'JSON is missing the synthetic file or folder.' }
            if ((Get-FileHash -LiteralPath $database).Hash -ne $before) { throw 'The input database changed.' }
        } else {
            $inputDirectory = Join-Path $fixtureRoot 'qelp'
            Invoke-FixtureTool -Executable 'C:\Tools\bin\QELP.exe' -RunDirectory $runDirectory -Arguments @(
                ('"{0}"' -f $inputDirectory), ('"{0}"' -f $output), '-l', 'qelp.log'
            )
            $results = Join-Path $output 'synthetic-esxi.tgz_results'
            if (-not (Test-Path -LiteralPath (Join-Path $results 'hostd.csv') -PathType Leaf)) {
                throw 'hostd.csv was not produced.'
            }
            $timeline = @(Import-Csv -LiteralPath (Join-Path $results 'Timeline.csv'))
            if ($timeline.Count -ne 2 -or
                $timeline[0].Timestamp -ne '2026-12-19T10:00:00.000Z' -or $timeline[0].'Access Type' -ne 'Logon' -or
                $timeline[1].Timestamp -ne '2026-12-19T10:01:00.000Z' -or $timeline[1].'Access Type' -ne 'Logoff') {
                throw 'Timeline.csv did not contain the expected logon and logoff rows.'
            }
        }
        Write-SynchronizedLog "SUCCESS: $name offline fixture verification. Output: $runDirectory"
    } catch {
        Write-SynchronizedLog "ERROR: $name offline fixture verification failed. $_ Output: $runDirectory"
        $failed = $true
    }
}

if ($failed) { exit 1 }
