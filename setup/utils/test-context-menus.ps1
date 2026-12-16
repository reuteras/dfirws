<#
.SYNOPSIS
    Test the dfirws right-click menus inside the sandbox.

.DESCRIPTION
    Reads the dfirws context menu verbs from the registry and checks them in
    three steps:

    1. Registry: lists every verb under
       HKLM:\Software\Classes\SystemFileAssociations\<ext>\shell\dfirws and
       HKLM:\Software\Classes\*\shell\dfirws_all, and reports leftovers from
       the old menus (the "dfirws office" submenu and the lnkfile menu).
    2. Paths: checks that the program each verb starts exists.
    3. Run (-Run): runs each verb against a sample file. Terminal commands are
       run directly in pwsh without Windows Terminal and with a timeout, and
       their output is saved. GUI programs are started, checked to still be
       running after a few seconds and then closed.

    Everything is written under Desktop\readwrite\context-menu-test\: the
    extracted samples in samples\ and for each run a <time>\ folder with
    results.csv, one log file per verb and, in output\, the files the tools
    write (commands that write to readwrite are redirected there). Remove
    context-menu-test\ to clean up. Visual checks (menu placement in
    Explorer, what the GUI programs show) still have to be done by hand.

.PARAMETER Run
    Run every verb that has a sample file. Without it only steps 1 and 2 run.

.PARAMETER Filter
    Only test verbs whose extension or name matches this wildcard, for example
    "*.evtx*" or "*hayabusa*".

.PARAMETER ExpectNone
    Use with WSDFIR_RIGHTCLICK="No": passes when no dfirws verbs are found.

.PARAMETER TimeoutSeconds
    Timeout for each terminal command. Default 180.

.EXAMPLE
    & "$HOME\Documents\tools\utils\test-context-menus.ps1"
    & "$HOME\Documents\tools\utils\test-context-menus.ps1" -Run
    & "$HOME\Documents\tools\utils\test-context-menus.ps1" -Run -Filter "*.pdf*"
    & "$HOME\Documents\tools\utils\test-context-menus.ps1" -ExpectNone
#>
param (
    [switch]$Run,
    [string]$Filter = "*",
    [switch]$ExpectNone,
    [int]$TimeoutSeconds = 180,
    [int]$GuiWaitSeconds = 6
)

$ErrorActionPreference = "Continue"

$READWRITE = "$HOME\Desktop\readwrite"
$SAMPLES = "C:\git\dfirws-sample-files"
$ARCHIVE_PASSWORD = "dfirwsTesting"
$SEVENZIP = "C:\Program Files\7-Zip\7z.exe"
$STAMP = Get-Date -Format "yyyyMMdd-HHmmss"
# Everything the test writes is under $TEST_ROOT, so removing that folder cleans up:
# extracted samples (kept between runs) and one folder per run with the results,
# the logs and, in output\, the files the tools write.
$TEST_ROOT = "$READWRITE\context-menu-test"
$OUT_DIR = "$TEST_ROOT\$STAMP"
$WORK_DIR = "$OUT_DIR\output"
$SAMPLE_DIR = "$TEST_ROOT\samples"

