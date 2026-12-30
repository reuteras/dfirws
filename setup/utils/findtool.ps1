<#
.SYNOPSIS
    Find dfirws tools by keyword, tag, file extension or evidence path.

.DESCRIPTION
    Searches the tool metadata in C:\downloads\dfirws\tools_*.json (name,
    category, tags, notes, tips, usage, file extensions and menus) and prints
    matching tools with a short description, how to run or install them and their
    right-click menus. A search for a file extension (evtx, .evtx, *.evtx or
    -Extension) also lists the right-click actions for it. Every word must match. Common synonyms are included, for
    example "eventlog" also finds "event log" and "evtx", and are listed last.

    -Path recognizes a file by its content, name and extension, and warns when they
    do not agree. It only reads the first bytes of the file.

.PARAMETER Json
    Return the result as JSON, for scripts and AI assistants.

.EXAMPLE
    findtool evtx
    findtool deobfuscate javascript
    findtool lateral movement -Json
    findtool -Extension .pcap
    findtool -Tag sigma
    findtool pdf -Detailed
    findtool -Path 'C:\case\System.evtx'
#>
param (
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Keyword = @(),
    [string]$Tag = "",
    [string]$Extension = "",
    [switch]$Detailed,
    [string]$Path = "",
    [string]$ToolsJsonPath = "",
    [switch]$Json
)

. (Join-Path $PSScriptRoot "evidence-type.ps1")

# Other ways to say the same thing. The search text and the metadata are compared in
# lower case with spaces instead of hyphens.
$SEARCH_SYNONYMS = @{
    "active directory" = @("ntds", "domain controller", "bloodhound")
    "autoruns"         = @("persistence", "autostart")
    "browser history"  = @("browser forensics", "web history")
    "chat"             = @("slack", "teams", "discord")
    "credential"       = @("password")
    "deobfuscate"      = @("deobfuscation", "deobfuscator")
    "deobfuscation"    = @("deobfuscate", "deobfuscator")
    "disk image"       = @("disk forensics", "e01", "vmdk")
    "event log"        = @("eventlog", "evtx")
    "eventlog"         = @("event log", "evtx")
    "hive"             = @("registry")
    "ioc"              = @("indicator")
    "js"               = @("javascript")
    "lateral movement" = @("psexec", "rdp", "remote desktop", "logon")
    "macos"            = @("mac os", "mach o", "macho")
    "macro"            = @("vba")
    "mail"             = @("email", "outlook")
    "memory dump"      = @("memory forensics", "memory image", "minidump")
    "mft"              = @("ntfs")
    "mobile"           = @("android", "ios")
    "network traffic"  = @("pcap", "packet")
    "packed"           = @("packer", "unpack")
    "password"         = @("credential")
    "pcap"             = @("packet capture")
    "persistence"      = @("autoruns", "autostart", "run key")
    "phishing"         = @("email")
    "phone"            = @("android", "ios")
    "ps1"              = @("powershell")
    "ram"              = @("memory forensics", "memory image")
    "shortcut"         = @("lnk")
    "usb"              = @("removable")
    "web history"      = @("browser history", "browser forensics")
}

function Get-DfirwsToolEntry {
    # Reads all tools_*.json files (wrapper format written by
    # New-CreateToolFiles) and returns the tool objects.
    param (
        [Parameter(Mandatory = $true)] [string]$ToolsJsonPath
    )
    $tools = @()
    foreach ($file in @(Get-ChildItem -LiteralPath $ToolsJsonPath -Filter "tools_*.json" -File -ErrorAction SilentlyContinue)) {
        try {
            $json = Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json
        } catch {
            continue
        }
        $entries = if ($null -ne $json.Tools) { @($json.Tools) } else { @($json) }
        foreach ($tool in $entries) {
            if ($null -eq $tool.SourceType -or "$($tool.SourceType)" -eq "") {
                $tool | Add-Member -NotePropertyName SourceType -NotePropertyValue ($file.BaseName -replace "^tools_", "") -Force
            }
            $tools += $tool
        }
    }
    return $tools
}

function ConvertTo-SearchText {
    param([string]$Text)
    ($Text.ToLowerInvariant() -replace "[\s_-]+", " ").Trim()
}

function ConvertTo-SearchWord {
    # Without the plural s, so that "logs" also finds "log".
    # Without the * in "*.evtx".
    param([string]$Word)
    $Word = $Word -replace '^\*(?=\.)', ''
    if ($Word.Length -ge 4 -and $Word -match "[^su]s$") { return $Word.Substring(0, $Word.Length - 1) }
    $Word
}

