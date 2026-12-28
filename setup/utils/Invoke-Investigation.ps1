<#
.SYNOPSIS
    Describe a file or folder of evidence and suggest what to do next.

.DESCRIPTION
    Used by "dfirws - Investigate" in Explorer.

    For a file: type by content, warnings (wrong or double extension), size, times,
    hashes, Mark of the Web, named streams, and matching tools and right-click entries.

    For a folder: the files are recognized by content and name and grouped by kind of
    evidence (event logs, registry hives, memory images and so on) in a suggested order
    of work, with matching right-click entries and all warnings.

    For common artifacts it also says what they show and what they do not prove. The full notes,
    with sources, are in C:\enrichment\knowledge.

    Nothing is run, opened or parsed: the script reads the first bytes of each file and
    hashes a single file. The Authenticode signature is not checked by default. That can be
    slow, and Windows then parses the untrusted file. Use -CheckSignature to include it.

    The report is saved in an investigate-* folder under the current directory
    (Desktop\readwrite from the Explorer menu) and is listed by Open-CaseResults.ps1.

.PARAMETER CheckSignature
    Also check the Authenticode signature of a single file.

.PARAMETER HashLarge
    Also hash a file larger than 2 GB, which can take a long time.

.EXAMPLE
    Invoke-Investigation.ps1 .\invoice.pdf.exe
    Invoke-Investigation.ps1 .\setup.exe -CheckSignature
    Invoke-Investigation.ps1 C:\case\collection
#>
param(
    [Parameter(Mandatory, Position = 0)][string]$Path,
    [switch]$CheckSignature,
    [switch]$HashLarge,
    [string]$OutputRoot = $PWD.ProviderPath,
    [string]$ToolsJsonPath = '',
    [string]$KnowledgePath = 'C:\enrichment\knowledge\windows'
)

$ErrorActionPreference = 'Stop'
# findtool.ps1 has parameters with the same names, and dot-sourcing it resets them.
$options = @{ Path = $Path; MetadataPath = $ToolsJsonPath }
. (Join-Path $PSScriptRoot 'findtool.ps1')

$HASH_LIMIT = 2GB
$MAX_TOOLS = 10
$MAX_EXAMPLES = 3
$MAX_KEYWORD_TOOLS = 3
$MAX_FOLDER_WARNINGS = 20

# Suggested order of work. Group is the folder menu ("dfirws - Folder: <Group>") that fits.
$ORDER = @(
    @{ Category = 'Memory'; Title = 'Memory images and dumps'; Why = 'Processes, network connections and keys that are not on disk.'; Group = '' }
    @{ Category = 'Disk'; Title = 'Disk images'; Why = 'Extract or mount them first. Most other evidence is inside.'; Group = 'Disk and filesystem' }
    @{ Category = 'EventLog'; Title = 'Logs'; Why = 'A Sigma scan and a timeline give a first overview of what happened and when.'; Group = 'Event logs' }
    @{ Category = 'Execution'; Title = 'Traces of programs and opened files'; Why = 'Points to programs that ran and files that were opened.'; Group = '' }
    @{ Category = 'Registry'; Title = 'Registry and directory databases'; Why = 'Persistence, users, devices and settings.'; Group = '' }
    @{ Category = 'Persistence'; Title = 'Scheduled tasks and WMI'; Why = 'Programs that start by themselves. Most of them are a normal part of Windows.'; Group = '' }
    @{ Category = 'FileSystem'; Title = 'File system metadata'; Why = 'File activity, including deleted files.'; Group = 'Windows artifacts' }
    @{ Category = 'Browser'; Title = 'Browser data'; Why = 'Downloads and visited sites.'; Group = 'Browser artifacts' }
    @{ Category = 'Email'; Title = 'Email'; Why = 'A common way in.'; Group = '' }
    @{ Category = 'Network'; Title = 'Network captures'; Why = 'Command and control, and data that left.'; Group = '' }
    @{ Category = 'Executable'; Title = 'Programs'; Why = 'Scan first, then analyze what stands out.'; Group = 'Scan' }
    @{ Category = 'Script'; Title = 'Scripts'; Why = 'Read or deobfuscate them. Do not run them.'; Group = 'Scan' }
    @{ Category = 'Document'; Title = 'Documents'; Why = 'Look for macros, links and embedded files.'; Group = 'Scan' }
    @{ Category = 'Mobile'; Title = 'Mobile and macOS data'; Why = 'Use a LEAPP parser on a full extraction.'; Group = 'Mobile forensics' }
    @{ Category = 'Database'; Title = 'Databases'; Why = 'Application data without a well-known name.'; Group = '' }
    @{ Category = 'Archive'; Title = 'Archives'; Why = 'Extract to readwrite and investigate the result.'; Group = '' }
)

