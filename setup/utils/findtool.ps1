<#
.SYNOPSIS
    Find dfirws tools by keyword, tag, file extension or evidence path.

.DESCRIPTION
    Searches the tool metadata in C:\downloads\dfirws\tools_*.json (name,
    category, tags, notes, tips and usage) and prints matching tools with a
    short description, how to run or install them and their right-click menus.

.EXAMPLE
    findtool evtx
    findtool -Extension .pcap
    findtool -Tag sigma
    findtool pdf -Detailed
    findtool -Path 'C:\case\System.evtx'
#>
param (
    [Parameter(Position = 0)]
    [string]$Keyword = "",
    [string]$Tag = "",
    [string]$Extension = "",
    [switch]$Detailed,
    [string]$Path = "",
    [string]$ToolsJsonPath = ""
)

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

function Find-DfirwsTool {
    # Filters tools on a keyword (substring in name, category, tags, notes, tips
    # or usage), a tag and a file extension (FileExtensions or ContextMenu).
    # Name matches are sorted first.
    param (
        [AllowEmptyCollection()] [array]$Tools,
        [string]$Keyword = "",
        [string]$Tag = "",
        [string]$Extension = ""
    )
    $extensionFilter = $Extension.Trim().ToLower()
    if ($extensionFilter -ne "" -and -not $extensionFilter.StartsWith(".")) {
        $extensionFilter = "." + $extensionFilter
    }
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
        $rank = 2
        if ($Keyword -ne "") {
            if ("$($tool.Name)" -like "*$Keyword*") {
                $rank = 0
            } else {
                $haystack = @($tool.Category, ($tool.Tags -join " "), $tool.Notes, $tool.Tips, $tool.Usage) -join " "
                if ($haystack -notlike "*$Keyword*") {
                    continue
                }
                $rank = 1
            }
        }
        [PSCustomObject]@{ Rank = $rank; Tool = $tool }
    }
    return @($results | Sort-Object -Property Rank, @{ Expression = { "$($_.Tool.Name)" } } | ForEach-Object { $_.Tool })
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
    param($Tool, [string]$Extension)
    foreach ($menu in $Tool.ContextMenu) {
        if ($menu.Extension -ne $Extension) { continue }
        $availability = if (!$menu.RequiresInstall) {
            'included in profile'
        } elseif ($env:ProgramFiles) {
            $install = Get-DfirwsInstallList -Switches @($menu.RequiresInstall) -Tools @($Tool)
            if ($install.Installed) { 'installed' } else { "requires install $($install.Switch)" }
        } else {
            "requires install -$($menu.RequiresInstall)"
        }
        "  Action: $($menu.Name) ($availability)"
    }
}

# Only search when the script is executed directly; dot-sourcing (Pester tests)
# should only define the functions above.
if ($MyInvocation.InvocationName -ne ".") {
    $evidence = $null
    if ($Path) {
        $item = Get-Item -LiteralPath $Path -ErrorAction Stop
        if ($item -is [IO.FileInfo]) {
            if ($Extension) { throw 'Use -Path or -Extension for a file search.' }
            $evidence = $item
            $Extension = $evidence.Extension
            if (!$Extension) {
                Write-Output "No extension-based tool matches for $($evidence.Name)."
                return
            }
        } elseif ($item -is [IO.DirectoryInfo] -and !$ToolsJsonPath) {
            # Keep supporting callers that pass a metadata directory as -Path.
            $ToolsJsonPath = $item.FullName
        } else {
            throw 'Pass an evidence file to -Path and a metadata directory to -ToolsJsonPath.'
        }
    }
    if ($Keyword -eq "" -and $Tag -eq "" -and $Extension -eq "") {
        Write-Output "Usage: findtool [<keyword>] [-Tag <tag>] [-Extension <.ext> | -Path <file>] [-Detailed]"
        Write-Output "Examples: findtool evtx    findtool -Extension .pcap    findtool -Tag sigma"
        return
    }
    if (!$ToolsJsonPath) {
        $ToolsJsonPath = "C:\downloads\dfirws"
        if (-not (Test-Path -LiteralPath $ToolsJsonPath)) {
            $ToolsJsonPath = Join-Path $PSScriptRoot "..\..\downloads\dfirws"
        }
    }
    if ($evidence) { Write-Output "Tools for $($evidence.Name) (extension $Extension)" }
    $matchingTools = @(Find-DfirwsTool -Tools (Get-DfirwsToolEntry -ToolsJsonPath $ToolsJsonPath) -Keyword $Keyword -Tag $Tag -Extension $Extension)
    if ($matchingTools.Count -eq 0) {
        Write-Output "No tools found."
        return
    }
    foreach ($tool in $matchingTools) {
        Format-DfirwsTool -Tool $tool -Detailed:$Detailed
        if ($evidence) { Format-DfirwsFileActions -Tool $tool -Extension $Extension }
        Write-Output ""
    }
    Write-Output "$($matchingTools.Count) tool(s) found."
}
