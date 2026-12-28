# Functions that recognize evidence files. Used by findtool.ps1 and Invoke-Investigation.ps1.
#
# Only the first bytes of a file are read and compared with fixed values. No parser, shell
# extension or signature check sees the file, since those are attack surface for hostile input.

$EVIDENCE_HEADER_BYTES = 4096

function ConvertFrom-HexByte {
    # Bytes as a string with one character (0-255) per byte.
    param([string]$Hex)
    -join $(for ($i = 0; $i -lt $Hex.Length; $i += 2) { [char][Convert]::ToInt32($Hex.Substring($i, 2), 16) })
}

$OFFICE_ZIP_EXTENSIONS = @('.docx', '.docm', '.dotx', '.dotm', '.xlsx', '.xlsm', '.xltx', '.xltm', '.xlsb',
    '.pptx', '.pptm', '.potx', '.potm', '.ppsx', '.ppsm')
$ZIP_EXTENSIONS = @('.zip', '.jar', '.apk', '.war', '.ear', '.xpi', '.odt', '.ods', '.odp', '.epub', '.aff4',
    '.whl', '.nupkg', '.vsix', '.ipa', '.kmz', '.appx', '.msix') + $OFFICE_ZIP_EXTENSIONS

# Extensions: normal extensions for the type. Search: extensions to look up tools for when the
# file has another one. The default is the first of Extensions. Keyword: words to look up tools
# for. AnyName: the extension says nothing about the content, so it gives no warning.
$EVIDENCE_SIGNATURES = @(
    @{ Magic = 'ElfFile' + [char]0; Type = 'Windows event log (EVTX)'; Category = 'EventLog'; Extensions = '.evtx' }
    @{ Offset = 4; Magic = 'LfLe'; Type = 'Windows event log (EVT)'; Category = 'EventLog'; Extensions = '.evt' }
    @{ Magic = 'LPKSHHRH'; Type = 'systemd journal'; Category = 'EventLog'; Extensions = '.journal' }
    @{ Magic = 'regf'; Type = 'Registry hive'; Category = 'Registry'; Extensions = '.hiv', '.hve', '.dat', '.log', '.log1', '.log2'; Search = '.hiv', '.hve', '.dat' }
    @{ Magic = 'MAM' + [char]4; Type = 'Windows Prefetch file (compressed)'; Category = 'Execution'; Extensions = '.pf'; Notes = 'prefetch' }
    @{ Offset = 4; Magic = 'SCCA'; Type = 'Windows Prefetch file'; Category = 'Execution'; Extensions = '.pf'; Notes = 'prefetch' }
    @{ Hex = '4C0000000114020000000000C000000000000046'; Type = 'Windows shortcut'; Category = 'Execution'; Extensions = '.lnk' }
    @{ Magic = 'CMMM'; Type = 'Thumbnail cache'; Category = 'Execution'; Extensions = '.db' }
    @{ Magic = 'FILE0'; Type = 'NTFS master file table'; Category = 'FileSystem'; Extensions = '.mft'; Notes = 'mft' }
    @{ Hex = 'CCAC0000'; Type = 'WMI repository index'; Category = 'Persistence'; Extensions = '.btr'; Search = @(); Keyword = 'wmi persistence' }
    @{ Hex = 'CDAB0000'; Type = 'WMI repository map'; Category = 'Persistence'; Extensions = '.map'; Search = @(); Keyword = 'wmi persistence' }
    @{ Magic = 'RDP8bmp' + [char]0; Type = 'RDP bitmap cache'; Category = 'Execution'; Extensions = '.bin'; Search = @(); Keyword = 'rdp bitmap' }
    @{ Offset = 4; Hex = 'EFCDAB89'; Type = 'ESE database'; Category = 'Database'; Extensions = '.edb', '.dit', '.dat' }
    @{ Magic = 'SQLite format 3' + [char]0; Type = 'SQLite database'; Category = 'Database'; Extensions = '.sqlite', '.sqlite3', '.db', '.db3' }
    @{ Magic = 'MDMP'; Type = 'Windows minidump'; Category = 'Memory'; Extensions = '.dmp', '.mdmp', '.hdmp' }
    @{ Magic = 'PAGEDU64'; Type = 'Windows memory dump (64-bit)'; Category = 'Memory'; Extensions = '.dmp' }
    @{ Magic = 'PAGEDUMP'; Type = 'Windows memory dump (32-bit)'; Category = 'Memory'; Extensions = '.dmp' }
    @{ Magic = 'EMiL'; Type = 'LiME memory image'; Category = 'Memory'; Extensions = '.mem', '.lime' }
    @{ Hex = '455646090D0AFF00'; Type = 'EnCase disk image'; Category = 'Disk'; Extensions = '.e01' }
    @{ Hex = '455646320D0A8100'; Type = 'EnCase disk image (Ex01)'; Category = 'Disk'; Extensions = '.ex01' }
    @{ Magic = 'KDMV'; Type = 'VMware disk image'; Category = 'Disk'; Extensions = '.vmdk' }
    @{ Magic = '# Disk DescriptorFile'; Type = 'VMware disk descriptor'; Category = 'Disk'; Extensions = '.vmdk' }
    @{ Magic = 'vhdxfile'; Type = 'Hyper-V disk image (VHDX)'; Category = 'Disk'; Extensions = '.vhdx', '.avhdx' }
    @{ Magic = 'conectix'; Type = 'Virtual PC disk image (VHD)'; Category = 'Disk'; Extensions = '.vhd', '.avhd' }
    @{ Hex = '514649FB'; Type = 'QEMU disk image'; Category = 'Disk'; Extensions = '.qcow2', '.qcow' }
    @{ Offset = 64; Hex = '7F10DABE'; Type = 'VirtualBox disk image'; Category = 'Disk'; Extensions = '.vdi' }
    @{ Offset = 32769; Magic = 'CD001'; Type = 'ISO 9660 image'; Category = 'Disk'; Extensions = '.iso' }
    @{ Offset = 3; Magic = 'NTFS    '; Type = 'NTFS volume'; Category = 'Disk'; Extensions = '.dd', '.img' }
    @{ Offset = 3; Magic = '-FVE-FS-'; Type = 'BitLocker volume'; Category = 'Disk'; Extensions = '.dd', '.img' }
    @{ Hex = 'D4C3B2A1'; Type = 'Packet capture'; Category = 'Network'; Extensions = '.pcap', '.cap', '.dmp' }
    @{ Hex = 'A1B2C3D4'; Type = 'Packet capture'; Category = 'Network'; Extensions = '.pcap', '.cap', '.dmp' }
    @{ Hex = '4D3CB2A1'; Type = 'Packet capture'; Category = 'Network'; Extensions = '.pcap', '.cap', '.dmp' }
    @{ Hex = 'A1B23C4D'; Type = 'Packet capture'; Category = 'Network'; Extensions = '.pcap', '.cap', '.dmp' }
    @{ Hex = '0A0D0D0A'; Type = 'Packet capture (PCAPNG)'; Category = 'Network'; Extensions = '.pcapng', '.scap' }
    @{ Magic = '!BDN'; Type = 'Outlook data file'; Category = 'Email'; Extensions = '.pst', '.ost' }
    @{ Hex = '7F454C46'; Type = 'ELF executable'; Category = 'Executable'; Extensions = '.elf', '.so', '.o', '.ko', '.axf' }
    @{ Hex = 'FEEDFACE'; Type = 'Mach-O executable'; Category = 'Executable'; Extensions = '.macho', '.dylib', '.o' }
    @{ Hex = 'FEEDFACF'; Type = 'Mach-O executable'; Category = 'Executable'; Extensions = '.macho', '.dylib', '.o' }
    @{ Hex = 'CEFAEDFE'; Type = 'Mach-O executable'; Category = 'Executable'; Extensions = '.macho', '.dylib', '.o' }
    @{ Hex = 'CFFAEDFE'; Type = 'Mach-O executable'; Category = 'Executable'; Extensions = '.macho', '.dylib', '.o' }
    @{ Magic = "dex`n"; Type = 'Android DEX'; Category = 'Executable'; Extensions = '.dex' }
    @{ Magic = '#@~^'; Type = 'Encoded script (VBE or JSE)'; Category = 'Script'; Extensions = '.vbe', '.jse' }
    @{ Hex = 'E4525C7B8CD8A74DAEB15378D02996D3'; Type = 'OneNote section'; Category = 'Document'; Extensions = '.one' }
    @{ Magic = '{\rt'; Type = 'RTF document'; Category = 'Document'; Extensions = '.rtf', '.doc' }
    @{ Magic = 'bplist'; Type = 'Property list (binary)'; Category = 'Mobile'; Extensions = '.plist' }
    @{ Hex = '377ABCAF271C'; Type = '7-Zip archive'; Category = 'Archive'; Extensions = '.7z' }
    @{ Magic = 'Rar!'; Type = 'RAR archive'; Category = 'Archive'; Extensions = '.rar' }
    @{ Magic = 'MSCF'; Type = 'Cabinet archive'; Category = 'Archive'; Extensions = '.cab' }
    @{ Hex = '1F8B08'; Type = 'Gzip archive'; Category = 'Archive'; Extensions = '.gz', '.tgz', '.scap' }
    @{ Magic = 'BZh'; Type = 'Bzip2 archive'; Category = 'Archive'; Extensions = '.bz2' }
    @{ Hex = 'FD377A585A00'; Type = 'XZ archive'; Category = 'Archive'; Extensions = '.xz' }
    @{ Hex = '28B52FFD'; Type = 'Zstandard archive'; Category = 'Archive'; Extensions = '.zst' }
    @{ Offset = 257; Magic = 'ustar'; Type = 'Tar archive'; Category = 'Archive'; Extensions = '.tar' }
    @{ Hex = '89504E470D0A1A0A'; Type = 'PNG image'; Category = 'Media'; Extensions = '.png' }
    @{ Hex = 'FFD8FF'; Type = 'JPEG image'; Category = 'Media'; Extensions = '.jpg', '.jpeg', '.jpe' }
    @{ Magic = 'GIF8'; Type = 'GIF image'; Category = 'Media'; Extensions = '.gif' }
)
foreach ($signature in $EVIDENCE_SIGNATURES) {
    if ($signature.Hex) { $signature.Magic = ConvertFrom-HexByte $signature.Hex }
}