# Sample files per extension, in order of preference. Wildcards are allowed.
# Archives (.zip/.7z) are extracted with the sample password and the first file
# with the wanted extension is used (any file if none has it).
$SAMPLE_MAP = [ordered]@{
    ".evtx"                  = @("C:\git\EVTX-ATTACK-SAMPLES\Credential Access\sysmon_10_lsass_mimikatz_sekurlsa_logonpasswords.evtx")
    ".csv"                   = @("$SAMPLES\CSV\Sample\timeline.csv")
    ".lnk"                   = @("C:\git\DFIRArtifactMuseum\Windows\LNK\Win10\*.lnk")
    ".pf"                    = @("$SAMPLES\Prefetch\Benign-Win10\*.pf", "C:\Windows\Prefetch\*.pf")
    ".automaticDestinations-ms" = @("C:\git\DFIRArtifactMuseum\Windows\JumpLists\Win10\*.automaticDestinations-ms", "C:\git\DFIRArtifactMuseum\Windows\JumpLists\*\*.automaticDestinations-ms")
    ".customDestinations-ms" = @("C:\git\DFIRArtifactMuseum\Windows\JumpLists\Win10\*.customDestinations-ms", "C:\git\DFIRArtifactMuseum\Windows\JumpLists\Win10\*\*.customDestinations-ms", "C:\git\DFIRArtifactMuseum\Windows\JumpLists\*\*.customDestinations-ms")
    ".exe"                   = @("$SAMPLES\NET\Benign-Hello\Hello.exe", "$SAMPLES\EXE\*\*.exe")
    ".dll"                   = @("$SAMPLES\NET\Benign-Hello\HelloLib.dll")
    ".pyc"                   = @("$SAMPLES\PYC\Sample\hello.cpython-311.pyc")
    ".jar"                   = @("$SAMPLES\JAR\RemcosRAT\*.zip")
    ".class"                 = @("C:\git\autopsy_addon_modules\ReportModules\SPAI_Model_Report_Module\SPAI_Model_Report_Module\*.class")
    ".xls"                   = @("$SAMPLES\OLE\Formbook\*.zip")
    ".docm"                  = @("$SAMPLES\DOCM\IcedID\*.zip")
    ".docx"                  = @("$SAMPLES\DOCX\APT28\*.zip")
    ".rtf"                   = @("$SAMPLES\RTF\Sample\ole-package.rtf")
    ".one"                   = @("$SAMPLES\OneNote\*\*.zip")
    ".pdf"                   = @("$SAMPLES\PDF\*\*.pdf", "$SAMPLES\PDF\*\*.zip", "$SAMPLES\PDF\*\*.7z")
    ".msg"                   = @("$SAMPLES\MSG\Trojan\*.zip")
    ".eml"                   = @("$SAMPLES\EML\Sample\test_sample_message.eml")
    ".mbox"                  = @("$SAMPLES\MBOX\Sample\sample.mbox")
    ".pst"                   = @("$SAMPLES\PST\enron\enron.pst")
    ".js"                    = @("$SAMPLES\pcap\pikabot\2024-02-08-TA577-Pikabot-malware-and-artifacts.7z")
    ".msi"                   = @("$SAMPLES\MSI\Unknown\*.zip", "$SAMPLES\MSI\DarkGate\*.7z")
    ".pcap"                  = @("$SAMPLES\pcap\pikabot\*.pcap.7z")
    ".pcapng"                = @("$SAMPLES\pcap\Benign-HTTP\example-http.pcapng")
    ".elf"                   = @("$SAMPLES\ELF\BRICKSTORM\*.7z")
    ".so"                    = @("C:\git\PacketCircle\installer\linux-x86_64\v.0.4.7\packetcircle-ws40.so")
    ".dylib"                 = @("$SAMPLES\MACHO\Benign-radare2\*.dylib")
    ".apk"                   = @("$SAMPLES\APK\Benign-jadx\*.apk")
    ".dex"                   = @("$SAMPLES\APK\Benign-jadx\*.dex")
    ".macho"                 = @("$SAMPLES\MACHO\Predator\*.7z")
    ".sqlite"                = @("$SAMPLES\SQLite\Sample\sample.sqlite")
    ".sqlite3"               = @("$SAMPLES\SQLite\Sample\sample.sqlite3")
    ".db"                    = @("$SAMPLES\SQLite\Sample\sample.db")
    "*"                      = @("$SAMPLES\RTF\Sample\ole-package.rtf")
}

# Verbs that need another sample than the one for their extension
$VERB_SAMPLE_MAP = [ordered]@{
    "pyinstxtractor*" = "$SAMPLES\PYINSTALLER\Benign-Hello\hello_pyinstaller.exe"
}