function Get-SearchTerm {
    # Splits the search text into terms. A phrase with synonyms is one term. Returns
    # objects with Text (the word or phrase) and Synonyms.
    param([string]$Keyword)
    $words = @((ConvertTo-SearchText $Keyword) -split " " | Where-Object { $_ } | ForEach-Object { ConvertTo-SearchWord $_ })
    for ($i = 0; $i -lt $words.Count; $i++) {
        $phrase = if ($i + 1 -lt $words.Count) { "$($words[$i]) $($words[$i + 1])" } else { "" }
        if ($phrase -and $SEARCH_SYNONYMS.ContainsKey($phrase)) {
            [PSCustomObject]@{ Text = $phrase; Synonyms = $SEARCH_SYNONYMS[$phrase] }
            $i++
        } else {
            [PSCustomObject]@{ Text = $words[$i]; Synonyms = @($SEARCH_SYNONYMS[$words[$i]] | Where-Object { $_ }) }
        }
    }
}

function Test-SearchText {
    # Short words must be whole words ("js" does not match "json"), or start a word with
    # -Prefix ("mft" matches the name MFTBrowser).
    param([string]$Text, [string]$Word, [switch]$Prefix)
    if ($Word.Length -le 3) {
        $end = if ($Prefix) { "" } else { "(?![a-z0-9])" }
        return $Text -match "(?<![a-z0-9])$([regex]::Escape($Word))$end"
    }
    $Text.Contains($Word)
}

function Get-KeywordRank {
    # Returns 0 (best) to 5, or -1 when a term is missing.
    param([Parameter(Mandatory = $true)] $Tool, [Parameter(Mandatory = $true)] [string]$Keyword, [array]$Terms)

    $name = ConvertTo-SearchText "$($Tool.Name)"
    if ($name -eq (ConvertTo-SearchText $Keyword)) { return 0 }
    $topic = ConvertTo-SearchText (@($Tool.Name, $Tool.Category, ($Tool.Tags -join " "), ($Tool.FileExtensions -join " ")) -join " ")
    $menus = @($Tool.ContextMenu) | Where-Object { $_ } | ForEach-Object { "$($_.Name) $($_.Extension)" }
    $all = $topic + " " + (ConvertTo-SearchText (@($Tool.Notes, $Tool.Tips, $Tool.Usage, ($menus -join " ")) -join " "))

    $rank = 1
    foreach ($term in $Terms) {
        $termRank = if (Test-SearchText $name $term.Text -Prefix) { 1 }
            elseif (Test-SearchText $topic $term.Text) { 2 }
            elseif (Test-SearchText $all $term.Text) { 3 }
            elseif ($term.Text.Contains(" ") -and
                !@($term.Text -split " " | Where-Object { !(Test-SearchText $all $_) }).Count) { 4 }
            elseif (@($term.Synonyms | Where-Object { Test-SearchText $all $_ }).Count) { 5 }
            else { -1 }
        if ($termRank -lt 0) { return -1 }
        $rank = [Math]::Max($rank, $termRank)
    }
    $rank
}

function ConvertTo-ExtensionName {
    # "evtx", ".EVTX" and "*.evtx" are all ".evtx".
    param([string]$Text)
    $name = $Text.Trim().ToLowerInvariant() -replace '^\*(?=\.)', ''
    if ($name -and !$name.StartsWith('.')) { $name = ".$name" }
    $name
}

function Find-DfirwsTool {
    # Filters tools on keywords (all must match, see Get-KeywordRank), a tag and a file
    # extension (FileExtensions or ContextMenu). The best keyword matches are first.
    param (
        [AllowEmptyCollection()] [array]$Tools,
        [string]$Keyword = "",
        [string]$Tag = "",
        [string]$Extension = ""
    )
    $extensionFilter = ConvertTo-ExtensionName $Extension
    $terms = @(Get-SearchTerm $Keyword)
    $results = foreach ($tool in @($Tools)) {
        if ($Tag -ne "" -and -not (@($tool.Tags) | Where-Object { "$_" -eq $Tag.ToLower() })) {
            continue
        }
        if ($extensionFilter -ne "") {
            $extensions = @($tool.FileExtensions) + @(@($tool.ContextMenu) | ForEach-Object { $_.Extension }) |
                Where-Object { $_ } | ForEach-Object { "$_".ToLower() }
            if ($extensions -notcontains $extensionFilter) {
                continue
            }
        }
        $rank = 0
        if ($terms.Count) {
            $rank = Get-KeywordRank -Tool $tool -Keyword $Keyword -Terms $terms
            if ($rank -lt 0) { continue }
        }
        [PSCustomObject]@{ Rank = $rank; Tool = $tool }
    }
    return @($results | Sort-Object -Property Rank, @{ Expression = { "$($_.Tool.Name)" } } | ForEach-Object { $_.Tool })
}