# Files recognized by name. Content is set when the content must be of that type: a program
# called SYSTEM is not a registry hive. 'Unknown' is for formats without a fixed value.
$EVIDENCE_NAMES = @(
    @{ Name = '^(SYSTEM|SOFTWARE|SAM|SECURITY|DEFAULT|COMPONENTS)$'; Artifact = 'Windows system registry hive'; Category = 'Registry'; Content = 'Registry hive'; Search = '.hiv'; Keyword = 'registry' }
    @{ Name = '^(NTUSER|USRCLASS)\.DAT$'; Artifact = 'User registry hive'; Category = 'Registry'; Content = 'Registry hive'; Search = '.hiv'; Keyword = 'registry' }
    @{ Name = '^Amcache\.hve$'; Artifact = 'Amcache (programs that were on the computer)'; Category = 'Execution'; Content = 'Registry hive'; Search = '.hiv'; Keyword = 'amcache'; Notes = 'amcache' }
    @{ Name = '^SRUDB\.dat$'; Artifact = 'SRUM (application and network use)'; Category = 'Execution'; Content = 'ESE database'; Search = '.edb'; Keyword = 'srum'; Notes = 'srum' }
    @{ Name = '^WebCacheV\d+\.dat$'; Artifact = 'Internet Explorer and Edge WebCache'; Category = 'Browser'; Content = 'ESE database'; Search = '.edb'; Keyword = 'browser forensics' }
    @{ Name = '^Windows\.edb$'; Artifact = 'Windows Search index'; Category = 'FileSystem'; Content = 'ESE database'; Search = '.edb'; Keyword = 'windows search' }
    @{ Name = '^ntds\.dit$'; Artifact = 'Active Directory database'; Category = 'Registry'; Content = 'ESE database'; Search = '.dit'; Keyword = 'active directory' }
    @{ Name = '^(History|Cookies|Login Data|Web Data|Favicons)$'; Artifact = 'Chromium browser database'; Category = 'Browser'; Content = 'SQLite database'; Search = '.sqlite'; Keyword = 'browser forensics' }
    @{ Name = '^(places|cookies|formhistory|downloads)\.sqlite$'; Artifact = 'Firefox browser database'; Category = 'Browser'; Content = 'SQLite database'; Search = '.sqlite'; Keyword = 'browser forensics' }
    @{ Name = '^ActivitiesCache\.db$'; Artifact = 'Windows Timeline activity'; Category = 'Execution'; Content = 'SQLite database'; Search = '.sqlite'; Keyword = '' }
    @{ Name = '^mpenginedb\.db$'; Artifact = 'Microsoft Defender database'; Category = 'Execution'; Search = '.db'; Keyword = 'defender' }
    @{ Name = '^\$?MFT$'; Artifact = 'NTFS master file table'; Category = 'FileSystem'; Content = 'NTFS master file table'; Search = '.mft'; Keyword = 'mft'; Notes = 'mft' }
    @{ Name = '^\$(J|UsnJrnl.*)$'; Artifact = 'NTFS change journal'; Category = 'FileSystem'; Search = @(); Keyword = 'usnjrnl'; Notes = 'usnjrnl' }
    @{ Name = '^\$Boot$'; Artifact = 'NTFS boot sector'; Category = 'FileSystem'; Search = @(); Keyword = '' }
    @{ Name = '^\$LogFile$'; Artifact = 'NTFS transaction log'; Category = 'FileSystem'; Search = @(); Keyword = 'ntfs' }
    @{ Name = '^\$I[0-9A-Z]{6}(\.[^.]+)?$'; Artifact = 'Recycle Bin record (original path and time of deletion)'; Category = 'FileSystem'; Content = 'Recycle Bin record'; Search = @(); Keyword = 'recycle bin' }
    @{ Name = '^INFO2$'; Artifact = 'Recycle Bin index (Windows XP and 2003)'; Category = 'FileSystem'; Content = 'Recycle Bin index (INFO2)'; Search = @(); Keyword = 'recycle bin' }
    @{ Name = '^OBJECTS\.DATA$'; Artifact = 'WMI repository (can hold event subscriptions)'; Category = 'Persistence'; Content = 'Unknown'; Search = @(); Keyword = 'wmi persistence' }
    @{ Name = '^bcache\d+\.bmc$'; Artifact = 'RDP bitmap cache'; Category = 'Execution'; Content = 'Unknown'; Search = @(); Keyword = 'rdp bitmap' }
    @{ Name = '^ProcessLoadedDllList\.db$'; Artifact = 'AIDD (programs and the DLLs they loaded)'; Category = 'Execution'; Content = 'SQLite database'; Search = '.db'; Keyword = 'aidd'; Notes = 'aidd' }
    @{ Name = '^(hiberfil|pagefile|swapfile)\.sys$'; Artifact = 'Windows hibernation or page file'; Category = 'Memory'; Search = @(); Keyword = 'memory forensics' }
    @{ Name = '^ConsoleHost_history\.txt$'; Artifact = 'PowerShell command history'; Category = 'Execution'; Content = 'Text'; Search = '.txt'; Keyword = '' }
    @{ Name = '^(auth\.log|secure|syslog|messages|audit\.log)$'; Artifact = 'Linux log'; Category = 'EventLog'; Content = 'Text'; Search = '.log'; Keyword = 'linux logs' }
)

