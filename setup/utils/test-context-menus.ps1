<#
.SYNOPSIS
    Test the dfirws right-click menus inside the sandbox.

.DESCRIPTION
    Reads the dfirws context menu verbs from the registry and checks them in
    three steps:

    1. Registry: lists every verb under
       HKLM:\Software\Classes\SystemFileAssociations\<ext>\shell\dfirws and
       HKLM:\Software\Classes\*\shell\dfirws_all and dfirws_all_<group>,
       including nested groups. Also checks Hash and Folder actions, menus
       with more than the 16 entries Explorer shows, and leftovers from
       the old menus (the "dfirws office" submenu and the lnkfile menu).
    2. Paths: checks that the program each verb starts exists.
    3. Run (-Run): runs each verb against a sample file. Terminal commands are
       run directly in pwsh without Windows Terminal and with a timeout, and
       their output is saved. GUI programs are started, checked to still be
       running after a few seconds and then closed.

    In manual mode, everything is written under Desktop\readwrite\context-menu-test\: the
    extracted samples in samples\ and for each run a <time>\ folder with
    results.csv, one log file per verb and, in output\, the files the tools
    write (commands that write to readwrite are redirected there). Remove
    context-menu-test\ to clean up. Visual checks (menu placement in
    Explorer, what the GUI programs show) still have to be done by hand.

.PARAMETER Run
    Run every verb that has a sample file. Without it only steps 1 and 2 run.

.PARAMETER CheckSamples
    Resolve samples and record availability without running menu actions.
    This may create fixtures and unpack sample archives with 7-Zip.

.PARAMETER Filter
    Only test verbs whose extension, group or name matches this wildcard, for example
    "*.evtx*" or "*hayabusa*".

.PARAMETER Automated
    Offline verification only. Use local temporary storage and benign fixtures,
    compare registrations with the imported fragments and export results to C:\log.
    For each terminal verb that does not pass, its log and the files it wrote
    (up to 10 MB each) are copied to C:\log\context-menu-logs\.

