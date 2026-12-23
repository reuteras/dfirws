# Pester tests for setup/utils/evidence-type.ps1 and Invoke-Investigation.ps1.

BeforeAll {
    $script:investigate = Join-Path $PSScriptRoot '../setup/utils/Invoke-Investigation.ps1'
    . (Join-Path $PSScriptRoot '../setup/utils/evidence-type.ps1')

    function New-Evidence {
        # Text is written as one byte per character.
        param([string]$Name, [string]$Text)
        $file = Join-Path $TestDrive $Name
        [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file)) | Out-Null
        [IO.File]::WriteAllBytes($file, [Text.Encoding]::GetEncoding(28591).GetBytes($Text))
        $file
    }

    function Get-PeText {
        # The header fields that are read: PE offset, characteristics and subsystem.
        param([int]$Characteristics = 2, [int]$Subsystem = 3)
        $bytes = [byte[]]::new(512)
        [Text.Encoding]::ASCII.GetBytes('MZ').CopyTo($bytes, 0)
        $bytes[60] = 128
        [Text.Encoding]::ASCII.GetBytes('PE').CopyTo($bytes, 128)
        [BitConverter]::GetBytes([uint16]$Characteristics).CopyTo($bytes, 150)
        [BitConverter]::GetBytes([uint16]$Subsystem).CopyTo($bytes, 220)
        [Text.Encoding]::GetEncoding(28591).GetString($bytes)
    }

    $script:metadata = Join-Path $TestDrive 'metadata'
    [IO.Directory]::CreateDirectory($script:metadata) | Out-Null
    @{ Tools = @(
        @{ Name = 'pe tool'; Notes = 'Reads programs.'; FileExtensions = @('.exe'); ContextMenu = @(@{ Extension = '.exe'; Name = 'pe tool' }) }
        @{ Name = 'log tool'; Notes = 'Reads logs.'; FileExtensions = @('.evtx'); ContextMenu = @(
            @{ Extension = '.evtx'; Name = 'log tool' }
            @{ Extension = 'directory'; Group = 'Event logs'; Name = 'log tool (folder)' }) }
    ) } | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $script:metadata 'tools_test.json')

    function Invoke-TestInvestigation {
        param([string]$Path, [switch]$CheckSignature)
        $output = Join-Path $TestDrive "out-$([guid]::NewGuid())"
        [IO.Directory]::CreateDirectory($output) | Out-Null
        $lines = & $script:investigate $Path -OutputRoot $output -ToolsJsonPath $script:metadata -CheckSignature:$CheckSignature
        $run = (Get-ChildItem -LiteralPath $output -Directory).FullName
        [pscustomobject]@{
            Lines = $lines
            Run = $run
            Manifest = Get-Content -LiteralPath "$run/run.json" -Raw | ConvertFrom-Json
            Report = Get-Content -LiteralPath "$run/report.json" -Raw | ConvertFrom-Json
        }
    }
}