function Get-DfirwsMenuTool {
    # The menus in right-click.reg do not belong to a tool. Returns them as one tool.
    param([string]$RegistryFile = (Join-Path $PSScriptRoot "../reg/right-click.reg"))
    $labels = @{}
    $entries = @()
    $key = ""
    foreach ($line in @(Get-Content -LiteralPath $RegistryFile -ErrorAction SilentlyContinue)) {
        if ($line -match '^\[(.+)\]$') { $key = $Matches[1]; continue }
        if ($line -match '^"MUIVerb"="(.+)"$') { $labels[$key] = $Matches[1]; continue }
        if ($line -notmatch '^@=') { continue }
        $verb = $key -replace '\\command$', ''
        $parent = $verb -replace '\\shell\\[^\\]+$', ''
        if ($verb -match '\\SystemFileAssociations\\(\.[^\\]+)\\shell\\dfirws\\') {
            $extension = $Matches[1]
            $group = if ($parent -match '\\shell\\dfirws$') { "" } else { $labels[$parent] }
        } elseif ($verb -match '\\Directory\\shell\\dfirws_folder_') {
            $extension = "directory"
            $group = $labels[$parent] -replace '^.*: ', ''
        } else { continue }
        $entries += [PSCustomObject]@{ Extension = $extension; Group = $group; Name = $labels[$verb]; RequiresInstall = "" }
    }
    [PSCustomObject]@{
        Name = "dfirws scripts"
        Category = "Utilities"
        SourceType = "dfirws"
        Tags = @()
        Notes = "Right-click actions that come with dfirws."
        FileExtensions = @()
        ContextMenu = $entries
    }
}

function Get-DfirwsFileAction {
    # The right-click entries of a tool for the extensions of a recognized file.
    param([Parameter(Mandatory = $true)] $Tool, [string[]]$Extensions)
    foreach ($menu in @($Tool.ContextMenu)) {
        if (!$menu -or $menu.Extension -notin $Extensions) { continue }
        $install = ""
        $installed = $true
        if ($menu.RequiresInstall) {
            $install = "-$($menu.RequiresInstall)"
            $installed = $false
            if ($env:ProgramFiles) {
                $installed = @(Get-DfirwsInstallList -Switches @($menu.RequiresInstall) -Tools @($Tool))[0].Installed
            }
        }
        [PSCustomObject]@{ Name = $menu.Name; Extension = $menu.Extension; Group = "$($menu.Group)"; Install = $install; Installed = $installed }
    }
}

function Find-DfirwsToolForFile {
    # Tools for the result of Get-EvidenceType, those with a right-click entry first.
    param([AllowEmptyCollection()] [array]$Tools, [Parameter(Mandatory = $true)] $Evidence)
    $found = [ordered]@{}
    $candidates = @(foreach ($extension in $Evidence.SearchExtensions) { Find-DfirwsTool -Tools $Tools -Extension $extension })
    if ($Evidence.Keyword) { $candidates += Find-DfirwsTool -Tools $Tools -Keyword $Evidence.Keyword }
    foreach ($tool in $candidates) {
        $id = "$($tool.Name)|$($tool.SourceType)"
        if (!$found.Contains($id)) {
            $found[$id] = [PSCustomObject]@{ Tool = $tool; Actions = @(Get-DfirwsFileAction -Tool $tool -Extensions $Evidence.SearchExtensions) }
        }
    }
    @($found.Values | Where-Object { $_.Actions.Count }) + @($found.Values | Where-Object { !$_.Actions.Count })
}