# Types without a fixed value at the start of the file.
$EVIDENCE_EXTENSIONS = @{
    Memory = '.mem', '.vmem', '.lime', '.raw'
    Disk = '.dd', '.001', '.img'
    EventLog = '.etl', '.log'
    Execution = '.customdestinations-ms', '.automaticdestinations-ms'
    Email = '.eml', '.mbox', '.msg'
    Script = '.ps1', '.psm1', '.psd1', '.vbs', '.vbe', '.js', '.jse', '.wsf', '.hta', '.bat', '.cmd', '.sh', '.py'
    Registry = '.reg'
    Persistence = '.job'
    Document = '.html', '.htm', '.xml'
    Mobile = '.plist'
}
$SCRIPT_EXTENSIONS = $EVIDENCE_EXTENSIONS.Script

# Windows opens these as programs, whatever comes before the last dot.
$PROGRAM_EXTENSIONS = @('.exe', '.dll', '.scr', '.com', '.cpl', '.pif', '.msi', '.lnk') + $SCRIPT_EXTENSIONS
$PE_EXTENSIONS = @('.exe', '.dll', '.sys', '.scr', '.ocx', '.cpl', '.com', '.efi', '.mui', '.drv', '.ax', '.pyd', '.node', '.tlb', '.winmd', '.pif')
$OLE_EXTENSIONS = @('.doc', '.dot', '.xls', '.xlt', '.ppt', '.pot', '.pps', '.msg', '.msi', '.msp', '.mst',
    '.automaticdestinations-ms', '.vsd', '.pub', '.db', '.suo')