Describe 'Get-EvidenceType' {
    # Escapes instead of real control characters: the test data is written to an XML report.
    It 'recognizes <type> by content without an extension' -ForEach @(
        @{ text = 'ElfFile\x00'; type = 'Windows event log (EVTX)'; search = '.evtx' }
        @{ text = 'SQLite format 3\x00'; type = 'SQLite database'; search = '.sqlite' }
        @{ text = '\x7FELF'; type = 'ELF executable'; search = '.elf' }
        @{ text = '%PDF-1.7'; type = 'PDF document'; search = '.pdf' }
        @{ text = '\xCA\xFE\xBA\xBE\x00\x00\x00\x34'; type = 'Java class'; search = '.class' }
        @{ text = '\xCA\xFE\xBA\xBE\x00\x00\x00\x02'; type = 'Mach-O universal executable'; search = '.macho' }
        @{ text = 'PK\x03\x04xxxxxxxxxxxxxxxxxxxxxxxxxx\[Content_Types].xml ppt/'; type = 'Office document (Open XML)'; search = '.pptx' }
        @{ text = '\x00\x00\x00\x00\xEF\xCD\xAB\x89'; type = 'ESE database'; search = '.edb' }
        @{ zeros = 257; text = 'ustar'; type = 'Tar archive'; search = '.tar' }
        @{ zeros = 32769; text = 'CD001'; type = 'ISO 9660 image'; search = '.iso' }
    ) {
        $result = Get-EvidenceType (New-Evidence 'sample' (([string][char]0 * [int]$zeros) + [regex]::Unescape($text)))
        $result.Type | Should -Be $type
        $result.SearchExtensions[0] | Should -Be $search
        $result.Warnings | Should -BeNullOrEmpty
    }

    It 'tells a program, DLL and driver apart' {
        (Get-EvidenceType (New-Evidence 'a.exe' (Get-PeText))).Type | Should -Be 'Windows program (PE)'
        (Get-EvidenceType (New-Evidence 'a.dll' (Get-PeText -Characteristics 0x2002))).SearchExtensions | Should -Be '.dll'
        (Get-EvidenceType (New-Evidence 'a.sys' (Get-PeText -Subsystem 1))).SearchExtensions | Should -Be '.sys'
    }

    It 'warns about <name>' -ForEach @(
        @{ name = 'holiday.jpg'; expected = '*but the extension is .jpg*' }
        @{ name = 'update.dat'; expected = '*unusual extension .dat*' }
        @{ name = 'invoice.pdf.exe'; expected = 'Double extension: .pdf.exe*' }
        @{ name = "report$([char]0x202E)fdp.exe"; expected = '*text direction*' }
    ) {
        (Get-EvidenceType (New-Evidence $name (Get-PeText))).Warnings | Should -BeLike $expected
    }

    It 'warns about text in a binary format and a script behind a document name' {
        (Get-EvidenceType (New-Evidence 'System.evtx' 'plain text')).Warnings | Should -BeLike 'The content is plain text*'
        (Get-EvidenceType (New-Evidence 'invoice.pdf.js' 'var a = 1')).Warnings | Should -BeLike 'Double extension: .pdf.js*'
    }

    It 'does not warn about ordinary files' -ForEach @(
        @{ name = 'readme.txt'; text = 'hello' }, @{ name = 'setup.log'; text = 'started' }, @{ name = 'app.config.json'; text = '{}' }
        @{ name = 'cache.db'; text = 'SQLite format 3\x00' }, @{ name = 'book.docx'; text = 'PK\x03\x04' }
        @{ name = 'setup.msi'; text = '\xD0\xCF\x11\xE0\xA1\xB1\x1A\xE1' }
        @{ name = 'SYSTEM.LOG1'; text = 'regf' }, @{ name = 'edb.log'; text = '\x00\x01' }
        @{ name = 'unknown.bin'; text = '\x00\x01\x02' }
    ) {
        (Get-EvidenceType (New-Evidence $name ([regex]::Unescape($text)))).Warnings | Should -BeNullOrEmpty
    }

    It 'uses well-known names only when the content agrees' {
        $hive = Get-EvidenceType (New-Evidence 'a/SYSTEM' "regf`0")
        $hive.Artifact | Should -Be 'Windows system registry hive'
        $hive.SearchExtensions | Should -Be '.hiv'
        $program = Get-EvidenceType (New-Evidence 'b/SYSTEM' (Get-PeText))
        $program.Artifact | Should -Be ''
        $program.Category | Should -Be 'Executable'
        $program.Warnings | Should -BeLike '*registry hive*'
    }

    It 'handles empty and truncated files' {
        (Get-EvidenceType (New-Evidence 'empty.exe' '')).Type | Should -Be 'Empty file'
        (Get-EvidenceType (New-Evidence 'short.exe' 'MZ')).Category | Should -Be 'Executable'
        $bytes = 'MZ' + ("`0" * 58) + ("$([char]255)" * 4)
        (Get-EvidenceType (New-Evidence 'offset.exe' $bytes)).Type | Should -Be 'DOS or Windows program (MZ)'
    }

    It 'removes control and text direction characters from displayed text' {
        ConvertTo-SafeText "a$([char]27)[31m$([char]0x202E)b" | Should -Be 'a?[31m?b'
    }
}