$resolvedSamples = @{}

function Expand-SampleArchive {
    param([string]$Archive, [string]$Extension)

    $target = Join-Path $SAMPLE_DIR ([IO.Path]::GetFileNameWithoutExtension($Archive))
    if (-not (Test-Path $target)) {
        New-Item -ItemType Directory -Force -Path $target | Out-Null
        & $SEVENZIP x -y "-p$ARCHIVE_PASSWORD" "-o$target" $Archive 2>&1 | Out-Null
        # Nested archives such as file.pcap.7z inside a zip
        Get-ChildItem -Path $target -Recurse -File -Include *.zip, *.7z |
            ForEach-Object { & $SEVENZIP x -y "-p$ARCHIVE_PASSWORD" "-o$($_.DirectoryName)" $_.FullName 2>&1 | Out-Null }
    }
    $files = Get-ChildItem -Path $target -Recurse -File | Where-Object { $_.Extension -notin @(".zip", ".7z") }
    $match = $files | Where-Object { $_.Name -like "*$Extension" } | Select-Object -First 1
    if (-not $match -and $Extension -eq ".elf") {
        $match = $files | Where-Object { $_.Extension -eq "" } | Select-Object -First 1
    }
    if (-not $match -and $Extension -eq ".macho") {
        $match = $files | Where-Object { $_.Extension -in @("", ".macho", ".dylib") } | Select-Object -First 1
    }
    if (-not $match -and $Extension -ne ".js") {
        $match = $files | Select-Object -First 1
    }
    if ($match) { return $match.FullName }
    return $null
}

function Get-SampleFile {
    param([string]$Extension)

    if ($resolvedSamples.ContainsKey($Extension)) { return $resolvedSamples[$Extension] }
    # Small local fixtures also exercise the literal argument handling.
    $textSamples = @{
        ".json" = '{"case":1}'
        ".jsonl" = '{"case":1}'
        ".ndjson" = '{"case":1}'
        ".yaml" = "case: 1"
        ".yml" = "case: 1"
        ".xml" = "<case>1</case>"
        ".toml" = "case = 1"
    }
    if ($textSamples.ContainsKey($Extension)) {
        $file = Join-Path $OUT_DIR "Analyst's sample $Extension"
        Set-Content -LiteralPath $file -Value $textSamples[$Extension]
        $resolvedSamples[$Extension] = $file
        return $file
    }
    if ($Extension -in @(".zip", ".7z")) {
        $file = Join-Path $OUT_DIR "archive$Extension"
        & $SEVENZIP a $file (Get-SampleFile ".json") | Out-Null
        if ($LASTEXITCODE -ne 0) { return $null }
        $resolvedSamples[$Extension] = $file
        return $file
    }
    $result = $null
    $keys = @($SAMPLE_MAP.Keys)
    $key = $keys | Where-Object { $_ -eq $Extension } | Select-Object -First 1
    if (-not $key) {
        # Office variants: benign oletools samples, or a renamed copy of the .docx sample
        $variant = "$SAMPLES\Office\Benign-oletools\embedded-simple-2007$Extension"
        if (Test-Path -LiteralPath $variant) {
            $resolvedSamples[$Extension] = $variant
            return $variant
        }
        $office = @(".doc", ".dot", ".dotm", ".dotx", ".xlsm", ".xlsx", ".xlt", ".xltm", ".xltx", ".ppt", ".pptm", ".pptx", ".pot", ".potm", ".potx", ".xlsb")
        if ($Extension -in $office) {
            $base = Get-SampleFile -Extension ".docx"
            if ($base) {
                $copy = Join-Path $SAMPLE_DIR ("renamed-sample" + $Extension)
                Copy-Item -Force $base $copy
                $result = $copy
            }
        }
        $resolvedSamples[$Extension] = $result
        return $result
    }
    foreach ($pattern in $SAMPLE_MAP[$key]) {
        $candidate = Get-ChildItem -Path $pattern -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $candidate) { continue }
        if ($candidate.Extension -in @(".zip", ".7z") -and $Extension -notin @(".zip", ".7z")) {
            $result = Expand-SampleArchive -Archive $candidate.FullName -Extension $Extension
        } else {
            $result = $candidate.FullName
        }
        if ($result) { break }
    }
    $resolvedSamples[$Extension] = $result
    return $result
}