function Get-FileDigest {
    # Several hashes in one read.
    param([string]$LiteralPath)
    $names = 'MD5', 'SHA1', 'SHA256'
    $hashers = @(foreach ($name in $names) {
        [Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::new($name))
    })
    $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
    $stream = [IO.File]::Open($LiteralPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
    try {
        $buffer = [byte[]]::new(4MB)
        while (($count = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
            foreach ($hasher in $hashers) { $hasher.AppendData($buffer, 0, $count) }
        }
    } finally { $stream.Dispose() }
    $digest = [ordered]@{}
    for ($i = 0; $i -lt $names.Count; $i++) {
        $digest[$names[$i]] = [Convert]::ToHexString($hashers[$i].GetHashAndReset())
        $hashers[$i].Dispose()
    }
    $digest
}

function Get-FileStreamReport {
    # Mark of the Web and the names of other alternate data streams.
    param([string]$LiteralPath)
    $report = [ordered]@{ MarkOfTheWeb = @(); NamedStreams = @() }
    if (!$IsWindows) { return $report }
    foreach ($stream in Get-Item -LiteralPath $LiteralPath -Force -Stream '*' | Where-Object Stream -ne ':$DATA') {
        if ($stream.Stream -eq 'Zone.Identifier') {
            if ($stream.Length -gt 64KB) {
                $report.MarkOfTheWeb = @("Zone.Identifier has an unusual size ($($stream.Length) bytes)")
                continue
            }
            $report.MarkOfTheWeb = @(Get-Content -LiteralPath $LiteralPath -Stream Zone.Identifier -TotalCount 20 |
                Where-Object { $_ -match '^(ZoneId|ReferrerUrl|HostUrl|LastWriterPackageFamilyName)=' } |
                ForEach-Object { ConvertTo-SafeText $_ })
        } else {
            $report.NamedStreams += [ordered]@{ Name = ConvertTo-SafeText $stream.Stream; Length = $stream.Length }
        }
    }
    $report
}

function Get-ArtifactNote {
    # The report block of an artifact in the knowledge base. Every value there is on one line.
    param([string]$Name)
    if (!$Name) { return }
    $file = Join-Path $KnowledgePath "$Name.yaml"
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { return }
    $note = [ordered]@{ Name = $Name; Title = ''; Confidence = ''; Reviewed = ''; Summary = ''; Shows = @(); DoesNotProve = @(); WatchOut = @(); File = $file }
    $lists = @{ shows = 'Shows'; does_not_prove = 'DoesNotProve'; watch_out = 'WatchOut' }
    $inReport = $false
    $list = ''
    foreach ($line in Get-Content -LiteralPath $file) {
        if ($line -match '^  (\w+):\s*(.*)$') {
            $inReport = $Matches[1] -eq 'report'
            switch ($Matches[1]) {
                'title' { $note.Title = $Matches[2] }
                'confidence' { $note.Confidence = $Matches[2] }
                'last_reviewed' { $note.Reviewed = $Matches[2] }
            }
        } elseif ($inReport -and $line -match '^    (\w+):\s*(.*)$') {
            if ($Matches[1] -eq 'summary') { $note.Summary = $Matches[2] } else { $list = $lists[$Matches[1]] }
        } elseif ($inReport -and $list -and $line -match '^      - (.+)$') {
            $note[$list] += $Matches[1]
        }
    }
    if ($note.Summary) { $note }
}

function Get-ActionText {
    param($Action)
    $text = $Action.Name
    if ($Action.Install -and !$Action.Installed) { $text += " (first run dfirws-install.ps1 $($Action.Install))" }
    $text
}

function Get-FileReport {
    param([IO.FileInfo]$File, [array]$Tools)

    $evidence = Get-EvidenceType -LiteralPath $File.FullName
    $data = [ordered]@{
        Path = $File.FullName
        Type = $evidence.Type
        Artifact = $evidence.Artifact
        Category = $evidence.Category
        Basis = $evidence.Basis
        Warnings = @($evidence.Warnings)
        Length = $File.Length
        CreationTimeUtc = $File.CreationTimeUtc.ToString('o')
        LastWriteTimeUtc = $File.LastWriteTimeUtc.ToString('o')
        Hashes = $null
        Signature = 'Not checked'
        Streams = Get-FileStreamReport $File.FullName
        ArtifactNote = Get-ArtifactNote $evidence.Notes
        Tools = @()
    }
    if ($File.Length -le $HASH_LIMIT -or $HashLarge) { $data.Hashes = Get-FileDigest $File.FullName }
    if ($CheckSignature) {
        $data.Signature = if ($IsWindows) {
            $signature = Get-AuthenticodeSignature -LiteralPath $File.FullName
            $signer = if ($signature.SignerCertificate) { ", $($signature.SignerCertificate.Subject)" } else { '' }
            ConvertTo-SafeText "$($signature.Status)$signer"
        } else { 'Not available on this system' }
    }
    $found = @(Find-DfirwsToolForFile -Tools $Tools -Evidence $evidence)
    $data.Tools = @($found | ForEach-Object { ConvertTo-DfirwsToolRecord -Tool $_.Tool -Actions $_.Actions })

    $lines = @(
        "File:      $(ConvertTo-SafeText $File.FullName)"
        "Type:      $($data.Type)$(if ($data.Artifact -and $data.Artifact -ne $data.Type) { " - $($data.Artifact)" })"
        "Size:      $($File.Length) bytes"
        "Created:   $($data.CreationTimeUtc)"
        "Modified:  $($data.LastWriteTimeUtc)"
    )
    if ($data.Hashes) {
        foreach ($name in $data.Hashes.Keys) { $lines += "{0,-10} {1}" -f "${name}:", $data.Hashes[$name] }
    } else {
        $lines += 'Hashes:    Skipped, the file is larger than 2 GB. Use -HashLarge.'
    }
    $lines += "Signature: $($data.Signature)$(if (!$CheckSignature) { '. Use -CheckSignature (Windows then parses the file).' })"
    $lines += if ($data.Streams.MarkOfTheWeb.Count) {
        'Mark of the Web:'
        $data.Streams.MarkOfTheWeb | ForEach-Object { "  $_" }
    } else { 'Mark of the Web: none in this copy' }
    foreach ($stream in $data.Streams.NamedStreams) { $lines += "Named stream: $($stream.Name) ($($stream.Length) bytes)" }
    if ($data.Warnings.Count) {
        $lines += ''
        $lines += $data.Warnings | ForEach-Object { "WARNING: $(ConvertTo-SafeText $_)" }
    }

    $note = $data.ArtifactNote
    if ($note) {
        $lines += ''
        $lines += "About $($note.Title):"
        $lines += "  $($note.Summary)"
        $parts = [ordered]@{ 'Shows' = $note.Shows; 'Does not prove' = $note.DoesNotProve; 'Watch out' = $note.WatchOut }
        foreach ($part in $parts.GetEnumerator()) {
            $lines += "  $($part.Key):"
            $lines += $part.Value | ForEach-Object { "    - $_" }
        }
        $lines += "  Confidence: $($note.Confidence), reviewed $($note.Reviewed). Sources and details: $($note.File)"
    }

    $lines += ''
    if (!$found.Count) {
        $lines += 'No tools for this file type. Try "dfirws - all files" in the right-click menu, or findtool <words>.'
    } else {
        $actions = @($found | Where-Object { $_.Actions.Count })
        if ($actions.Count) {
            $menus = @($actions.Actions.Extension | Select-Object -Unique)
            $lines += "Right-click entries for $($menus -join ' ') files:"
            foreach ($tool in $actions) {
                foreach ($action in $tool.Actions) { $lines += "  $(Get-ActionText $action)" }
            }
            if ($File.Extension -notin $menus) {
                $lines += "  They are not in the menu for this file name. To get them, copy the file to readwrite with the extension $($menus[0]). Do not open the copy."
            }
            $lines += ''
        }
        $others = @($found | Where-Object { !$_.Actions.Count })
        if ($others.Count) {
            $lines += 'Other tools:'
            foreach ($tool in $others | Select-Object -First $MAX_TOOLS) {
                $notes = "$($tool.Tool.Notes)".Trim()
                if ($notes -match '^(.+?[.!?])(\s|$)') { $notes = $Matches[1] }
                $lines += "  $($tool.Tool.Name): $notes"
            }
            if ($others.Count -gt $MAX_TOOLS) { $lines += "  and $($others.Count - $MAX_TOOLS) more, see report.json or findtool -Path" }
        }
    }
    [pscustomobject]@{ Data = $data; Lines = $lines; Rows = $null; Status = 'Completed' }
}

function Get-FolderReport {
    param([IO.DirectoryInfo]$Folder, [array]$Tools)

    $listErrors = @()
    # Does not follow links or junctions.
    $files = @(Get-ChildItem -LiteralPath $Folder.FullName -File -Recurse -Force -ErrorAction SilentlyContinue -ErrorVariable listErrors)
    $unreadable = @($listErrors | ForEach-Object { "$($_.TargetObject)" })
    $number = 0
    $rows = @(foreach ($file in $files) {
        $number++
        if ($number % 200 -eq 0) {
            Write-Progress -Activity 'Recognizing files' -Status "$number of $($files.Count)" -PercentComplete (100 * $number / $files.Count)
        }
        # Opening a link could read a file outside the evidence folder.
        if ($file.LinkType) { continue }
        try {
            $evidence = Get-EvidenceType -LiteralPath $file.FullName
        } catch {
            $unreadable += $file.FullName
            continue
        }
        [pscustomobject]@{
            Path = $file.FullName
            Length = $file.Length
            LastWriteTimeUtc = $file.LastWriteTimeUtc.ToString('o')
            Category = $evidence.Category
            Type = $evidence.Type
            Artifact = $evidence.Artifact
            Basis = $evidence.Basis
            Warnings = $evidence.Warnings -join ' '
            Search = $evidence.SearchExtensions
            Keyword = $evidence.Keyword
            Notes = $evidence.Notes
        }
    })
    Write-Progress -Activity 'Recognizing files' -Completed

    $lines = @(
        "Folder:    $(ConvertTo-SafeText $Folder.FullName)"
        "Files:     $($rows.Count) checked, $($unreadable.Count) could not be read"
        ''
    )
    $warned = @($rows | Where-Object Warnings)
    if ($warned.Count) {
        $lines += "Look at these first (warnings: $($warned.Count)):"
        foreach ($row in $warned | Select-Object -First $MAX_FOLDER_WARNINGS) {
            $lines += "  $(ConvertTo-SafeText ([IO.Path]::GetRelativePath($Folder.FullName, $row.Path)))"
            $lines += "    $(ConvertTo-SafeText $row.Warnings)"
        }
        if ($warned.Count -gt $MAX_FOLDER_WARNINGS) { $lines += "  and $($warned.Count - $MAX_FOLDER_WARNINGS) more in evidence.csv" }
        $lines += ''
    }

    $folderVerbs = @(foreach ($tool in $Tools) { Get-DfirwsFileAction -Tool $tool -Extensions 'directory' })
    $groups = @()
    foreach ($entry in $ORDER) {
        $members = @($rows | Where-Object Category -eq $entry.Category)
        if (!$members.Count) { continue }
        $extensions = @($members.Search | Where-Object { $_ } | Group-Object | Sort-Object Count -Descending | Select-Object -First 4 -ExpandProperty Name)
        $fileActions = @(foreach ($tool in $Tools) { Get-DfirwsFileAction -Tool $tool -Extensions $extensions }) |
            Sort-Object Name -Unique
        $folderActions = @(if ($entry.Group) { $folderVerbs | Where-Object Group -eq $entry.Group })
        # Tools without a menu entry. Keywords that match many tools, such as "memory
        # forensics", are too broad to suggest from. Of the others, keep the best matches.
        $keywords = @($members.Keyword | Where-Object { $_ } | Select-Object -Unique)
        $otherTools = @(foreach ($keyword in $keywords) {
            $matching = @(Find-DfirwsTool -Tools $Tools -Keyword $keyword)
            if (!$matching.Count -or $matching.Count -gt $MAX_KEYWORD_TOOLS) { continue }
            $terms = @(Get-SearchTerm $keyword)
            ($matching | Group-Object { Get-KeywordRank -Tool $_ -Keyword $keyword -Terms $terms } | Sort-Object { [int]$_.Name } | Select-Object -First 1).Group
        }) |
            Where-Object { !@(Get-DfirwsFileAction -Tool $_ -Extensions (@($extensions) + 'directory')).Count } |
            Select-Object -ExpandProperty Name -Unique
        $kinds = @($members | Group-Object { if ($_.Artifact) { $_.Artifact } else { $_.Type } } | Sort-Object Count -Descending)
        $notes = @($members.Notes | Where-Object { $_ } | Select-Object -Unique | ForEach-Object { Get-ArtifactNote $_ })
        $groups += [ordered]@{
            Category = $entry.Category
            Files = $members.Count
            Kinds = @($kinds | ForEach-Object { [ordered]@{ Name = $_.Name; Files = $_.Count } })
            FolderActions = @($folderActions | ForEach-Object { Get-ActionText $_ })
            FileActions = @($fileActions | ForEach-Object { Get-ActionText $_ })
            OtherTools = @($otherTools)
            ArtifactNotes = $notes
        }
        $lines += "$($groups.Count). $($entry.Title): $($members.Count)"
        $lines += "   $($entry.Why)"
        foreach ($kind in $kinds | Select-Object -First 6) {
            $examples = @($kind.Group | Select-Object -First $MAX_EXAMPLES | ForEach-Object {
                ConvertTo-SafeText ([IO.Path]::GetRelativePath($Folder.FullName, $_.Path)) 120
            })
            $lines += "   - $($kind.Name): $($kind.Count) ($($examples -join ', ')$(if ($kind.Count -gt $MAX_EXAMPLES) { ', ...' }))"
        }
        foreach ($note in $notes) { $lines += "   Note on $($note.Title): $($note.Summary)" }
        if ($folderActions.Count) {
            $lines += "   On the folder, `"dfirws - Folder: $($entry.Group)`": $(@($folderActions | ForEach-Object { Get-ActionText $_ }) -join '; ')"
        }
        if ($fileActions) {
            $lines += "   On a file: $(@($fileActions | Select-Object -First 8 | ForEach-Object { Get-ActionText $_ }) -join '; ')"
        }
        if ($otherTools) {
            $lines += "   Other tools (see findtool <name>): $(@($otherTools) -join '; ')"
        }
        $lines += ''
    }
    if (!$groups.Count) { $lines += 'No known kinds of evidence found.', '' }
    $rest = @($rows | Where-Object { $_.Category -notin $ORDER.Category })
    if ($rest.Count) { $lines += "Other files: $($rest.Count) (text, media or unknown), see evidence.csv" }

    [pscustomobject]@{
        Data = [ordered]@{
            Path = $Folder.FullName
            FileCount = $rows.Count
            WarningCount = $warned.Count
            Unreadable = $unreadable
            Evidence = $groups
        }
        Lines = $lines
        Rows = @($rows | Select-Object * -ExcludeProperty Search, Keyword, Notes)
        Status = if ($unreadable.Count) { 'Partial' } else { 'Completed' }
    }
}

$started = [datetime]::UtcNow
$item = Get-Item -LiteralPath $options.Path -Force
if ($item -isnot [IO.FileInfo] -and $item -isnot [IO.DirectoryInfo]) { throw "Expected a file or folder: $($options.Path)" }
$metadataPath = if ($options.MetadataPath) { $options.MetadataPath } else { Get-DfirwsMetadataPath }
$tools = @(Get-DfirwsToolEntry -ToolsJsonPath $metadataPath)
if (!$tools.Count) { Write-Warning "No tool metadata in $metadataPath. Few tools are suggested." }
$tools += Get-DfirwsMenuTool

# Finish reading before the output folder is created: it can be inside the evidence folder.
$report = if ($item -is [IO.DirectoryInfo]) { Get-FolderReport $item $tools } else { Get-FileReport $item $tools }

$run = Join-Path (Get-Item -LiteralPath $OutputRoot).FullName "investigate-$($started.ToString('yyyyMMddTHHmmssZ'))-$([guid]::NewGuid().ToString('N'))"
[IO.Directory]::CreateDirectory($run) | Out-Null
$outputs = @('report.txt', 'report.json')
$report.Lines | Set-Content -LiteralPath (Join-Path $run 'report.txt')
$report.Data | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'report.json')
if ($null -ne $report.Rows) {
    $outputs += 'evidence.csv'
    if ($report.Rows.Count) {
        $report.Rows | Export-Csv -LiteralPath (Join-Path $run 'evidence.csv')
    } else {
        '"Path","Length","LastWriteTimeUtc","Category","Type","Artifact","Basis","Warnings"' | Set-Content -LiteralPath (Join-Path $run 'evidence.csv')
    }
}
[ordered]@{
    Action = 'Investigate'
    InputPath = $item.FullName
    StartedUtc = $started.ToString('o')
    Status = $report.Status
    Outputs = $outputs
} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'run.json')

$report.Lines
''
"Saved $run"