Describe 'Invoke-Investigation' {
    It 'reports a renamed program without checking the signature' {
        $file = New-Evidence "Analyst's [1]/notes.txt" (Get-PeText)
        # The command exists only on Windows.
        if ($IsWindows) { Mock Get-AuthenticodeSignature { throw 'must not be called' } }
        $result = Invoke-TestInvestigation $file
        $result.Manifest.Status | Should -Be 'Completed'
        $result.Manifest.InputPath | Should -Be $file
        $result.Report.Signature | Should -Be 'Not checked'
        $result.Report.Hashes.SHA256 | Should -Be (Get-FileHash -LiteralPath $file).Hash
        $result.Report.Tools[0].Name | Should -Be 'pe tool'
        ($result.Lines -join "`n") | Should -Match 'the extension is \.txt'
        if ($IsWindows) { Should -Not -Invoke Get-AuthenticodeSignature }
    }

    It 'calculates the known hashes of a file' {
        $hashes = (Invoke-TestInvestigation (New-Evidence 'abc.txt' 'abc')).Report.Hashes
        $hashes.MD5 | Should -Be '900150983CD24FB0D6963F7D28E17F72'
        $hashes.SHA1 | Should -Be 'A9993E364706816ABA3E25717850C26C9CD0D89D'
        $hashes.SHA256 | Should -Be 'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD'
    }

    It 'checks the signature with -CheckSignature' -Skip:(!$IsWindows) {
        $result = Invoke-TestInvestigation (New-Evidence 'signed.exe' (Get-PeText)) -CheckSignature
        $result.Report.Signature | Should -Not -Be 'Not checked'
    }

    It 'shows the Mark of the Web without control characters' -Skip:(!$IsWindows) {
        $file = New-Evidence 'download.exe' (Get-PeText)
        Set-Content -LiteralPath $file -Stream Zone.Identifier "[ZoneTransfer]`nZoneId=3`nHostUrl=http://example.test/$([char]27)[2J"
        Set-Content -LiteralPath $file -Stream hidden 'data'
        $result = Invoke-TestInvestigation $file
        $result.Report.Streams.MarkOfTheWeb | Should -Be @('ZoneId=3', 'HostUrl=http://example.test/?[2J')
        $result.Report.Streams.NamedStreams[0].Name | Should -Be 'hidden'
    }

    It 'groups a folder by kind of evidence in the suggested order' {
        New-Evidence 'case/logs/System.evtx' "ElfFile`0" | Out-Null
        New-Evidence 'case/config/SYSTEM' "regf`0" | Out-Null
        New-Evidence 'case/invoice.pdf.exe' (Get-PeText) | Out-Null
        New-Evidence 'case/readme.txt' 'hello' | Out-Null
        $result = Invoke-TestInvestigation (Join-Path $TestDrive 'case')
        $result.Report.FileCount | Should -Be 4
        $result.Report.WarningCount | Should -Be 1
        $result.Report.Evidence.Category | Should -Be @('EventLog', 'Registry', 'Executable')
        $result.Report.Evidence[0].FolderActions | Should -Contain 'log tool (folder)'
        $result.Report.Evidence[2].FileActions | Should -Contain 'pe tool'
        @(Import-Csv -LiteralPath "$($result.Run)/evidence.csv").Count | Should -Be 4
    }

    It 'handles an empty folder and rejects a missing path' {
        $folder = Join-Path $TestDrive 'nothing'
        [IO.Directory]::CreateDirectory($folder) | Out-Null
        (Invoke-TestInvestigation $folder).Report.FileCount | Should -Be 0
        { & $script:investigate "$folder/missing" -OutputRoot $TestDrive -ToolsJsonPath $script:metadata } | Should -Throw
    }

    It 'is registered for files and folders without the signature check' {
        $reg = Get-Content "$PSScriptRoot/../setup/reg/right-click.reg"
        $reg | Should -Contain '[HKEY_LOCAL_MACHINE\Software\Classes\*\shell\dfirws_investigate\command]'
        $reg | Should -Contain '[HKEY_CLASSES_ROOT\Directory\shell\dfirws_investigate\command]'
        $commands = @($reg | Where-Object { $_ -match 'Invoke-Investigation\.ps1' -and $_ -match '^@=' })
        $commands.Count | Should -Be 2
        $commands | Should -Not -Match 'CheckSignature'
    }
}