.PARAMETER AllowMissingOnDemand
    Use with -Automated: menus for tools installed on demand may be missing.
    For a sandbox where install_all.ps1 has not run.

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
[CmdletBinding(DefaultParameterSetName = "Run")]
param (
    [Parameter(ParameterSetName = "Run")][switch]$Run,
    [Parameter(ParameterSetName = "Samples")][switch]$CheckSamples,
    [string]$Filter = "*",
    [switch]$ExpectNone,
    [switch]$Automated,
    [switch]$AllowMissingOnDemand,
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
if ($Automated) { $TEST_ROOT = "$env:TEMP\context-menu-test" }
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

# Harmless files only: generated samples (Sample and Benign-* folders), test data
# from other projects and forensic artifacts from clean systems. Automated
# verification uses nothing else, so it never extracts the malware archives or
# uses the wildcard executable fallback. Manual runs try these after the
# entries above.
$MUSEUM = "C:\git\DFIRArtifactMuseum\Windows"
$DISK = "$SAMPLES\DISK\Benign-dfvfs"
$BENIGN_SAMPLE_MAP = [ordered]@{
    ".evtx"                  = $SAMPLE_MAP[".evtx"]
    ".csv"                   = $SAMPLE_MAP[".csv"]
    ".lnk"                   = $SAMPLE_MAP[".lnk"]
    ".pf"                    = $SAMPLE_MAP[".pf"]
    ".automaticDestinations-ms" = $SAMPLE_MAP[".automaticDestinations-ms"]
    ".customDestinations-ms" = $SAMPLE_MAP[".customDestinations-ms"]
    ".exe"                   = @("$SAMPLES\NET\Benign-Hello\Hello.exe")
    ".dll"                   = $SAMPLE_MAP[".dll"]
    ".sys"                   = @("$env:SystemRoot\System32\drivers\null.sys")
    ".res"                   = @("C:\git\IDR\Idr.res")
    ".pyc"                   = $SAMPLE_MAP[".pyc"]
    ".jar"                   = @("C:\Tools\lib\msgviewer.jar")
    ".class"                 = $SAMPLE_MAP[".class"]
    ".rtf"                   = $SAMPLE_MAP[".rtf"]
    ".one"                   = @("C:\git\one-extract\tests\files\example.one")
    ".pdf"                   = @("$SAMPLES\PDF\Sample\sample.pdf")
    ".msg"                   = @("$SAMPLES\MSG\Benign-poi\quick.msg")
    ".eml"                   = $SAMPLE_MAP[".eml"]
    ".mbox"                  = $SAMPLE_MAP[".mbox"]
    ".pst"                   = $SAMPLE_MAP[".pst"]
    # No harmless OST sample yet. The PST checks that the menu command works, not OST parsing.
    ".ost"                   = $SAMPLE_MAP[".pst"]
    ".js"                    = @("$SAMPLES\JS\Sample\sample.js")
    ".msi"                   = @("C:\downloads\7zip.msi")
    ".pcap"                  = @("$SAMPLES\pcap\Benign-HTTP\example-http.pcap")
    ".pcapng"                = $SAMPLE_MAP[".pcapng"]
    ".cap"                   = @("$SAMPLES\pcap\Benign-HTTP\example-http.cap")
    ".scap"                  = @("$SAMPLES\SCAP\Benign-falco\curl_google.scap")
    ".etl"                   = @("C:\git\EVTX-ATTACK-SAMPLES\Credential Access\etw_ad_netlogon_provider_zerologon_mimikatz.etl")
    ".elf"                   = @("C:\Tools\hashcat\extra\fpga\zc706-sdboot\fsbl.elf", $SAMPLE_MAP[".so"][0])
    ".so"                    = $SAMPLE_MAP[".so"]
    ".dylib"                 = $SAMPLE_MAP[".dylib"]
    ".macho"                 = $SAMPLE_MAP[".dylib"]
    ".apk"                   = $SAMPLE_MAP[".apk"]
    ".dex"                   = $SAMPLE_MAP[".dex"]
    ".sqlite"                = $SAMPLE_MAP[".sqlite"]
    ".sqlite3"               = $SAMPLE_MAP[".sqlite3"]
    ".db"                    = $SAMPLE_MAP[".db"]
    ".parquet"               = @("$SAMPLES\PARQUET\Sample\sample.parquet")
    ".ds_store"              = @("C:\git\cutterref\sources\.DS_Store")
    ".edb"                   = @("$MUSEUM\WindowsSearchDB\Win10\APTSimulatorVM\Clean\Windows.edb")
    ".mft"                   = @("$MUSEUM\NTFSArtifacts\MFT\Unknown\NIST\DFR-16\`$MFT")
    ".bin"                   = @("$MUSEUM\NTFSArtifacts\J\Server2022\APTSimulatorVM\`$J")
    ".dat"                   = @("$MUSEUM\Amcache\Win2012R2\StolenSzechuan\Amcache.hve")
    ".hiv"                   = @("$MUSEUM\Amcache\Win2012R2\StolenSzechuan\Amcache.hve")
    ".hve"                   = @("$MUSEUM\Amcache\Win2012R2\StolenSzechuan\Amcache.hve")
    ".asc"                   = @("$SAMPLES\GPG\Sample\message.txt.asc")
    ".sig"                   = @("$SAMPLES\GPG\Sample\message.txt.sig")
    ".pgp"                   = @("$SAMPLES\GPG\Sample\message.txt.pgp")
    ".gpg"                   = @("$SAMPLES\GPG\Sample\message.txt.gpg")
    ".kml"                   = @("$SAMPLES\KML\Sample\sample.kml")
    ".kmz"                   = @("$SAMPLES\KML\Sample\sample.kmz")
    ".bmp"                   = @("$SAMPLES\IMAGE\Sample\qr.bmp")
    ".gif"                   = @("$SAMPLES\IMAGE\Sample\qr.gif")
    ".ico"                   = @("$SAMPLES\IMAGE\Sample\qr.ico")
    ".jpeg"                  = @("$SAMPLES\IMAGE\Sample\qr.jpeg")
    ".jpg"                   = @("$SAMPLES\IMAGE\Sample\qr.jpg")
    ".png"                   = @("$SAMPLES\IMAGE\Sample\qr.png")
    ".tiff"                  = @("$SAMPLES\IMAGE\Sample\qr.tiff")
    ".webp"                  = @("$SAMPLES\IMAGE\Sample\qr.webp")
    ".aiff"                  = @("$SAMPLES\AUDIO\Sample\tone.aiff")
    ".flac"                  = @("$SAMPLES\AUDIO\Sample\tone.flac")
    ".mp3"                   = @("$SAMPLES\AUDIO\Sample\tone.mp3")
    ".ogg"                   = @("$SAMPLES\AUDIO\Sample\tone.ogg")
    ".wav"                   = @("$SAMPLES\AUDIO\Sample\tone.wav")
    ".cart"                  = @("$SAMPLES\CART\Sample\sample.txt.cart")
    ".encrypted"             = @("$SAMPLES\ENCRYPTED\Sample\partly-encrypted.docx.encrypted")
    ".ipynb"                 = @("$SAMPLES\NOTEBOOK\Sample\sample.ipynb")
    ".md"                    = @("$SAMPLES\MARKDOWN\Sample\slides.md")
    ".obj"                   = @("$SAMPLES\OBJ\Sample\sample.obj")
    ".lib"                   = @("$SAMPLES\OBJ\Sample\sample.lib")
    ".avi"                   = @("$SAMPLES\VIDEO\Sample\test.avi")
    ".mkv"                   = @("$SAMPLES\VIDEO\Sample\test.mkv")
    ".mov"                   = @("$SAMPLES\VIDEO\Sample\test.mov")
    ".mp4"                   = @("$SAMPLES\VIDEO\Sample\test.mp4")
    ".tar"                   = @("$SAMPLES\ARCHIVE\Sample\sample.tar")
    ".gz"                    = @("$SAMPLES\ARCHIVE\Sample\sample.txt.gz")
    ".bz2"                   = @("$SAMPLES\ARCHIVE\Sample\sample.txt.bz2")
    ".xz"                    = @("$SAMPLES\ARCHIVE\Sample\sample.txt.xz")
    ".zst"                   = @("$SAMPLES\ARCHIVE\Sample\sample.txt.zst")
    ".cab"                   = @("$SAMPLES\ARCHIVE\Sample\sample.cab")
    ".iso"                   = @("$SAMPLES\ARCHIVE\Sample\sample.iso")
    ".rar"                   = @("$MUSEUM\Prefetch\Win10\*\*.rar")
    ".dd"                    = @("$DISK\ntfs-disk.dd")
    ".img"                   = @("$DISK\ntfs-disk.dd")
    ".raw"                   = @("$DISK\ntfs-disk.dd")
    ".001"                   = @("$DISK\ntfs-partition.001")
    ".vmdk"                  = @("$DISK\ntfs-disk.vmdk")
    ".qcow2"                 = @("$DISK\ntfs-disk.qcow2")
    ".vdi"                   = @("$DISK\ntfs-disk.vdi")
    ".vhd"                   = @("$DISK\ntfs-disk.vhd")
    ".vhdx"                  = @("$DISK\ntfs-disk.vhdx")
    ".e01"                   = @("$SAMPLES\DISK\Benign-dfvfs-E01\ntfs-ewf.E01")
    "*"                      = $SAMPLE_MAP["*"]
}

# Verbs that need another sample than the one for their extension. The first
# existing path is used; an empty list means no harmless sample exists.
$VERB_SAMPLE_MAP = [ordered]@{
    "Thumbcache Viewer" = @("$SAMPLES\Thumbcache\Benign\thumbcache_96.db", "$MUSEUM\Thumbcache\Win10\RathbunVM\thumbcache_96.db")
    "pyinstxtractor*" = @("$SAMPLES\PYINSTALLER\Benign-Hello\hello_pyinstaller.exe")
    # pcode2code fails on a file without VBA, so give it one that has macros.
    "pcode2code*" = @("$SAMPLES\Office\Benign-oletools\sample_with_vba.ppt")
    # INDXRipper reads an NTFS volume, not a disk with a partition table.
    "INDXRipper*" = @("$DISK\ntfs-partition.001")
    # MemProcFS needs a memory image, and the only one in the samples is malware.
    "MemProcFS*" = @()
    # capa analyzes executables. The "*" menu would otherwise get a JSON file.
    "capa" = @("$SAMPLES\NET\Benign-Hello\Hello.exe")
    # .dot is also a Word template. A value starting with "." means the fixture for that extension.
    "Graphviz*" = @(".gv")
    "Sigma (validate rule)" = @("C:\git\sigma\rules\windows\process_creation\proc_creation_win_7zip_password_compression.yml")
    # Defender's database is encrypted. An ordinary SQLite file gives exit code 0 and empty reports.
    "Defender (parse mpenginedb.db)" = @("$MUSEUM\WindowsDefenderMpengineDB\Win10\StolenSzechuan\mpenginedb.db")
    "Defender (folder containing mpenginedb.db)" = @("$MUSEUM\WindowsDefenderMpengineDB\Win10\StolenSzechuan")
    # speakeasy cannot emulate .NET programs and binlex does not read ARM code.
    "speakeasy*" = @("C:\Tools\bin\recbin.exe")
    "binlex*" = @("C:\git\PacketCircle\installer\linux-x86_64\v.0.4.7\packetcircle-ws40.so")
    # Tools written in Go, and a tool that is packed with UPX.
    "redress*" = @("C:\Tools\GoReSym\GoReSym.exe")
    "GoReSym*" = @("C:\Tools\GoReSym\GoReSym.exe")
    "go-size-analyzer*" = @("C:\Tools\GoReSym\GoReSym.exe")
    "upx*" = @("C:\Tools\exeinfope\exeinfope.exe")
    "HiddenWave*" = @("C:\git\HiddenWave\Demo.wav")
    # No harmless program made with AutoIt or py2exe in the samples.
    "autoit-ripper*" = @()
    "unpy2exe*" = @()
}

# Verbs that are skipped instead of reported as a missing sample.
$NO_SAMPLE_VERBS = @($VERB_SAMPLE_MAP.Keys | Where-Object { @($VERB_SAMPLE_MAP[$_]).Count -eq 0 })

# Programs that wait for the user (shells, TUIs). The test counts them as working when
# they are still running after a few seconds, and closes them.
$INTERACTIVE_VERBS = @("SQLite (open read-only)", "Dissect (open*", "fx (interactive JSON viewer)", "Toolong*", "VisiData*", "peepdf -i", "qpdf --json", "radare2*", "hacksguard*", "JupyterLab*")

if ($Automated) {
    $SAMPLE_MAP = $BENIGN_SAMPLE_MAP
} else {
    foreach ($key in $BENIGN_SAMPLE_MAP.Keys) {
        if ($SAMPLE_MAP.Contains($key)) {
            $SAMPLE_MAP[$key] = @($SAMPLE_MAP[$key]) + @($BENIGN_SAMPLE_MAP[$key] | Where-Object { $_ -notin $SAMPLE_MAP[$key] })
        } else {
            $SAMPLE_MAP[$key] = $BENIGN_SAMPLE_MAP[$key]
        }
    }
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

    if ($Extension -eq 'hash' -or ($Automated -and $Extension -eq '*')) { return Get-SampleFile '.json' }
    if ($Extension -eq 'directory') {
        $folder = Join-Path $OUT_DIR 'folder-sample'
        if (!(Test-Path -LiteralPath $folder)) {
            New-Item -ItemType Directory -Path $folder | Out-Null
            Copy-Item -LiteralPath (Get-SampleFile '.json') -Destination $folder
            $log = Get-SampleFile '.evtx'
            if ($log) { Copy-Item -LiteralPath $log -Destination $folder }
        }
        return $folder
    }
    if ($resolvedSamples.ContainsKey($Extension)) { return $resolvedSamples[$Extension] }
    # Small local fixtures also exercise the literal argument handling.
    $textSamples = @{
        ".txt" = "DFIRWS sample"
        ".log" = "2026-01-01T00:00:00Z sample"
        ".tsv" = "id`tvalue`n1`texample"
        ".yar" = 'rule Example { condition: false }'
        ".yara" = 'rule Example { condition: false }'
        ".gv" = 'digraph Example { a -> b }'
        ".json" = '[{"case":1}]'
        ".jsonl" = '{"case":1}'
        ".ndjson" = '{"case":1}'
        ".yaml" = "case: 1"
        ".yml" = "case: 1"
        ".xml" = "<case>1</case>"
        ".toml" = "case = 1"
        ".bat" = "@echo http://example.test/sample"
        ".hta" = '<html><script language="VBScript">'' http://example.test/sample</script></html>'
        ".html" = '<html><a href="http://example.test/sample">sample</a></html>'
        ".ps1" = 'Write-Output "http://example.test/sample"'
        ".vbs" = 'WScript.Echo "http://example.test/sample"'
        # The .vbs sample encoded as VBScript.Encode, and the same as JScript.Encode.
        ".vbe" = '#@~^AAAAAA==	Um.bwDR21tK~J4YOw=z&nXl:as+cY+kO&/m:aVnJAAAAAA==^#~@'
        ".jse" = '#@~^AAAAAA==	Um.bwDR21tKcJ4YOw=z&nXl:as+cY+kO&/m:aVnJbIAAAAAA==^#~@'
        ".cmd" = "@echo http://example.test/sample"
        ".htm" = '<html><a href="http://example.test/sample">sample</a></html>'
        ".psd1" = '@{ HelpInfoURI = "http://example.test/sample" }'
        ".psm1" = 'function Get-Sample { "http://example.test/sample" }'
        ".py" = 'print("http://example.test/sample")'
        ".sh" = 'echo http://example.test/sample'
        ".wsf" = '<job><script language="VBScript">WScript.Echo "http://example.test/sample"</script></job>'
        ".reg" = "Windows Registry Editor Version 5.00`r`n`r`n[HKEY_CURRENT_USER\Software\Sample]`r`n`"Url`"=`"http://example.test/sample`""
        ".plist" = '<?xml version="1.0"?><!DOCTYPE plist><plist version="1.0"><dict><key>case</key><integer>1</integer></dict></plist>'
    }
    if ($textSamples.ContainsKey($Extension)) {
        $file = Join-Path $OUT_DIR "Analyst's sample $Extension"
        Set-Content -LiteralPath $file -Value $textSamples[$Extension]
        $resolvedSamples[$Extension] = $file
        return $file
    }
    if ($Extension -eq ".dmp") {
        # Made here rather than kept in the samples: a dump holds memory of the
        # machine that wrote it. The process only sleeps, so nothing sensitive is in it.
        $file = Join-Path $OUT_DIR "sleeping-pwsh.dmp"
        $result = $null
        try {
            if (-not ("Dfirws.MiniDump" -as [type])) {
                Add-Type -Namespace Dfirws -Name MiniDump -MemberDefinition @'
[DllImport("dbghelp.dll", SetLastError = true)]
public static extern bool MiniDumpWriteDump(IntPtr hProcess, uint processId, Microsoft.Win32.SafeHandles.SafeFileHandle hFile, uint dumpType, IntPtr exceptionParam, IntPtr userStreamParam, IntPtr callbackParam);
'@
            }
            $child = Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList '-NoProfile -Command "Start-Sleep -Seconds 60"' -WindowStyle Hidden -PassThru
            try {
                Start-Sleep -Seconds 2
                $stream = [System.IO.File]::Create($file)
                try {
                    # 0 = MiniDumpNormal: system information, modules and thread stacks.
                    $written = [Dfirws.MiniDump]::MiniDumpWriteDump($child.Handle, [uint32]$child.Id, $stream.SafeFileHandle, 0, [IntPtr]::Zero, [IntPtr]::Zero, [IntPtr]::Zero)
                } finally {
                    $stream.Close()
                }
                if ($written) { $result = $file }
            } finally {
                Stop-ProcessTree -ProcessId $child.Id
            }
        } catch {
            Write-Warning "Could not create a minidump sample: $_"
        }
        $resolvedSamples[$Extension] = $result
        return $result
    }
    # The same formats with another extension.
    $renamedSamples = @{
        ".scr" = ".exe"
        ".com" = ".exe"
        ".ocx" = ".dll"
        ".cpl" = ".dll"
        ".ppsx" = ".pptx"
        ".ppsm" = ".pptm"
        ".pps" = ".ppt"
        ".mdmp" = ".dmp"
        ".hdmp" = ".dmp"
        ".locked" = ".encrypted"
        ".enc" = ".encrypted"
        ".markdown" = ".md"
    }
    if ($renamedSamples.ContainsKey($Extension)) {
        $source = Get-SampleFile $renamedSamples[$Extension]
        if (!$source) { return $null }
        $file = Join-Path $OUT_DIR "Analyst's renamed sample$Extension"
        Copy-Item -LiteralPath $source -Destination $file
        $resolvedSamples[$Extension] = $file
        return $file
    }
    # Media formats that are not in the samples are converted from the harmless ones.
    $mediaSamples = @{
        ".m4a" = "$SAMPLES\AUDIO\Sample\tone.wav"
        ".aac" = "$SAMPLES\AUDIO\Sample\tone.wav"
        ".opus" = "$SAMPLES\AUDIO\Sample\tone.wav"
        ".wma" = "$SAMPLES\AUDIO\Sample\tone.wav"
        ".amr" = "$SAMPLES\AUDIO\Sample\tone.wav"
        ".m4v" = "$SAMPLES\VIDEO\Sample\test.mp4"
        ".webm" = "$SAMPLES\VIDEO\Sample\test.mp4"
        ".3gp" = "$SAMPLES\VIDEO\Sample\test.mp4"
        ".wmv" = "$SAMPLES\VIDEO\Sample\test.mp4"
    }
    if ($mediaSamples.ContainsKey($Extension)) {
        $file = Join-Path $OUT_DIR "Analyst's media sample$Extension"
        # AMR is a speech format: 8 kHz and one channel.
        $options = if ($Extension -eq ".amr") { @("-ar", "8000", "-ac", "1") } elseif ($Extension -eq ".3gp") { @("-c:v", "mpeg4", "-c:a", "aac") } else { @() }
        & "C:\Tools\ffmpeg\bin\ffmpeg.exe" -v error -nostdin -y -i $mediaSamples[$Extension] @options $file | Out-Null
        if ($LASTEXITCODE -ne 0) { return $null }
        $resolvedSamples[$Extension] = $file
        return $file
    }
    $archiveSamples = @(".zip", ".7z", ".tgz")
    if ($Extension -in $archiveSamples) {
        $file = Join-Path $OUT_DIR "archive$Extension"
        $content = Get-SampleFile ".json"
        if ($Extension -eq ".tgz") {
            & "$env:SystemRoot\System32\tar.exe" -czf $file -C (Split-Path -Parent $content) (Split-Path -Leaf $content)
        } else {
            & $SEVENZIP a $file $content | Out-Null
        }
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
        if ($Automated) { return $null }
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

function Get-MenuLeaf {
    param([string]$Key, [string]$Extension, [string]$Group = '')

    foreach ($verbKey in Get-ChildItem -LiteralPath $Key) {
        $label = (Get-ItemProperty -LiteralPath $verbKey.PSPath).MUIVerb
        if (!$label) { $label = $verbKey.PSChildName }
        $children = "$($verbKey.PSPath)\shell"
        if (Test-Path -LiteralPath $children) {
            Get-MenuLeaf -Key $children -Extension $Extension -Group $label
            continue
        }
        $commandKey = "$($verbKey.PSPath)\command"
        [PSCustomObject]@{
            Extension = $Extension
            Group     = $Group
            Name      = $label
            Command   = (Get-ItemProperty -LiteralPath $commandKey -ErrorAction SilentlyContinue).'(default)'
        }
    }
}

function Get-MenuVerb {
    $roots = @()
    # The folder, all-files, .exe and .dll menus have one top-level menu per group
    # (dfirws_folder_<group>, dfirws_all_<group>, dfirws_<group>) and may have an ungrouped one.
    $extensionMenus = @(Get-ChildItem -Path "HKLM:\Software\Classes\SystemFileAssociations" -ErrorAction SilentlyContinue |
        ForEach-Object { @{ Extension = $_.PSChildName; Shell = "$($_.PSPath)\shell"; Prefix = "dfirws" } })
    $splitMenus = @(
        @{ Extension = "*"; Shell = "HKLM:\Software\Classes\*\shell"; Prefix = "dfirws_all" }
        @{ Extension = "directory"; Shell = "Registry::HKEY_CLASSES_ROOT\Directory\shell"; Prefix = "dfirws_folder" }
    )
    foreach ($menu in $extensionMenus + $splitMenus) {
        foreach ($key in Get-ChildItem -LiteralPath $menu.Shell -ErrorAction SilentlyContinue |
                Where-Object { $_.PSChildName -eq $menu.Prefix -or $_.PSChildName -like "$($menu.Prefix)_*" }) {
            $label = [string](Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue).MUIVerb
            $group = if ($label -match ': (.+)$') { $Matches[1] } else { '' }
            $roots += [PSCustomObject]@{ Extension = $menu.Extension; Key = "$($key.PSPath)\shell"; Group = $group }
        }
    }
    # "dfirws - Investigate" is a command without a submenu.
    foreach ($menu in $splitMenus) {
        $key = "$($menu.Shell)\dfirws_investigate"
        if (!(Test-Path -LiteralPath $key)) { continue }
        [PSCustomObject]@{
            Extension = $menu.Extension
            Group     = ''
            Name      = (Get-ItemProperty -LiteralPath $key).MUIVerb
            Command   = (Get-ItemProperty -LiteralPath "$key\command" -ErrorAction SilentlyContinue).'(default)'
        }
    }
    $roots += [PSCustomObject]@{ Extension = "hash"; Key = "Registry::HKEY_CLASSES_ROOT\*\shell\hash\shell" }
    foreach ($root in $roots) {
        if (Test-Path -LiteralPath $root.Key) {
            Get-MenuLeaf -Key $root.Key -Extension $root.Extension -Group ([string]$root.Group)
        }
    }
}

# Explorer shows at most 16 entries (verbs and groups together) in one
# registry cascade menu and drops the rest, so a too-large menu hides verbs
# that still pass every other check.
function Get-LargeMenu {
    param([int]$Limit = 16)

    $menus = @()
    $menus += Get-ChildItem -Path "HKLM:\Software\Classes\SystemFileAssociations\*\shell" -ErrorAction SilentlyContinue |
        Where-Object PSChildName -like 'dfirws*' | ForEach-Object PSPath
    $menus += Get-ChildItem -LiteralPath "HKLM:\Software\Classes\*\shell" -ErrorAction SilentlyContinue |
        Where-Object PSChildName -like 'dfirws_all*' | ForEach-Object PSPath
    $menus += Get-ChildItem -LiteralPath "Registry::HKEY_CLASSES_ROOT\Directory\shell" -ErrorAction SilentlyContinue |
        Where-Object PSChildName -like 'dfirws_folder*' | ForEach-Object PSPath
    $menus += "Registry::HKEY_CLASSES_ROOT\*\shell\hash"
    foreach ($menu in $menus) {
        if (!(Test-Path -LiteralPath "$menu\shell")) { continue }
        $count = @(Get-ChildItem -LiteralPath "$menu\shell" -Recurse |
            Where-Object { $_.PSChildName -ne 'command' -and $_.PSChildName -ne 'shell' }).Count
        if ($count -gt $Limit) {
            [PSCustomObject]@{ Menu = ($menu -replace '^.*::', ''); Entries = $count }
        }
    }
}

# Splits a menu command into the program and how it should be run.
function Get-CommandPlan {
    param([string]$Command)

    if ($Command -match ' -File (\S+Export-FolderReport\.ps1) (\w+) "%1"$') {
        return [PSCustomObject]@{ Kind = "terminal"; Program = $Matches[1]; Inner = $Matches[1] + ' ' + $Matches[2] + ' $args[0]' }
    }
    if ($Command -match '-CommandWithArgs "([^"]+)" "%1"$') {
        $inner = $Matches[1]
        # Check the tool itself, not the change of folder before it.
        $call = $inner -replace '^(?:Set|Push)-Location [^&]+ && ', ''
        $program = if ($call -match "^& '([^']+)'") { $Matches[1] } else { ($call -split '\s+')[0] }
        if ($inner -match '^Set-Clipboard ') { $program = 'Set-Clipboard' }
        if ($inner -match 'Get-FileHash ') { $program = 'Get-FileHash' }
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

function Get-VerbSample {
    param([string]$Name, [string]$Extension)
    if ($Extension -eq '.evtx' -and $Name -match '^(evtx_dump|EvtxECmd) \(') {
        # Export one event from this sandbox to make a local, benign fixture.
        $sampleEvent = Get-WinEvent -LogName System -MaxEvents 1 -ErrorAction SilentlyContinue
        if (!$sampleEvent) { return $null }
        $file = Join-Path $OUT_DIR "Analyst's System event sample.evtx"
        # Full path: System32 is not always in this process's PATH.
        $wevtutil = Join-Path $env:SystemRoot 'System32\wevtutil.exe'
        & $wevtutil epl System $file "/q:*[System[EventRecordID=$($sampleEvent.RecordId)]]" /ow:true | Out-Null
        if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $file -PathType Leaf)) { return $file }
        return $null
    }
    if ($Extension -eq 'directory' -and $Name -eq 'Triage folder (reports to readwrite)') {
        $folder = Join-Path $OUT_DIR "Analyst's triage [sample]"
        [IO.Directory]::CreateDirectory($folder) | Out-Null
        foreach ($name in 'first.txt', 'copy.txt') {
            [IO.File]::WriteAllText((Join-Path $folder $name), 'abc')
        }
        return $folder
    }
    if ($Name -like 'Takajo*') {
        # Takajo reads a Hayabusa timeline, so make one from the EVTX sample.
        $file = Join-Path $OUT_DIR "Analyst's timeline sample.jsonl"
        $hayabusa = 'C:\Tools\hayabusa\hayabusa.exe'
        $log = Get-SampleFile '.evtx'
        if (!$log -or !(Test-Path -LiteralPath $hayabusa)) { return $null }
        Push-Location (Split-Path -Parent $hayabusa)
        try { & $hayabusa dfir-timeline -f $log -t jsonl -o $file -w -q -Q -C | Out-Null } finally { Pop-Location }
        if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $file -PathType Leaf)) { return $file }
        return $null
    }
    if ($Name -like 'HindSight*') {
        $folder = Join-Path $OUT_DIR "Analyst's Chromium profile"
        [IO.Directory]::CreateDirectory($folder) | Out-Null
        & 'C:\venv\default\Scripts\python.exe' "$PSScriptRoot\new-chromium-sample.py" $folder | Out-Null
        if ($LASTEXITCODE -eq 0) { return $folder }
        return $null
    }
    foreach ($pattern in $VERB_SAMPLE_MAP.Keys) {
        if ($Name -like $pattern) {
            foreach ($path in @($VERB_SAMPLE_MAP[$pattern])) {
                if ($path -like '.*') { return Get-SampleFile -Extension $path }
                $type = if ($Extension -eq 'directory') { 'Container' } else { 'Leaf' }
                if ($path -and (Test-Path -LiteralPath $path -PathType $type)) { return $path }
            }
            # A specialized viewer cannot use an arbitrary file sharing its extension.
            return $null
        }
    }
    return Get-SampleFile -Extension $Extension
}

function Stop-ProcessTree {
    param([int]$ProcessId)

    # Verification runs with the user PATH, which can omit System32.
    $target = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
    if (!$target) { return }
    try {
        $target.Kill($true)
        if (!$target.WaitForExit(5000)) { throw "Process $ProcessId did not stop" }
    } catch {
        if (!$target.HasExited) { throw }
    }
}

# Only inspect children of this test, even when other Java or DFIR tools are open.
function Get-MenuChildId {
    param([int]$ParentId)
    Get-CimInstance -ClassName Win32_Process -Filter "ParentProcessId = $ParentId" -ErrorAction Stop |
        Select-Object -ExpandProperty ProcessId
}

function Get-MenuChildProcess {
    param([int]$ParentId, [datetime]$Started)
    foreach ($childId in Get-MenuChildId -ParentId $ParentId) {
        $item = Get-Process -Id $childId -ErrorAction SilentlyContinue
        if ($item -and $item.StartTime -ge $Started) { $item }
    }
}

function Stop-MenuChildren {
    param([int]$ParentId, [datetime]$Started)
    $children = @(Get-MenuChildProcess -ParentId $ParentId -Started $Started)
    foreach ($child in $children) { Stop-ProcessTree -ProcessId $child.Id }
    return $children.Count
}

function Get-OutputEntry {
    @(Get-ChildItem -LiteralPath $WORK_DIR -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
}

# Copy what a failed verb wrote in $WORK_DIR to C:\log, keeping the folder layout.
# Large files (extracted payloads, full dumps) are listed in skipped.txt instead.
$FAILED_OUTPUT_MAX_BYTES = 10MB
function Save-FailedOutput {
    param([string[]]$Entries, [string]$Destination)

    $skipped = @()
    foreach ($entry in $Entries) {
        $source = Join-Path $WORK_DIR $entry
        $files = if (Test-Path -LiteralPath $source -PathType Container) {
            @(Get-ChildItem -LiteralPath $source -Recurse -File -Force -ErrorAction SilentlyContinue)
        } else {
            @(Get-Item -LiteralPath $source -Force -ErrorAction SilentlyContinue)
        }
        foreach ($file in $files) {
            $relative = $file.FullName.Substring($WORK_DIR.Length).TrimStart('\')
            if ($file.Length -gt $FAILED_OUTPUT_MAX_BYTES) {
                $skipped += "$relative ($($file.Length) bytes)"
                continue
            }
            $target = Join-Path $Destination $relative
            [IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
            Copy-Item -LiteralPath $file.FullName -Destination $target -ErrorAction SilentlyContinue
        }
    }
    if ($skipped) {
        [IO.Directory]::CreateDirectory($Destination) | Out-Null
        Set-Content -LiteralPath (Join-Path $Destination 'skipped.txt') -Value $skipped
    }
}

# Menu commands write to readwrite (their working directory, or a full path in
# the command). Send that output to $WORK_DIR instead.
function ConvertTo-TestCommand {
    param([string]$Command)

    return $Command -replace [regex]::Escape($READWRITE), $WORK_DIR.Replace('$', '$$')
}

# Tools whose exit code reports what they found, not whether they worked.
# msoffcrypto-tool -t exits 1 for a file that is not encrypted, ExifTool exits 1 when
# some files in a folder have no metadata it can read, Sigcheck exits 1 for an unsigned
# file and PQSee exits 1 when a capture has no TLS, SSH, X.509 or DNSSEC records.
$INFO_EXIT_CODES = @("mraptor.exe", "oledump.py", "olevba.exe", "oleid.exe", "rtfobj.exe", "onedump.py", "pdfid.py", "msoffcrypto-tool.exe", "exiftool.exe", "sigcheck64.exe", "pqsee.exe")

# The test is started by start_sandbox.ps1 before the Python installer added .PY to
# PATHEXT. Without it pwsh opens a .py menu command in a new window through the file
# association, and its output is lost. Explorer, and so the real menus, has the new value.
$env:PATHEXT = [Environment]::GetEnvironmentVariable("PATHEXT", "Machine")
# The menus start pwsh with the user's profile, which activates the default venv and sets
# the Python variables below. The test uses -NoProfile, so set up the same environment:
# Didier Stevens' scripts (#!/usr/bin/env python) then get the venv's python.exe, with
# pefile, python-magic and ppdeep, instead of the system Python.
$env:PYTHONIOENCODING = "utf-8"
$env:PYTHONUTF8 = "1"
if (Test-Path "C:\venv\default\Scripts\python.exe") {
    $env:VIRTUAL_ENV = "C:\venv\default"
    $env:PATH = "C:\venv\default\Scripts;$env:PATH"
}

function Invoke-TerminalVerb {
    param([string]$Program, [string]$Inner, [string]$Sample, [string]$LogFile, [switch]$Interactive)

    $launchTime = Get-Date
    $filesBefore = Get-OutputEntry
    $commandLine = ConvertTo-TestCommand -Command $Inner
    # The progress bar needs a console, and the test sends the output to a file.
    if ($Program -like '*\takajo.exe') { $commandLine = $commandLine.Replace(' automagic ', ' automagic -s ') }
    $parameters = if ($Inner.Contains('$args[0]')) {
        '-CommandWithArgs "{0}" "{1}"' -f $commandLine, $Sample
    } else {
        "-Command " + $commandLine.Replace("%1", $Sample.Replace("'", "''"))
    }
    $startParameters = @{
        FilePath = "C:\Program Files\PowerShell\7\pwsh.exe"
        ArgumentList = @("-NoProfile", "-NonInteractive", $parameters)
        WorkingDirectory = $WORK_DIR
        RedirectStandardOutput = $LogFile
        RedirectStandardError = "$LogFile.err"
        WindowStyle = "Hidden"
        PassThru = $true
        ErrorAction = "Stop"
    }
    # Nobody types in the test: give other programs an empty input, so a prompt or
    # "pause" (apktool.bat) reads end of input instead of waiting.
    if (!$Interactive) {
        $emptyInput = Join-Path $OUT_DIR "empty-input.txt"
        if (!(Test-Path -LiteralPath $emptyInput)) { New-Item -ItemType File -Path $emptyInput | Out-Null }
        $startParameters.RedirectStandardInput = $emptyInput
    }
    $process = Start-Process @startParameters
    # Open-JavaViewer waits synchronously for its GUI. A visible child window
    # is the launch result, so do not wait for the user to close it.
    if ($Program -like '*\Open-JavaViewer.ps1') {
        $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
        while (!$process.WaitForExit(500) -and [DateTime]::UtcNow -lt $deadline) {
            try {
                $window = Get-MenuChildProcess -ParentId $process.Id -Started $launchTime |
                    Where-Object { $_.ProcessName -in 'java','javaw' -and $_.MainWindowHandle -ne 0 }
            } catch {
                Stop-ProcessTree -ProcessId $process.Id
                throw
            }
            if ($window) {
                Start-Sleep -Seconds $GuiWaitSeconds
                if (!$process.HasExited) {
                    Stop-ProcessTree -ProcessId $process.Id
                    return 'OK (started)'
                }
            }
        }
    } elseif ($Interactive) {
        if (!$process.WaitForExit($GuiWaitSeconds * 1000)) {
            Stop-ProcessTree -ProcessId $process.Id
            Stop-MenuChildren -ParentId $process.Id -Started $launchTime | Out-Null
            return 'OK (started)'
        }
    } else {
        $null = $process.WaitForExit($TimeoutSeconds * 1000)
    }
    if (!$process.HasExited) {
        Stop-ProcessTree -ProcessId $process.Id
        Stop-MenuChildren -ParentId $process.Id -Started $launchTime | Out-Null
        return "TIMEOUT"
    }
    # Programs that open a window from the terminal return at once
    if ((Get-Item $LogFile).Length -eq 0) { Start-Sleep -Seconds $GuiWaitSeconds }
    $started = Stop-MenuChildren -ParentId $process.Id -Started $launchTime
    $newEntries = @(Get-OutputEntry | Where-Object { $_ -notin $filesBefore })
    $newFiles = $newEntries.Count
    $size = (Get-Item $LogFile).Length + (Get-Item "$LogFile.err").Length

    if ($process.ExitCode -ne 0) {
        # Some of them (msoffcrypto-tool, PQSee) write their result to stderr.
        $crashed = Select-String -LiteralPath "$LogFile.err" -Pattern '^Traceback ' -Quiet
        if ((Split-Path -Leaf $Program) -in $INFO_EXIT_CODES -and !$crashed -and ($size -gt 0 -or $newFiles -gt 0)) {
            return "OK (exit $($process.ExitCode))"
        }
        return "FAIL (exit $($process.ExitCode))"
    }
    if ($Program -like '*\Export-FolderReport.ps1' -and $Inner -match ' triage \$args\[0\]$') {
        $runs = @($newEntries -like 'folder-triage-*')
        if ($runs.Count -ne 1) { return 'FAIL (expected one folder triage run)' }
        $run = Join-Path $WORK_DIR $runs[0]
        $manifest = Get-Content -LiteralPath (Join-Path $run 'run.json') -Raw -ErrorAction Stop | ConvertFrom-Json
        $inventory = @(Import-Csv -LiteralPath (Join-Path $run 'inventory.csv') -ErrorAction Stop)
        $hashes = @(Import-Csv -LiteralPath (Join-Path $run 'sha256.csv') -ErrorAction Stop)
        $duplicates = @(Import-Csv -LiteralPath (Join-Path $run 'duplicates.csv') -ErrorAction Stop)
        $expectedHash = 'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD'
        if ($manifest.Status -ne 'Completed' -or $manifest.InputPath -ne $Sample -or
            $inventory.Count -ne 2 -or $hashes.Count -ne 2 -or $duplicates.Count -ne 2 -or
            @($hashes.Hash + $duplicates.Hash | Where-Object { $_ -ne $expectedHash }).Count) {
            return 'FAIL (incorrect folder triage results)'
        }
        return 'OK (folder triage reports checked)'
    }
    # These end with exit code 0 also when they could not read the evidence or write the result.
    $contentCheck = switch -Wildcard ($Inner) {
        '*\hindsight.exe *' { @{ Folder = 'hindsight-*'; File = 'hindsight.log'; Pattern = 'URL records: parsed 1$' } }
        '*\takajo.exe *' { @{ Folder = 'takajo-*'; File = 'MetricsComputers.csv'; Pattern = '^"?PC04\.example\.corp' } }
        '*\APT-Hunter.py *' { @{ Folder = 'apt-hunter-*'; File = 'apt\apt_TimeSketch.csv'; Pattern = '^message,timestamp,' } }
        '*\synchrony.cmd *' { @{ Folder = 'synchrony-*.js'; File = ''; Pattern = '\S' } }
        '*\Invoke-Transcription.ps1 *' { @{ Folder = 'transcript-*'; File = 'run.json'; Pattern = '"Status": "(Completed|No speech found)"' } }
        '*\Invoke-YaraScan.ps1 *' { @{ Folder = 'yara-*'; File = 'run.json'; Pattern = '"Status": "(Completed|No matches)"' } }
        '*\mpenginedb_parser.py *' { @{ Folder = 'defender-*'; File = 'timeline.csv'; Pattern = '^"?\d{4}-\d\d-\d\d' } }
    }
    if ($contentCheck) {
        $entry = [string]@($newEntries -like $contentCheck.Folder)[0]
        $file = Join-Path $WORK_DIR $entry
        if ($contentCheck.File) { $file = Join-Path $file $contentCheck.File }
        if ((Test-Path -LiteralPath $file -PathType Leaf) -and
            (Select-String -LiteralPath $file -Pattern $contentCheck.Pattern -Quiet)) {
            return 'OK (report content checked)'
        }
        return "FAIL (expected content missing in $file)"
    }
    if ($Program -like '*\Invoke-Investigation.ps1') {
        $runs = @($newEntries -like 'investigate-*')
        if ($runs.Count -ne 1) { return 'FAIL (expected one investigation)' }
        $run = Join-Path $WORK_DIR $runs[0]
        $manifest = Get-Content -LiteralPath (Join-Path $run 'run.json') -Raw -ErrorAction Stop | ConvertFrom-Json
        $report = Get-Content -LiteralPath (Join-Path $run 'report.json') -Raw -ErrorAction Stop | ConvertFrom-Json
        $correct = if (Test-Path -LiteralPath $Sample -PathType Container) {
            $files = @(Get-ChildItem -LiteralPath $Sample -File -Recurse -Force)
            $report.FileCount -eq $files.Count -and
                @(Import-Csv -LiteralPath (Join-Path $run 'evidence.csv') -ErrorAction Stop).Count -eq $files.Count
        } else {
            $report.Signature -eq 'Not checked' -and
                $report.Hashes.SHA256 -eq (Get-FileHash -LiteralPath $Sample -Algorithm SHA256).Hash
        }
        if (!$correct -or $manifest.Status -ne 'Completed' -or $manifest.InputPath -ne $Sample) {
            return 'FAIL (incorrect investigation results)'
        }
        return 'OK (investigation report checked)'
    }
    if ($Program -like '*\Export-EvtxRun.ps1') {
        $runs = @($newEntries -like 'evtx-export-*')
        if ($runs.Count -ne 1) { return 'FAIL (expected one EVTX export run)' }
        $run = Join-Path $WORK_DIR $runs[0]
        $manifest = Get-Content -LiteralPath (Join-Path $run 'run.json') -Raw -ErrorAction Stop | ConvertFrom-Json
        $expected = Get-WinEvent -Path $Sample -MaxEvents 1 -ErrorAction Stop
        if ($manifest.Tool -eq 'EvtxECmd') {
            $records = @(Import-Csv -LiteralPath (Join-Path $run 'events.csv') -ErrorAction Stop)
            $eventId = $records[0].EventId
            $style = [Globalization.DateTimeStyles]::AssumeUniversal
            $utc = [datetimeoffset]::Parse($records[0].TimeCreated, [cultureinfo]::InvariantCulture, $style).UtcDateTime
        } else {
            $records = @(Get-Content -LiteralPath (Join-Path $run 'events.jsonl') -ErrorAction Stop | ConvertFrom-Json)
            $system = $records[0].Event.System
            $eventId = if ($system.EventID.'#text') { $system.EventID.'#text' } else { $system.EventID }
            if ($system.EventRecordID -ne $expected.RecordId) { return 'FAIL (incorrect EVTX record ID)' }
            $utc = ([datetimeoffset]$system.TimeCreated.'#attributes'.SystemTime).UtcDateTime
        }
        if ($manifest.Status -ne 'Completed' -or $manifest.InputPath -ne $Sample -or $records.Count -ne 1 -or
            $eventId -ne $expected.Id -or $utc -ne $expected.TimeCreated.ToUniversalTime()) {
            return 'FAIL (incorrect EVTX export results)'
        }
        return 'OK (EVTX event ID and UTC time checked)'
    }
    if ($size -gt 0) { return "OK" }
    if ($newFiles -gt 0) { return "OK (files)" }
    if ($started -gt 0) { return "OK (started)" }
    # YARA prints nothing when no rule matches, which is the expected result for the harmless samples.
    if ((Split-Path -Leaf $Program) -eq 'yara.exe') { return "OK (no matches)" }
    return "WARN (no output)"
}

function Invoke-GuiVerb {
    param([string]$Program, [string]$Arguments, [string]$Sample)

    $launchTime = Get-Date
    $argumentLine = (ConvertTo-TestCommand -Command $Arguments).Replace("%1", $Sample)
    $process = Start-Process -FilePath $Program -ArgumentList $argumentLine -WorkingDirectory $WORK_DIR -PassThru -ErrorAction Stop
    Start-Sleep -Seconds $GuiWaitSeconds
    $exited = $process.HasExited
    if (-not $exited) { Stop-ProcessTree -ProcessId $process.Id }
    $started = Stop-MenuChildren -ParentId $process.Id -Started $launchTime
    if (-not $exited) {
        return "OK (started)"
    }
    if ($process.ExitCode -ne 0) { return "FAIL (exit $($process.ExitCode))" }
    # Launchers such as jd-gui.exe start Java and exit
    if ($started -gt 0) { return "OK (started)" }
    return "WARN (exited at once)"
}

New-Item -ItemType Directory -Force -Path $WORK_DIR | Out-Null

# Step 1: registry
$verbs = @(Get-MenuVerb | Where-Object { $_.Extension -like $Filter -or $_.Group -like $Filter -or $_.Name -like $Filter })
Write-Output "Found $($verbs.Count) dfirws menu verbs on $(@($verbs.Extension | Sort-Object -Unique).Count) extensions."

$problems = 0
if ($ExpectNone) {
    if ($verbs.Count -eq 0) {
        Write-Output "OK: no dfirws menus, as expected with WSDFIR_RIGHTCLICK=No."
    } else {
        Write-Output "FAIL: dfirws menus found although WSDFIR_RIGHTCLICK=No:"
        $verbs | Format-Table Extension, Group, Name -AutoSize | Out-String | Write-Output
        $problems++
    }
    if ($Automated) {
        $status = if ($problems) { 'FAIL (unexpected menus)' } else { 'SKIP (menus disabled)' }
        [pscustomobject]@{ Name = 'Explorer'; Status = $status } |
            Export-Csv C:\log\context-menu-results.csv -NoTypeInformation -ErrorAction Stop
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
foreach ($menu in Get-LargeMenu) {
    Write-Output "FAIL: $($menu.Menu) has $($menu.Entries) entries. Explorer shows 16, the rest are hidden."
    $results += [pscustomobject]@{ Extension=''; Group=''; Name=$menu.Menu; Kind='registry'
        Status="FAIL (menu has $($menu.Entries) entries, Explorer shows 16)"; Program=''; Sample=''; SampleAvailable=$null; Log=''; Command='' }
    $problems++
}
if ($Automated) {
    $terminal = (Get-ChildItem "$env:ProgramFiles\Windows Terminal" -Directory |
        Where-Object Name -like '*terminal*' | Select-Object -Last 1).Name
    $expected = @{}
    $fragments = @(Get-Item "$PSScriptRoot\..\reg\right-click.reg" -ErrorAction Stop)
    $fragments += Get-ChildItem C:\downloads\dfirws -File -Filter '*right_click_*.reg' -ErrorAction Stop
    foreach ($fragment in $fragments) {
        $key = $null
        foreach ($line in Get-Content -LiteralPath $fragment.FullName -ErrorAction Stop) {
            if ($line -match '^\[(HKEY_.+\\command)\]$') { $key = "Registry::$($Matches[1])" }
            elseif ($key -and $line -match '^@="(.+)"$') {
                $command = $Matches[1].Replace('\"','"').Replace('\\','\').Replace('TERMINAL_INSTALL_DIR',"$terminal")
                $registered = (Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue).'(default)'
                $optional = $AllowMissingOnDemand -and $null -eq $registered -and $fragment.Name -like 'ondemand_*'
                if ($registered -cne $command -and !$optional) {
                    $results += [pscustomobject]@{ Extension=''; Group=''; Name=$key; Kind='registry'
                        Status='FAIL (missing or changed registration)'; Program=''; Sample=''; SampleAvailable=$null; Log=''; Command=$command }
                    $problems++
                }
                $expected[$command] = $true
                $key = $null
            }
        }
    }
    if (!$verbs) {
        Write-Output 'FAIL: No Explorer verbs found.'
        $problems++
    }
}

# Output of the verbs that did not pass, copied to C:\log for -Verify.
$FAILED_LOGS = "C:\log\context-menu-logs"
if ($Automated -and $Run) {
    Remove-Item -LiteralPath $FAILED_LOGS -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Path $FAILED_LOGS -Force | Out-Null
}

$index = 0
foreach ($verb in ($verbs | Sort-Object Extension, Group, Name)) {
    $index++
    if ($Automated) {
        Set-Content C:\log\verify-progress.txt "Explorer [$index/$($verbs.Count)] $($verb.Extension) $($verb.Name)"
    }
    $plan = Get-CommandPlan -Command $verb.Command
    $pathOk = Test-ProgramPath -Program $plan.Program
    # "Install <name>" entries must be gone when everything is installed, and are never run.
    $installEntry = $verb.Command -match '\\dfirws-install\.ps1 -\w+$'
    $unexpected = $Automated -and (!$verb.Command -or !$expected.ContainsKey($verb.Command)) -and
        !($installEntry -and $AllowMissingOnDemand)
    if ($unexpected) { $pathOk = $false }
    if ($verb.Command -match '^"([^"]+\\wt.exe)"') {
        $pathOk = $pathOk -and (Test-Path -LiteralPath $Matches[1])
    }
    $status = if ($pathOk) { "PATH OK" } else { "MISSING PROGRAM" }
    if ($unexpected) { $status = "FAIL (unexpected registration)" }
    $sample = ""
    $log = ""

    if ($installEntry -and $pathOk) {
        $status = "SKIP (install entry)"
    } elseif ($Run -and $pathOk -and $verb.Command -match 'Set-Clipboard') {
        $status = "SKIP (preserve clipboard)"
    } elseif ($CheckSamples -or ($Run -and $pathOk)) {
        $sample = Get-VerbSample -Name $verb.Name -Extension $verb.Extension
        if ($CheckSamples) {
            if ($pathOk) {
                $status = if ($sample) { "SAMPLE OK" } else { "MISSING SAMPLE" }
            }
        } elseif (-not $sample -and @($NO_SAMPLE_VERBS | Where-Object { $verb.Name -like $_ }).Count) {
            $status = "SKIP (no harmless sample)"
        } elseif (-not $sample) {
            $status = "MISSING SAMPLE"
        } else {
            $safeName = ("{0:000}_{1}_{2}" -f $index, $verb.Extension.TrimStart("."), $verb.Name) -replace '[^A-Za-z0-9_.-]', '_'
            Write-Output "[$index/$($verbs.Count)] $($verb.Extension) $($verb.Name)"
            $outputBefore = Get-OutputEntry
            try {
                if ($plan.Kind -eq "terminal") {
                    $log = Join-Path $OUT_DIR "$safeName.log"
                    $interactive = @($INTERACTIVE_VERBS | Where-Object { $verb.Name -like $_ }).Count -gt 0
                    $status = Invoke-TerminalVerb -Program $plan.Program -Inner $plan.Inner -Sample $sample -LogFile $log -Interactive:$interactive
                } else {
                    $status = Invoke-GuiVerb -Program $plan.Program -Arguments $plan.Inner -Sample $sample
                }
            } catch { $status = "FAIL ($_)" }
        }
    }

    if ($status -like "FAIL*" -or $status -in "MISSING PROGRAM", "TIMEOUT") { $problems++ }
    if ($Automated -and $log -and $status -notlike "OK*") {
        foreach ($file in $log, "$log.err") {
            if (Test-Path -LiteralPath $file) { Copy-Item -LiteralPath $file -Destination $FAILED_LOGS }
        }
        # The run folder is sandbox-local and lost when the sandbox closes. Keep what the
        # verb wrote (for example export.log and run.json) for diagnosis.
        $newOutput = @(Get-OutputEntry | Where-Object { $_ -notin $outputBefore })
        if ($newOutput.Count) { Save-FailedOutput -Entries $newOutput -Destination (Join-Path $FAILED_LOGS $safeName) }
    }
    $results += [PSCustomObject]@{
        Extension = $verb.Extension
        Group     = $verb.Group
        Name      = $verb.Name
        Kind      = $plan.Kind
        Status    = $status
        Program   = $plan.Program
        Sample    = $sample
        SampleAvailable = if ($CheckSamples -or $Run) { [bool]$sample } else { $null }
        Log       = $log
        Command   = $verb.Command
    }
}

$results | Export-Csv -NoTypeInformation -Encoding utf8 -Path "$OUT_DIR\results.csv"
if ($Automated) {
    $results | Export-Csv C:\log\context-menu-results.csv -NoTypeInformation -Encoding utf8 -ErrorAction Stop
}
$results | Format-Table Extension, Group, Name, Kind, Status -AutoSize | Out-String -Width 200 | Write-Output
$results | Group-Object { ($_.Status -split ' ')[0] } | Sort-Object Name |
    ForEach-Object { Write-Output ("{0,-10} {1}" -f $_.Name, $_.Count) }
Write-Output "Results: $OUT_DIR\results.csv"
if ($Run) {
    Write-Output "Not checked by this script: menu placement in Explorer (WSDFIR_CLASSIC_MENU), what GUI programs show, and output contents for actions without result checks."
}
Write-Output "Remove $TEST_ROOT to clean up after testing."
exit $problems