function ConvertTo-DfirwsToolRecord {
    # The fields of a tool for -Json and saved reports.
    param([Parameter(Mandatory = $true)] $Tool, [AllowEmptyCollection()] [array]$Actions = @())
    [ordered]@{
        Name = $Tool.Name
        Category = $Tool.Category
        Source = $Tool.SourceType
        Notes = "$($Tool.Notes)"
        Tips = "$($Tool.Tips)"
        Usage = "$($Tool.Usage)"
        Install = "$($Tool.InstallVerifyCommand)"
        SampleCommands = @($Tool.SampleCommands | Where-Object { $_ -and $_ -ne "N/A" })
        FileExtensions = @($Tool.FileExtensions | Where-Object { $_ })
        Tags = @($Tool.Tags | Where-Object { $_ })
        Homepage = "$($Tool.Homepage)"
        Actions = @($Actions)
    }
}

function Format-DfirwsTool {
    # Returns the text lines printed for one tool.
    param (
        [Parameter(Mandatory = $true)] $Tool,
        [switch]$Detailed
    )
    $lines = @()
    $notes = "$($Tool.Notes)".Trim()
    if (-not $Detailed -and $notes -match "^(.+?[.!?])(\s|$)") {
        $notes = $Matches[1]
    }
    $lines += "$($Tool.Name)  [$($Tool.Category)]  ($($Tool.SourceType))"
    if ($notes -ne "") {
        $lines += "  $notes"
    }
    if ("$($Tool.InstallVerifyCommand)" -ne "") {
        $lines += "  Install: $($Tool.InstallVerifyCommand)"
    }
    $sample = @($Tool.SampleCommands) | Where-Object { $_ -and $_ -ne "N/A" } | Select-Object -First 1
    if ($sample) {
        $lines += "  Run:     $sample"
    } elseif ("$($Tool.Usage)" -ne "" -and "$($Tool.Usage)" -ne "N/A" -and "$($Tool.Usage)" -ne "$($Tool.InstallVerifyCommand)") {
        $lines += "  Usage:   $($Tool.Usage)"
    }
    $menuExtensions = @(@($Tool.ContextMenu) | ForEach-Object { $_.Extension } | Where-Object { $_ } | Sort-Object -Unique)
    if ($menuExtensions.Count -gt 0) {
        $lines += "  Right-click: " + ($menuExtensions -join " ")
    }
    if ($Detailed) {
        if ("$($Tool.Tips)" -ne "") {
            $lines += "  Tips:    $($Tool.Tips)"
        }
        if (@($Tool.Tags).Count -gt 0) {
            $lines += "  Tags:    " + (@($Tool.Tags) -join ", ")
        }
        if (@($Tool.FileExtensions).Count -gt 0) {
            $lines += "  Files:   " + (@($Tool.FileExtensions) -join " ")
        }
        if ("$($Tool.Homepage)" -ne "") {
            $lines += "  Home:    $($Tool.Homepage)"
        }
    }
    return $lines
}

function Get-DfirwsInstallList {
    # Returns one object per dfirws-install.ps1 switch with a description taken
    # from the tool whose InstallVerifyCommand runs that switch, and whether the
    # tool is installed (installed-<name>.txt marker in C:\Program Files\dfirws).
    param (
        [Parameter(Mandatory = $true)] [string[]]$Switches,
        [AllowEmptyCollection()] [array]$Tools,
        [string]$MarkerPath = "${env:ProgramFiles}\dfirws"
    )
    # Switches whose marker file does not use the lower case switch name.
    $markerNames = @{ "visualstudiobuildtools" = "vsbuildtools" }
    foreach ($switch in ($Switches | Sort-Object)) {
        # Match on InstallVerifyCommand, then Usage, then the tool name without
        # spaces. A tool with the same name as the switch is preferred.
        $pattern = "dfirws-install(\.ps1)?\s+-$([regex]::Escape($switch))\b"
        $candidates = @(@($Tools) | Where-Object { "$($_.InstallVerifyCommand)" -match $pattern })
        if ($candidates.Count -eq 0) {
            $candidates = @(@($Tools) | Where-Object { "$($_.Usage)" -match $pattern })
        }
        if ($candidates.Count -eq 0) {
            $candidates = @(@($Tools) | Where-Object { ("$($_.Name)" -replace "\s", "") -eq $switch })
        }
        $tool = @($candidates | Where-Object { ("$($_.Name)" -replace "\s", "") -eq $switch }) + $candidates | Select-Object -First 1
        $description = ""
        $category = ""
        if ($null -ne $tool) {
            $category = "$($tool.Category)"
            $description = "$($tool.Notes)".Trim()
            if ($description -match "^(.+?[.!?])(\s|$)") {
                $description = $Matches[1]
            }
            if ($description -eq "") {
                $description = "$($tool.Name)"
            }
        }
        $marker = $switch.ToLower()
        if ($markerNames.ContainsKey($marker)) {
            $marker = $markerNames[$marker]
        }
        [PSCustomObject]@{
            Switch      = "-$switch"
            Installed   = (Test-Path -Path (Join-Path $MarkerPath "installed-$marker.txt"))
            Category    = $category
            Description = $description
        }
    }
}