function Get-MenuVerb {
    $verbs = @()
    $roots = @()
    $roots += Get-ChildItem -Path "HKLM:\Software\Classes\SystemFileAssociations" -ErrorAction SilentlyContinue |
        ForEach-Object { [PSCustomObject]@{ Extension = $_.PSChildName; Key = "$($_.PSPath)\shell\dfirws\shell" } }
    $roots += [PSCustomObject]@{ Extension = "*"; Key = "HKLM:\Software\Classes\*\shell\dfirws_all\shell" }

    foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root.Key)) { continue }
        foreach ($verbKey in Get-ChildItem -LiteralPath $root.Key) {
            $commandKey = Join-Path $verbKey.PSPath "command"
            $command = (Get-ItemProperty -LiteralPath $commandKey -ErrorAction SilentlyContinue).'(default)'
            $label = (Get-ItemProperty -LiteralPath $verbKey.PSPath -ErrorAction SilentlyContinue).MUIVerb
            if (-not $label) { $label = $verbKey.PSChildName }
            $verbs += [PSCustomObject]@{
                Extension = $root.Extension
                Name      = $label
                Command   = $command
            }
        }
    }
    return $verbs
}

# Splits a menu command into the program and how it should be run.
function Get-CommandPlan {
    param([string]$Command)

    if ($Command -match '-CommandWithArgs "([^"]+)" "%1"$') {
        $inner = $Matches[1]
        $program = if ($inner -match "^& '([^']+)'") { $Matches[1] } else { ($inner -split '\s+')[0] }
        return [PSCustomObject]@{ Kind = "terminal"; Program = $program; Inner = $inner }
    }
    if ($Command -match '-Command\s+(.+)$') {
        $inner = $Matches[1]
        $program = ($inner -replace "^\s*['`"]?", "") -split "['`"]?\s" | Select-Object -First 1
        return [PSCustomObject]@{ Kind = "terminal"; Program = $program; Inner = $inner }
    }
    if ($Command -match '^\s*"([^"]+)"\s*(.*)$') {
        return [PSCustomObject]@{ Kind = "gui"; Program = $Matches[1]; Inner = $Matches[2] }
    }
    $parts = $Command -split '\s+', 2
    return [PSCustomObject]@{ Kind = "gui"; Program = $parts[0]; Inner = $(if ($parts.Count -gt 1) { $parts[1] } else { "" }) }
}

function Test-ProgramPath {
    param([string]$Program)

    if (-not $Program) { return $false }
    if (Test-Path -LiteralPath $Program) { return $true }
    return [bool](Get-Command $Program -ErrorAction SilentlyContinue)
}

function Stop-ProcessTree {
    param([int]$ProcessId)

    & taskkill.exe /T /F /PID $ProcessId 2>&1 | Out-Null
}

# Programs started from the menus: anything under C:\Tools or C:\venv, and Java
# (jd-gui and msgviewer start javaw and exit, PSTWalker opens a license window).
function Get-ToolProcessId {
    @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Id -ne $PID -and (
                $_.ProcessName -in @("java", "javaw") -or
                ($_.Path -and ($_.Path -like "C:\Tools\*" -or $_.Path -like "C:\venv\*" -or $_.Path -like "C:\Program Files\TimelineExplorer\*")))
        } | ForEach-Object { $_.Id })
}

function Stop-NewToolProcess {
    param([int[]]$Before)

    $new = @(Get-ToolProcessId | Where-Object { $_ -notin $Before })
    foreach ($id in $new) { Stop-ProcessTree -ProcessId $id }
    return $new.Count
}