$TEXT_EXTENSIONS = @('.txt', '.log', '.csv', '.tsv', '.json', '.jsonl', '.ndjson', '.xml', '.yaml', '.yml', '.toml', '.ini',
    '.md', '.html', '.htm', '.reg', '.eml', '.mbox', '.yar', '.yara', '.gv', '.asc', '.kml') + @($SCRIPT_EXTENSIONS | Where-Object { $_ -notin '.vbe', '.jse' })
# Says nothing about the content.
$GENERIC_EXTENSIONS = @('.dat', '.bin', '.raw', '.img', '.tmp', '.bak', '.old', '.001', '.data', '.sample', '.vir', '.malware', '.mal')

$BINARY_EXTENSIONS = @($EVIDENCE_SIGNATURES | ForEach-Object { $_.Extensions }) + $ZIP_EXTENSIONS + $PE_EXTENSIONS + $OLE_EXTENSIONS + '.pdf', '.class' |
    Where-Object { $_ -notin $GENERIC_EXTENSIONS -and $_ -notin $TEXT_EXTENSIONS -and $_ -notin '.vmdk', '.plist', '.rtf', '.map' } | Sort-Object -Unique

function ConvertTo-SafeText {
    # Evidence names and streams can hold terminal escape sequences or text direction marks.
    param([string]$Text, [int]$MaximumLength = 400)
    $safe = $Text -replace '\p{C}', '?'
    if ($safe.Length -gt $MaximumLength) { $safe = $safe.Substring(0, $MaximumLength) + '...' }
    $safe
}