function Format-DfirwsFileActions {
    param([AllowEmptyCollection()] [array]$Actions)
    foreach ($action in $Actions) {
        $availability = if (!$action.Install) { 'included in profile' }
            elseif ($action.Installed) { 'installed' }
            else { "requires install $($action.Install)" }
        "  Action: $($action.Name) ($availability)"
    }
}

function Get-DfirwsMetadataPath {
    $sandbox = "C:\downloads\dfirws"
    if (Test-Path -LiteralPath $sandbox) { return $sandbox }
    Join-Path $PSScriptRoot "..\..\downloads\dfirws"
}

# Only search when the script is executed directly; dot-sourcing (Pester tests)
# should only define the functions above.
if ($MyInvocation.InvocationName -ne ".") {
    $searchText = ($Keyword -join " ").Trim()
    $evidence = $null
    if ($Path) {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if ($item -is [IO.FileInfo]) {
            if ($Extension) { throw 'Use -Path or -Extension for a file search.' }
            $evidence = Get-EvidenceType -LiteralPath $item.FullName
        } elseif ($item -is [IO.DirectoryInfo] -and !$ToolsJsonPath) {
            # Keep supporting callers that pass a metadata directory as -Path.
            $ToolsJsonPath = $item.FullName
        } else {
            throw 'Pass an evidence file to -Path and a metadata directory to -ToolsJsonPath.'
        }
    }
    if ($searchText -eq "" -and $Tag -eq "" -and $Extension -eq "" -and !$evidence) {
        Write-Output "Usage: findtool [<words>] [-Tag <tag>] [-Extension <.ext> | -Path <file>] [-Detailed] [-Json]"
        Write-Output "Examples: findtool evtx    findtool deobfuscate javascript    findtool -Extension .pcap    findtool -Tag sigma"
        return
    }
    if (!$ToolsJsonPath) { $ToolsJsonPath = Get-DfirwsMetadataPath }

    $tools = @(Get-DfirwsToolEntry -ToolsJsonPath $ToolsJsonPath)
    # A single word can also be an extension: list its right-click actions.
    $actionExtension = ConvertTo-ExtensionName $(if ($Extension) { $Extension } else { $searchText })
    $menuTool = Get-DfirwsMenuTool
    if ($evidence -or $actionExtension -in $menuTool.ContextMenu.Extension) { $tools += $menuTool }
    $matchingTools = @(if ($evidence) {
        $filtered = @($tools)
        if ($searchText -or $Tag) { $filtered = @(Find-DfirwsTool -Tools $tools -Keyword $searchText -Tag $Tag) }
        Find-DfirwsToolForFile -Tools $filtered -Evidence $evidence
    } else {
        Find-DfirwsTool -Tools $tools -Keyword $searchText -Tag $Tag -Extension $Extension |
            ForEach-Object { [PSCustomObject]@{ Tool = $_; Actions = @(Get-DfirwsFileAction -Tool $_ -Extensions $actionExtension) } }
    })
    if ($Json) {
        [ordered]@{
            Query = [ordered]@{ Keyword = $searchText; Tag = $Tag; Extension = $Extension; Path = $Path }
            File = $evidence
            Tools = @($matchingTools | ForEach-Object { ConvertTo-DfirwsToolRecord -Tool $_.Tool -Actions $_.Actions })
        } | ConvertTo-Json -Depth 6
        return
    }
    if ($evidence) {
        $artifact = if ($evidence.Artifact) { ", $($evidence.Artifact)" } else { "" }
        Write-Output "Tools for $(ConvertTo-SafeText $evidence.Name) ($($evidence.Type)$artifact)"
        foreach ($warning in $evidence.Warnings) { Write-Output "WARNING: $(ConvertTo-SafeText $warning)" }
        Write-Output ""
    }
    if ($matchingTools.Count -eq 0) {
        Write-Output "No tools found."
        return
    }
    foreach ($match in $matchingTools) {
        Format-DfirwsTool -Tool $match.Tool -Detailed:$Detailed
        Format-DfirwsFileActions -Actions $match.Actions
        Write-Output ""
    }
    Write-Output "$($matchingTools.Count) tool(s) found."
}