function Get-OutputEntry {
    @(Get-ChildItem -LiteralPath $WORK_DIR -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
}

# Menu commands write to readwrite (their working directory, or a full path in
# the command). Send that output to $WORK_DIR instead.
function ConvertTo-TestCommand {
    param([string]$Command)

    return $Command -replace [regex]::Escape($READWRITE), $WORK_DIR.Replace('$', '$$')
}

# Tools whose exit code reports what they found, not whether they worked.
$INFO_EXIT_CODES = @("mraptor.exe", "oledump.py", "olevba.exe", "oleid.exe", "rtfobj.exe", "onedump.py", "pdfid.py", "box-js.cmd")

function Invoke-TerminalVerb {
    param([string]$Program, [string]$Inner, [string]$Sample, [string]$LogFile)

    $toolsBefore = Get-ToolProcessId
    $filesBefore = Get-OutputEntry
    $commandLine = ConvertTo-TestCommand -Command $Inner
    $parameters = if ($Inner.Contains('$args[0]')) {
        '-CommandWithArgs "{0}" "{1}"' -f $commandLine, $Sample
    } else {
        "-Command " + $commandLine.Replace("%1", $Sample.Replace("'", "''"))
    }
    $process = Start-Process -FilePath "C:\Program Files\PowerShell\7\pwsh.exe" `
        -ArgumentList @("-NoProfile", "-NonInteractive", $parameters) `
        -WorkingDirectory $WORK_DIR -RedirectStandardOutput $LogFile `
        -RedirectStandardError "$LogFile.err" -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
        Stop-ProcessTree -ProcessId $process.Id
        Stop-NewToolProcess -Before $toolsBefore | Out-Null
        return "TIMEOUT"
    }
    # Programs that open a window from the terminal return at once
    if ((Get-Item $LogFile).Length -eq 0) { Start-Sleep -Seconds $GuiWaitSeconds }
    $started = Stop-NewToolProcess -Before $toolsBefore
    $newFiles = @(Get-OutputEntry | Where-Object { $_ -notin $filesBefore }).Count
    $size = (Get-Item $LogFile).Length + (Get-Item "$LogFile.err").Length

    if ($process.ExitCode -ne 0) {
        if ((Split-Path -Leaf $Program) -in $INFO_EXIT_CODES -and (Get-Item $LogFile).Length -gt 0) {
            return "OK (exit $($process.ExitCode))"
        }
        return "FAIL (exit $($process.ExitCode))"
    }
    if ($size -gt 0) { return "OK" }
    if ($newFiles -gt 0) { return "OK (files)" }
    if ($started -gt 0) { return "OK (started)" }
    return "WARN (no output)"
}

function Invoke-GuiVerb {
    param([string]$Program, [string]$Arguments, [string]$Sample)

    $toolsBefore = Get-ToolProcessId
    $argumentLine = (ConvertTo-TestCommand -Command $Arguments).Replace("%1", $Sample)
    $process = Start-Process -FilePath $Program -ArgumentList $argumentLine -WorkingDirectory $WORK_DIR -PassThru
    Start-Sleep -Seconds $GuiWaitSeconds
    $exited = $process.HasExited
    $started = Stop-NewToolProcess -Before $toolsBefore
    if (-not $exited) {
        Stop-ProcessTree -ProcessId $process.Id
        return "OK (started)"
    }
    if ($process.ExitCode -ne 0) { return "FAIL (exit $($process.ExitCode))" }
    # Launchers such as jd-gui.exe start Java and exit
    if ($started -gt 0) { return "OK (started)" }
    return "WARN (exited at once)"
}

New-Item -ItemType Directory -Force -Path $WORK_DIR | Out-Null

# Step 1: registry
$verbs = @(Get-MenuVerb | Where-Object { $_.Extension -like $Filter -or $_.Name -like $Filter })
Write-Output "Found $($verbs.Count) dfirws menu verbs on $(@($verbs.Extension | Sort-Object -Unique).Count) extensions."

$problems = 0
if ($ExpectNone) {
    if ($verbs.Count -eq 0) {
        Write-Output "OK: no dfirws menus, as expected with WSDFIR_RIGHTCLICK=No."
    } else {
        Write-Output "FAIL: dfirws menus found although WSDFIR_RIGHTCLICK=No:"
        $verbs | Format-Table Extension, Name -AutoSize | Out-String | Write-Output
        $problems++
    }
    exit $problems
}

$oldOffice = Get-ChildItem -Path "HKLM:\Software\Classes\SystemFileAssociations\*\shell" -ErrorAction SilentlyContinue |
    Where-Object { (Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue).MUIVerb -eq "dfirws office" }
if ($oldOffice) {
    Write-Output "FAIL: the old 'dfirws office' submenu is still present on $(@($oldOffice).Count) extensions."
    $problems++
}
if (Test-Path "HKLM:\Software\Classes\lnkfile\shell\lnk") {
    Write-Output "FAIL: the old lnkfile menu (lnkfile\shell\lnk) is still present."
    $problems++
}

# Step 2 and 3: paths and runs
$results = @()
$index = 0
foreach ($verb in ($verbs | Sort-Object Extension, Name)) {
    $index++
    $plan = Get-CommandPlan -Command $verb.Command
    $pathOk = Test-ProgramPath -Program $plan.Program
    $status = if ($pathOk) { "PATH OK" } else { "MISSING PROGRAM" }
    $sample = ""
    $log = ""

    if ($Run -and $pathOk) {
        $override = $VERB_SAMPLE_MAP.Keys | Where-Object { $verb.Name -like $_ } | Select-Object -First 1
        if ($override -and (Test-Path -LiteralPath $VERB_SAMPLE_MAP[$override])) {
            $sample = $VERB_SAMPLE_MAP[$override]
        } else {
            $sample = Get-SampleFile -Extension $verb.Extension
        }
        if (-not $sample) {
            $status = "SKIP (no sample)"
        } else {
            $safeName = ("{0:000}_{1}_{2}" -f $index, $verb.Extension.TrimStart("."), $verb.Name) -replace '[^A-Za-z0-9_.-]', '_'
            Write-Output "[$index/$($verbs.Count)] $($verb.Extension) $($verb.Name)"
            if ($plan.Kind -eq "terminal") {
                $log = Join-Path $OUT_DIR "$safeName.log"
                $status = Invoke-TerminalVerb -Program $plan.Program -Inner $plan.Inner -Sample $sample -LogFile $log
            } else {
                $status = Invoke-GuiVerb -Program $plan.Program -Arguments $plan.Inner -Sample $sample
            }
        }
    }

    if ($status -like "FAIL*" -or $status -eq "MISSING PROGRAM") { $problems++ }
    $results += [PSCustomObject]@{
        Extension = $verb.Extension
        Name      = $verb.Name
        Kind      = $plan.Kind
        Status    = $status
        Program   = $plan.Program
        Sample    = $sample
        Log       = $log
        Command   = $verb.Command
    }
}

$results | Export-Csv -NoTypeInformation -Encoding utf8 -Path "$OUT_DIR\results.csv"
$results | Format-Table Extension, Name, Kind, Status -AutoSize | Out-String -Width 200 | Write-Output
$results | Group-Object { ($_.Status -split ' ')[0] } | Sort-Object Name |
    ForEach-Object { Write-Output ("{0,-10} {1}" -f $_.Name, $_.Count) }
Write-Output "Results: $OUT_DIR\results.csv"
if ($Run) {
    Write-Output "Not checked by this script: menu placement in Explorer (WSDFIR_CLASSIC_MENU), what GUI programs show, and the files in $WORK_DIR."
}
Write-Output "Remove $TEST_ROOT to clean up after testing."
exit $problems