function Read-EvidenceHeader {
    # The first bytes as a string, and the volume descriptor of an ISO image.
    param([string]$LiteralPath)
    $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
    $stream = [IO.File]::Open($LiteralPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
    try {
        $latin1 = [Text.Encoding]::GetEncoding(28591)
        $buffer = New-Object byte[] $EVIDENCE_HEADER_BYTES
        $length = 0
        do {
            $count = $stream.Read($buffer, $length, $buffer.Length - $length)
            $length += $count
        } while ($count -and $length -lt $buffer.Length)
        $descriptor = ''
        if ($stream.Length -ge 32774) {
            $stream.Position = 32769
            $isoBytes = New-Object byte[] 5
            $descriptor = $latin1.GetString($isoBytes, 0, $stream.Read($isoBytes, 0, 5))
        }
        [pscustomobject]@{ Text = $latin1.GetString($buffer, 0, $length); Iso = $descriptor; Length = $stream.Length }
    } finally { $stream.Dispose() }
}

function Get-HeaderNumber {
    param([string]$Text, [int]$Offset, [int]$Bytes)
    if ($Offset -lt 0 -or $Offset + $Bytes -gt $Text.Length) { return -1 }
    [long]$value = 0
    for ($i = $Bytes - 1; $i -ge 0; $i--) { $value = $value * 256 + [int]$Text[$Offset + $i] }
    $value
}

function Get-ContentType {
    # Type, Category, Extensions and Search for the content, or nothing when it is not recognized.
    param($Header, [string]$Extension)

    $text = $Header.Text
    $ordinal = [StringComparison]::Ordinal
    if (!$text.Length) { return @{ Type = 'Empty file'; Category = 'Other'; Extensions = @() } }

    if ($text.StartsWith('MZ', $ordinal)) {
        $pe = Get-HeaderNumber -Text $text -Offset 60 -Bytes 4
        if ($pe -gt 0 -and $pe + 94 -le $text.Length -and $text.Substring($pe, 4) -ceq "PE$([char]0)$([char]0)") {
            $kind = 'program'; $search = '.exe'
            if ((Get-HeaderNumber -Text $text -Offset ($pe + 92) -Bytes 2) -eq 1) { $kind = 'driver'; $search = '.sys' }
            elseif ((Get-HeaderNumber -Text $text -Offset ($pe + 22) -Bytes 2) -band 0x2000) { $kind = 'DLL'; $search = '.dll' }
            return @{ Type = "Windows $kind (PE)"; Category = 'Executable'; Extensions = $PE_EXTENSIONS; Search = $search }
        }
        return @{ Type = 'DOS or Windows program (MZ)'; Category = 'Executable'; Extensions = $PE_EXTENSIONS }
    }
    if ($text.StartsWith((ConvertFrom-HexByte 'CAFEBABE'), $ordinal) -and $text.Length -ge 8) {
        # Java stores its version here (45 or more), a universal Mach-O the number of architectures.
        if ([int]$text[6] * 256 + [int]$text[7] -ge 45) {
            return @{ Type = 'Java class'; Category = 'Executable'; Extensions = '.class' }
        }
        return @{ Type = 'Mach-O universal executable'; Category = 'Executable'; Extensions = '.macho', '.dylib' }
    }
    if ($text.StartsWith("PK$([char]3)$([char]4)", $ordinal)) {
        if ($text.IndexOf('AndroidManifest.xml', $ordinal) -ge 0) {
            return @{ Type = 'Android package'; Category = 'Executable'; Extensions = '.apk', '.zip' }
        }
        if ($text.IndexOf('META-INF/MANIFEST.MF', $ordinal) -ge 0 -and $Extension -notin '.apk', '.xpi') {
            return @{ Type = 'Java archive'; Category = 'Executable'; Extensions = '.jar', '.war', '.ear', '.zip' }
        }
        if ($text.IndexOf('[Content_Types].xml', $ordinal) -ge 0) {
            $search = '.docx'
            if ($text.IndexOf('xl/', $ordinal) -ge 0) { $search = '.xlsx' }
            elseif ($text.IndexOf('ppt/', $ordinal) -ge 0) { $search = '.pptx' }
            return @{ Type = 'Office document (Open XML)'; Category = 'Document'; Extensions = $ZIP_EXTENSIONS; Search = $search }
        }
        $category = 'Archive'
        if ($Extension -in $OFFICE_ZIP_EXTENSIONS) { $category = 'Document' }
        elseif ($Extension -in '.apk', '.jar') { $category = 'Executable' }
        return @{ Type = 'ZIP archive'; Category = $category; Extensions = $ZIP_EXTENSIONS }
    }
    if ($text.StartsWith((ConvertFrom-HexByte 'D0CF11E0A1B11AE1'), $ordinal)) {
        $category = 'Document'
        if ($Extension -eq '.msg') { $category = 'Email' }
        elseif ($Extension -in '.msi', '.msp', '.mst') { $category = 'Executable' }
        elseif ($Extension -eq '.automaticdestinations-ms') { $category = 'Execution' }
        return @{ Type = 'OLE file (Office 97-2003, MSG, MSI or jump list)'; Category = $category; Extensions = $OLE_EXTENSIONS }
    }
    # A PDF may start with other data.
    if ($text.Substring(0, [Math]::Min(1024, $text.Length)).IndexOf('%PDF-', $ordinal) -ge 0) {
        return @{ Type = 'PDF document'; Category = 'Document'; Extensions = '.pdf' }
    }
    # Recycle Bin records have no magic value, but a version and a length that must match.
    # Read as two numbers: eight bytes can be too large for a signed 64-bit number.
    $version = if ((Get-HeaderNumber -Text $text -Offset 4 -Bytes 4) -eq 0) { Get-HeaderNumber -Text $text -Offset 0 -Bytes 4 } else { -1 }
    if (($version -eq 1 -and $Header.Length -eq 544) -or
        ($version -eq 2 -and $Header.Length -eq 28 + 2 * (Get-HeaderNumber -Text $text -Offset 24 -Bytes 4))) {
        # They keep the extension of the deleted file.
        return @{ Type = 'Recycle Bin record'; Category = 'FileSystem'; Extensions = @(); Search = @(); Keyword = 'recycle bin'; AnyName = $true }
    }
    # Version 5, two counters and the size of each record.
    if ((Get-HeaderNumber -Text $text -Offset 0 -Bytes 4) -eq 5 -and (Get-HeaderNumber -Text $text -Offset 12 -Bytes 4) -in 280, 800) {
        return @{ Type = 'Recycle Bin index (INFO2)'; Category = 'FileSystem'; Extensions = @(); Search = @(); Keyword = 'recycle bin'; AnyName = $true }
    }
    foreach ($signature in $EVIDENCE_SIGNATURES) {
        $offset = [int]$signature.Offset
        $magic = $signature.Magic
        if ($offset -eq 32769) {
            if ($Header.Iso -ceq $magic) { return $signature }
        } elseif ($text.Length -ge $offset + $magic.Length -and
            [string]::CompareOrdinal($text, $offset, $magic, 0, $magic.Length) -eq 0) {
            return $signature
        }
    }

    $sample = $text
    $utf16 = $text.StartsWith((ConvertFrom-HexByte 'FFFE'), $ordinal) -or $text.StartsWith((ConvertFrom-HexByte 'FEFF'), $ordinal)
    if ($utf16) { $sample = $text.Replace([string][char]0, '') }
    $plain = $sample.TrimStart([char]0xEF, [char]0xBB, [char]0xBF, [char]0xFF, [char]0xFE).TrimStart()
    if ($plain.StartsWith('Windows Registry Editor', $ordinal) -or $plain.StartsWith('REGEDIT4', $ordinal)) {
        return @{ Type = 'Registry export'; Category = 'Registry'; Extensions = '.reg', '.txt' }
    }
    if ($plain.StartsWith('<', $ordinal) -and $plain.IndexOf('<Task ', $ordinal) -ge 0 -and
        $plain.IndexOf('schemas.microsoft.com/windows/2004/02/mit/task', $ordinal) -ge 0) {
        # The file name is the name of the task, which can contain a dot.
        return @{ Type = 'Scheduled task (XML)'; Category = 'Persistence'; Extensions = '.xml'; Keyword = 'scheduled task'; AnyName = $true }
    }
    if ($plain.StartsWith('[Device Install Log]', $ordinal) -or $plain.StartsWith('[SetupAPI Log]', $ordinal)) {
        return @{ Type = 'Device installation log (setupapi)'; Category = 'EventLog'; Extensions = '.log', '.txt', '.old'; Keyword = 'usb activity' }
    }
    if ($plain.StartsWith('#Software: Microsoft Internet Information Services', $ordinal)) {
        return @{ Type = 'IIS web server log'; Category = 'EventLog'; Extensions = '.log', '.txt' }
    }
    if ($plain.StartsWith('#Software: Microsoft HTTP API', $ordinal)) {
        return @{ Type = 'HTTP.sys error log (HTTPERR)'; Category = 'EventLog'; Extensions = '.log', '.txt' }
    }
    if ($plain.IndexOf('<!DOCTYPE plist', $ordinal) -ge 0) {
        return @{ Type = 'Property list (XML)'; Category = 'Mobile'; Extensions = '.plist', '.xml' }
    }
    if ($sample -notmatch '[\x00-\x08\x0E-\x1A\x1C-\x1F]') { return @{ Type = 'Text'; Category = 'Text'; Extensions = @() } }
    if ((Get-HeaderNumber -Text $text -Offset 510 -Bytes 2) -eq 0xAA55) {
        return @{ Type = 'Disk image or boot sector'; Category = 'Disk'; Extensions = '.dd', '.img' }
    }
}

function Get-EvidenceType {
    <#
    .SYNOPSIS
        Recognize a file from its first bytes, name and extension.
    .OUTPUTS
        Type, Category, Artifact (what a well-known file name means), SearchExtensions and
        Keyword (what to look up tools for), Notes (file in the artifact knowledge base), Basis (Content, Name, Extension or Unknown)
        and Warnings.
    #>
    param([Parameter(Mandatory)][string]$LiteralPath)

    $name = [IO.Path]::GetFileName($LiteralPath)
    $extension = [IO.Path]::GetExtension($name).ToLowerInvariant()
    $content = Get-ContentType -Header (Read-EvidenceHeader $LiteralPath) -Extension $extension
    $isText = $content -and $content.Type -eq 'Text'
    $known = $content -and $content.Type -notin 'Text', 'Empty file'
    $warnings = @()

    $evidence = [ordered]@{
        Name = $name
        Extension = $extension
        Type = 'Unknown'
        Category = 'Other'
        Artifact = ''
        Basis = 'Unknown'
        SearchExtensions = @()
        Keyword = ''
        Notes = ''
        Warnings = @()
    }
    if ($content) {
        $evidence.Type = $content.Type
        $evidence.Category = $content.Category
        $evidence.Basis = 'Content'
    }
    if ($known) {
        $normal = @($content.Extensions)
        $search = if ($content.ContainsKey('Search')) { @($content.Search) } else { @($normal[0]) }
        if ($extension -in $normal -and $extension -notin $GENERIC_EXTENSIONS) { $search = @($extension) + $search }
        $evidence.SearchExtensions = @($search | Select-Object -Unique)
        $evidence.Keyword = "$($content.Keyword)"
        $evidence.Notes = "$($content.Notes)"
        $other = !$content.AnyName -and $extension -and $extension -notin $normal
        if ($other -and $extension -in ($BINARY_EXTENSIONS + $TEXT_EXTENSIONS)) {
            $warnings += "The content is '$($content.Type)', but the extension is $extension."
        } elseif ($other -and $content.Category -eq 'Executable' -and $extension -notin '.bin', '.raw', '.sample', '.vir', '.malware', '.mal') {
            $warnings += "Executable content with the unusual extension $extension."
        }
    } else {
        if ($extension) { $evidence.SearchExtensions = @($extension) }
        foreach ($category in $EVIDENCE_EXTENSIONS.Keys) {
            if ($extension -notin $EVIDENCE_EXTENSIONS[$category]) { continue }
            # Text is not an image, and a binary .log file is often a database log.
            if ($isText -and $category -in 'Memory', 'Disk') { continue }
            if (!$content -and $extension -eq '.log') { continue }
            $evidence.Category = $category
            if (!$content) {
                $evidence.Type = "$extension file (not confirmed by the content)"
                $evidence.Basis = 'Extension'
            }
        }
        if ($isText -and $extension -in $BINARY_EXTENSIONS) {
            $warnings += "The content is plain text, but the extension is $extension."
        }
    }

    foreach ($entry in $EVIDENCE_NAMES) {
        if ($name -notmatch $entry.Name) { continue }
        if ($evidence.Type -eq 'Empty file' -and $entry.Content -eq 'Unknown') { break }
        if ($entry.Content -and $evidence.Type -ne $entry.Content) {
            $actual = if ($entry.Content -eq 'Unknown') { "is '$($evidence.Type)'" } else { "is not '$($entry.Content)'" }
            $warnings += "The name suggests '$($entry.Artifact)', but the content $actual."
            break
        }
        $evidence.Artifact = $entry.Artifact
        $evidence.Category = $entry.Category
        $evidence.Keyword = $entry.Keyword
        $evidence.Notes = "$($entry.Notes)"
        $evidence.SearchExtensions = @($entry.Search | Where-Object { $_ })
        if (!$known -and !$isText) {
            $evidence.Type = $entry.Artifact
            $evidence.Basis = 'Name'
        }
        break
    }

    if ($name -match '[\u202A-\u202E\u2066-\u2069\u200E\u200F]') {
        $warnings += 'The name contains characters that change the text direction, which can hide the real extension.'
    }
    if ($extension -in $PROGRAM_EXTENSIONS) {
        $inner = [IO.Path]::GetExtension([IO.Path]::GetFileNameWithoutExtension($name)).Trim().ToLowerInvariant()
        if ($inner -in '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.rtf', '.txt', '.jpg', '.jpeg', '.png', '.gif', '.csv', '.html', '.zip') {
            $warnings += "Double extension: $inner$extension opens as a program, script or shortcut."
        }
    }
    if ($evidence.Type -eq 'Empty file') { $evidence.SearchExtensions = @() }
    if ($isText -and $evidence.Category -eq 'Script') { $evidence.Type = "Script ($extension)" }
    $evidence.Warnings = $warnings
    [pscustomobject]$evidence
}
