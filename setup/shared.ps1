# Windows Terminal gives a command started with wt.exe the environment of the caller. For the
# menus that is Explorer, which started before the sandbox PATH was set. --reloadEnvironment
# reads it from the registry, like a new terminal window does.
$TERMINAL_TAB_ARGS = '-w 0 new-tab --reloadEnvironment'

# Keep the selected path out of PowerShell source, including for names with apostrophes.
function New-ExplorerCommand {
    param([Parameter(Mandatory)][string]$Command)
    if ($Command.Contains('%1') -or -not $Command.Contains('$args[0]') -or $Command -match '[";\r\n]') {
        throw "Expected a single Terminal command with a literal path argument"
    }
    return '"C:\Program Files\Windows Terminal\TERMINAL_INSTALL_DIR\wt.exe" ' + $TERMINAL_TAB_ARGS + ' "C:\Program Files\PowerShell\7\pwsh.exe" -NoExit -WorkingDirectory C:\Users\WDAGUtilityAccount\Desktop\readwrite -CommandWithArgs "' + $Command + '" "%1"'
}

function ConvertTo-RegEscaped {
    # Escapes a string for use as a registry file string value: backslashes are
    # doubled and double quotes are backslash-escaped.
    param (
        [AllowEmptyString()]
        [string]$Value
    )
    return $Value.Replace("\", "\\").Replace('"', '\"')
}

function Get-OrdinalSorted {
    # Sorts items by a string key with ordinal comparison, identically in Windows
    # PowerShell 5.1 and PowerShell 7 (Sort-Object is culture-aware).
    param (
        [AllowEmptyCollection()]
        [object[]]$Items,
        [scriptblock]$Key
    )
    if ($Items.Count -lt 2) { return $Items }
    $keys = [string[]]@(foreach ($item in $Items) { & $Key $item })
    $sorted = [object[]]$Items.Clone()
    # The casts select Sort(Array keys, Array items, IComparer); without them
    # PowerShell picks an overload that sorts only the keys.
    [Array]::Sort([Array]$keys, [Array]$sorted, [System.Collections.IComparer][System.StringComparer]::Ordinal)
    return $sorted
}

function ConvertTo-ContextMenuRegLines {
    # Builds the lines of a .reg file from context menu entries (objects with
    # Extension, Group, Name, Command and Icon). Verbs are grouped in one submenu
    # per extension under SystemFileAssociations. Folder ("directory"),
    # all-files ("*"), .exe and .dll verbs get one top-level menu per group, see below.
    param (
        [AllowEmptyCollection()]
        [array]$Entries,
        [string]$Header,
        [string]$Source
    )
    $regLines = [System.Collections.Generic.List[string]]::new()
    $regLines.Add("Windows Registry Editor Version 5.00")
    $regLines.Add("")
    $regLines.Add($Header)
    $regLines.Add("; Built from the ContextMenu entries in the TOOL_DEFINITIONS of resources/download/${Source}.ps1.")
    $regLines.Add("")
    # Explorer shows at most 16 entries (verbs and groups together) in one
    # registry cascade menu and drops the rest without warning. The folder and
    # all-files menus collect verbs from every source, so each of their groups
    # gets its own top-level menu ("dfirws - Folder: Inventory") instead of a
    # submenu. The same goes for the groups of .exe and .dll, which many tools
    # handle. Other per-extension menus are small and keep their groups nested.
    $menuItems = @(foreach ($entry in @($Entries)) {
        $nestedGroup = $entry.Group
        if ($entry.Extension -in "directory", "*") {
            if ($entry.Extension -eq "directory") {
                $menuKey = "HKEY_CLASSES_ROOT\Directory\shell\dfirws_folder"
                $menuLabel = "dfirws - Folder"
            } else {
                $menuKey = "HKEY_LOCAL_MACHINE\Software\Classes\*\shell\dfirws_all"
                $menuLabel = "dfirws - all files"
            }
            if ($entry.Group) {
                $menuKey += "_" + $entry.Group.Replace(" ", "_")
                $menuLabel += ": " + $entry.Group
                $nestedGroup = ""
            }
        } else {
            $menuKey = "HKEY_LOCAL_MACHINE\Software\Classes\SystemFileAssociations\$($entry.Extension)\shell\dfirws"
            $suffix = $entry.Extension.Substring(1).ToUpperInvariant()
            $menuLabel = "dfirws - $suffix"
            if ($suffix -in "EXE", "DLL") {
                $menuLabel = "dfirws - PE ($suffix)"
                if ($entry.Group) {
                    $menuKey += "_" + $entry.Group.Replace(" ", "_")
                    $menuLabel += ": " + $entry.Group
                    $nestedGroup = ""
                }
            }
        }
        [PSCustomObject]@{
            Key     = $menuKey
            Label   = $menuLabel
            Group   = $nestedGroup
            Name    = $entry.Name
            Command = $entry.Command
            Icon    = $entry.Icon
        }
    })
    # Sort with ordinal comparison: culture-aware sorting differs between the host
    # (PowerShell 7) and the build sandboxes (Windows PowerShell 5.1), e.g. "*" before
    # or after ".apk", so identical menus produced different files.
    $menuGroups = @(@($menuItems) | Group-Object -Property Key)
    foreach ($menuGroup in (Get-OrdinalSorted -Items $menuGroups -Key { param($g) [string]$g.Name })) {
        $menuKey = $menuGroup.Name
        $menuLabel = $menuGroup.Group[0].Label
        $regLines.Add("[$menuKey]")
        $regLines.Add('"MUIVerb"="' + (ConvertTo-RegEscaped $menuLabel) + '"')
        $regLines.Add('"Position"="Top"')
        $regLines.Add('"SubCommands"=""')
        $regLines.Add("")
        # Multiple sources and on-demand installs can contribute to one group.
        # Derive the registry path from the label so imports merge in any order.
        $writtenGroups = @{}
        $usedVerbKeys = @{}
        foreach ($entry in (Get-OrdinalSorted -Items @($menuGroup.Group) -Key { param($e) [string]$e.Name + [char]0 + [string]$e.Command })) {
            $parentKey = "$menuKey\shell"
            if ($entry.Group) {
                $groupKey = "group-" + $entry.Group.Replace(" ", "_")
                if (!$writtenGroups.ContainsKey($groupKey)) {
                    $regLines.Add("[$parentKey\$groupKey]")
                    $regLines.Add('"MUIVerb"="' + (ConvertTo-RegEscaped $entry.Group) + '"')
                    $regLines.Add('"SubCommands"=""')
                    $regLines.Add("")
                    $writtenGroups[$groupKey] = $true
                }
                $parentKey += "\$groupKey\shell"
            }
            $verbKey = $entry.Name -replace "[^A-Za-z0-9_]", "_"
            if ($verbKey -eq "") {
                $verbKey = "verb"
            }
            $verbSuffix = 2
            while ($usedVerbKeys.ContainsKey($verbKey)) {
                $verbKey = ($entry.Name -replace "[^A-Za-z0-9_]", "_") + "_$verbSuffix"
                $verbSuffix++
            }
            $usedVerbKeys[$verbKey] = $true
            $regLines.Add("[$parentKey\$verbKey]")
            $regLines.Add('"MUIVerb"="' + (ConvertTo-RegEscaped $entry.Name) + '"')
            if ($entry.Icon -ne "") {
                $regLines.Add('"Icon"="' + (ConvertTo-RegEscaped $entry.Icon) + '"')
            }
            $regLines.Add("")
            $regLines.Add("[$parentKey\$verbKey\command]")
            $regLines.Add('@="' + (ConvertTo-RegEscaped $entry.Command) + '"')
            $regLines.Add("")
        }
    }
    return ,$regLines
}

function Get-ContextMenuEntry {
    # Checks the ContextMenu entries of tool definitions and returns one object
    # per verb. Takes the hashtables in TOOL_DEFINITIONS as well as the objects
    # read back from tools_<source>.json, so Update-ContextMenuFiles and the host
    # verification build exactly what New-CreateToolFiles builds.
    param (
        [AllowEmptyCollection()]
        [array]$ToolDefinitions,
        [string]$Source
    )
    $entries = foreach ($tool in @($ToolDefinitions)) {
        foreach ($menu in @($tool.ContextMenu)) {
            if ($null -eq $menu) { continue }
            if ($menu -isnot [System.Collections.IDictionary] -and $menu -isnot [System.Management.Automation.PSCustomObject]) {
                Write-SynchronizedLog "Warning: ContextMenu entry for $($tool.Name) in $Source is not a hashtable, skipping."
                continue
            }
            $menuExtension = ("$($menu.Extension)").ToLower()
            $menuName = "$($menu.Name)"
            $menuGroup = "$($menu.Group)"
            if ($menuGroup -and $menuGroup -notmatch '^[a-z0-9]+(?: [a-z0-9]+)*$') {
                Write-SynchronizedLog "Warning: Invalid context menu group '$menuGroup' for '$menuName', skipping."
                continue
            }
            # Metadata from a build sandbox that was skipped can hold the older command.
            $menuCommand = "$($menu.Command)" -replace '(\\wt\.exe" )-w 0 (?!new-tab )', "`$1$TERMINAL_TAB_ARGS "
            $menuIcon = "$($menu.Icon)"
            $menuRequiresInstall = ("$($menu.RequiresInstall)").ToLower()
            if ($menuRequiresInstall -ne "" -and $menuRequiresInstall -notmatch "^[a-z0-9]+$") {
                Write-SynchronizedLog "Warning: ContextMenu entry '$($menu.Name)' for $($tool.Name) in $Source has an invalid RequiresInstall '$($menu.RequiresInstall)' (use the dfirws-install.ps1 switch name), skipping."
                continue
            }
            if ($menuExtension -notin @("*", "directory") -and $menuExtension -notmatch "^\.[a-z0-9_-]+$") {
                Write-SynchronizedLog "Warning: ContextMenu entry '$menuName' for $($tool.Name) in $Source has an invalid extension '$menuExtension' (use .ext, directory or *), skipping."
                continue
            }
            if ($menuName -eq "" -or $menuCommand -eq "") {
                Write-SynchronizedLog "Warning: ContextMenu entry for $($tool.Name) in $Source is missing Name or Command, skipping."
                continue
            }
            [PSCustomObject]@{
                Extension = $menuExtension
                Group     = $menuGroup
                Name      = $menuName
                Command   = $menuCommand
                Icon      = $menuIcon
                RequiresInstall = $menuRequiresInstall
            }
        }
    }
    # The same verb can be declared by two delivery channels for one tool.
    return ,@($entries | Sort-Object -Property RequiresInstall, Extension, Name, Command -Unique)
}

function Write-ContextMenuFiles {
    # Writes the right-click context menu registry fragments of one source.
    # start_sandbox.ps1 imports right_click_<source>.reg and replaces the
    # TERMINAL_INSTALL_DIR placeholder with the installed Windows Terminal
    # version directory (same mechanism as setup\reg\right-click.reg).
    #
    # Entries with RequiresInstall = "<Name>" belong to tools that are installed
    # on demand with dfirws-install.ps1 -<Name>. They are written to
    # ondemand_right_click_<source>_<name>.reg instead, which is not imported at
    # startup. Install-<Name> in wscommon.ps1 imports it with
    # Import-OnDemandContextMenu after a successful install.
    param (
        [AllowEmptyCollection()]
        [array]$Entries,
        [Parameter(Mandatory=$True)] [string]$Source,
        [Parameter(Mandatory=$True)] [string]$Directory
    )
    if (Test-Path -Path "$Directory\right_click_${Source}.reg") {
        Remove-Item -Force "$Directory\right_click_${Source}.reg" | Out-Null 2>&1
    }
    Get-ChildItem -Path $Directory -Filter "ondemand_right_click_${Source}_*.reg" -File -ErrorAction SilentlyContinue |
        Remove-Item -Force -ErrorAction SilentlyContinue

    $startupEntries = @($Entries | Where-Object { $_.RequiresInstall -eq "" })
    $startupHeader = "; right_click_${Source}.reg - autogenerated during setup. Do not edit manually."
    $startupLines = ConvertTo-ContextMenuRegLines -Entries $startupEntries -Header $startupHeader -Source $Source
    Set-Content -Path "$Directory\right_click_${Source}.reg" -Value ($startupLines -join "`r`n") -Encoding Ascii

    foreach ($installGroup in (@($Entries) | Where-Object { $_.RequiresInstall -ne "" } | Group-Object -Property RequiresInstall)) {
        $onDemandFile = "ondemand_right_click_${Source}_$($installGroup.Name).reg"
        $onDemandHeader = "; $onDemandFile - autogenerated during setup. Do not edit manually. Imported by dfirws-install.ps1 -$($installGroup.Name)."
        $onDemandLines = ConvertTo-ContextMenuRegLines -Entries @($installGroup.Group) -Header $onDemandHeader -Source $Source
        Set-Content -Path "$Directory\$onDemandFile" -Value ($onDemandLines -join "`r`n") -Encoding Ascii
    }
}

function Update-ContextMenuFiles {
    # Rebuilds the context menu fragments of every source from the ContextMenu
    # entries in tools_<source>.json. The build sandboxes (Go, Rust, Node and
    # others) are skipped when their tools are unchanged, so without this their
    # menus would keep the layout of an older generator. Takes about a second
    # and needs no network or sandbox. Returns the sources it rebuilt.
    param (
        [string]$Directory = ".\downloads\dfirws",
        [AllowEmptyCollection()]
        [string[]]$ExcludedTools = @()
    )
    foreach ($json in (Get-ChildItem -LiteralPath $Directory -Filter "tools_*.json" -File -ErrorAction SilentlyContinue | Sort-Object Name)) {
        $source = $json.BaseName.Substring("tools_".Length)
        try {
            $doc = Get-Content -LiteralPath $json.FullName -Raw | ConvertFrom-Json
        } catch {
            Write-SynchronizedLog "Warning: Could not read $($json.Name), its context menus were not rebuilt: $_"
            continue
        }
        $tools = @($doc.Tools | Where-Object { $_ -and $_.Name -notin $ExcludedTools })
        $entries = Get-ContextMenuEntry -ToolDefinitions $tools -Source $source
        Write-ContextMenuFiles -Entries $entries -Source $source -Directory $Directory
        $source
    }
}

# Values of the variables that shortcuts in TOOL_DEFINITIONS can use, as they are
# in the sandbox. The host replaces them when it builds the shortcuts.
$SHORTCUT_VARIABLES = @{
    'HOME'             = 'C:\Users\WDAGUtilityAccount'
    'TOOLS'            = 'C:\Tools'
    'GIT_PATH'         = 'C:\git'
    'VENV'             = 'C:\venv'
    'env:ProgramFiles' = 'C:\Program Files'
    'POWERSHELL_EXE'   = 'C:\Program Files\PowerShell\7\pwsh.exe'
    'CLI_TOOL_ARGS'    = "$TERMINAL_TAB_ARGS C:\Program Files\PowerShell\7\pwsh.exe -NoExit"
}

function Get-ShortcutEntry {
    # Returns the shortcuts of the tools with the variables replaced. Path is
    # relative to the dfirws folder on the desktop.
    param (
        [AllowEmptyCollection()] [array]$ToolDefinitions,
        [Parameter(Mandatory=$True)] [string]$Terminal
    )
    $variables = $SHORTCUT_VARIABLES + @{ 'CLI_TOOL' = $Terminal }
    $root = "$($variables['HOME'])\Desktop\dfirws\"
    foreach ($tool in $ToolDefinitions) {
        foreach ($shortcut in $tool.Shortcuts) {
            if (!$shortcut -or !$shortcut.Lnk) { continue }
            $values = @{}
            foreach ($field in 'Lnk', 'Target', 'Args', 'Icon', 'WorkDir') {
                $values[$field] = [regex]::Replace("$($shortcut.$field)", '\$\{([^}]+)\}', {
                    param($match)
                    $name = $match.Groups[1].Value
                    if (!$variables.ContainsKey($name)) { throw "Unknown variable $name in a shortcut of $($tool.Name)" }
                    $variables[$name]
                })
            }
            if (!$values.Lnk.StartsWith($root) -or !$values.Target) { throw "Invalid shortcut $($values.Lnk) of $($tool.Name)" }
            [PSCustomObject]@{
                Tool    = $tool.Name
                Path    = $values.Lnk.Substring($root.Length)
                Target  = $values.Target
                Args    = $values.Args
                Icon    = $values.Icon
                WorkDir = if ($values.WorkDir) { $values.WorkDir } else { "$($variables['HOME'])\Desktop" }
            }
        }
    }
}

function Update-ShortcutArchive {
    # Creates the shortcuts of all tools and saves them in shortcuts.zip, which
    # dfirws_folder.ps1 unpacks at startup. That takes less than a second, while
    # creating them one by one in the sandbox takes several. manifest.json in the
    # archive has the values that must match. Returns the number of shortcuts.
    param (
        [string]$Directory = ".\downloads\dfirws",
        [string]$TerminalArchive = ".\downloads\terminal.zip",
        [AllowEmptyCollection()] [string[]]$ExcludedTools = @()
    )
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = Join-Path (Resolve-Path -LiteralPath $Directory).Path 'shortcuts.zip'
    # Without a new archive the sandbox must not use an old one.
    Remove-Item -LiteralPath $archive -Force -ErrorAction SilentlyContinue
    if (!(Test-Path -LiteralPath $TerminalArchive)) { throw "$TerminalArchive is missing" }
    $zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $TerminalArchive).Path)
    try { $folder = @($zip.Entries | ForEach-Object { ($_.FullName -split '[\\/]')[0] } | Where-Object { $_ -like 'terminal*' } | Sort-Object -Unique)[-1] } finally { $zip.Dispose() }
    if (!$folder) { throw "No terminal folder in $TerminalArchive" }
    $terminal = "C:\Program Files\Windows Terminal\$folder\wt.exe"

    $tools = @(foreach ($json in (Get-ChildItem -LiteralPath $Directory -Filter "tools_*.json" -File)) {
        (Get-Content -LiteralPath $json.FullName -Raw | ConvertFrom-Json).Tools | Where-Object { $_ -and $_.Name -notin $ExcludedTools }
    })
    $entries = @(Get-ShortcutEntry -ToolDefinitions $tools -Terminal $terminal)
    # A short path: the shortcut names are long and Windows limits the full path.
    $work = Join-Path ([IO.Path]::GetTempPath()) "dfirws-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try {
        $shell = New-Object -ComObject WScript.Shell
        foreach ($entry in $entries) {
            $path = Join-Path $work $entry.Path
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path)) | Out-Null
            $link = $shell.CreateShortcut($path)
            $link.TargetPath = $entry.Target
            if ($entry.Args) { $link.Arguments = $entry.Args }
            if ($entry.Icon) { $link.IconLocation = "$($entry.Icon),0" }
            $link.WorkingDirectory = $entry.WorkDir
            $link.Save()
        }
        [ordered]@{ Home = $SHORTCUT_VARIABLES['HOME']; Terminal = $terminal; Count = $entries.Count } |
            ConvertTo-Json | Set-Content -LiteralPath (Join-Path $work 'manifest.json')
        [IO.Compression.ZipFile]::CreateFromDirectory($work, $archive)
    } finally {
        if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
    }
    $entries.Count
}

function Expand-ShortcutArchive {
    # Unpacks shortcuts.zip to the desktop and, if set, the Start menu, where each
    # folder is a "dfirws - <folder>" folder. Returns $false when the archive is
    # missing or was made for another user name or terminal version.
    param (
        [Parameter(Mandatory=$True)] [string]$Path,
        [Parameter(Mandatory=$True)] [string]$Destination,
        [Parameter(Mandatory=$True)] [string]$UserHome,
        [Parameter(Mandatory=$True)] [string]$Terminal,
        [string]$StartMenu = ""
    )
    if (!(Test-Path -LiteralPath $Path)) { return $false }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $reader = New-Object IO.StreamReader($zip.GetEntry('manifest.json').Open())
        try { $manifest = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
        if ($manifest.Home -ne $UserHome -or $manifest.Terminal -ne $Terminal) { return $false }
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -notlike '*.lnk') { continue }
            $relative = $entry.FullName.Replace('/', '\')
            $files = @("$Destination\$relative")
            if ($StartMenu) {
                $folder = [IO.Path]::GetDirectoryName($relative).Replace('\', ' - ')
                $files += "$StartMenu\dfirws - $folder\$($entry.Name)"
            }
            foreach ($file in $files) {
                [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file)) | Out-Null
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $file, $true)
            }
        }
    } finally { $zip.Dispose() }
    return $true
}

function Normalize-ToolDefinitions {
    param(
        [Parameter(Mandatory=$True)] [array]$ToolDefinitions
    )

    $defaultToolValues = [ordered]@{
        Name                 = ""
        Homepage             = ""
        Vendor               = ""
        License              = ""
        LicenseUrl           = ""
        Category             = ""
        Shortcuts            = @()
        InstallVerifyCommand = ""
        Verify               = @()
        Notes                = ""
        Tips                 = ""
        Usage                = ""
        SampleCommands       = @()
        SampleFiles          = @()
        Tags                 = @()
        FileExtensions       = @()
        ContextMenu          = @()
        ContextMenuSkipReason = ""
        Dependencies         = @()
        PythonVersion        = ""
    }

    for ($i = 0; $i -lt $ToolDefinitions.Count; $i++) {
        $tool = $ToolDefinitions[$i]
        foreach ($property in $defaultToolValues.Keys) {
            if (! $tool.ContainsKey($property) -or $null -eq $tool[$property]) {
                $tool[$property] = $defaultToolValues[$property]
            }
        }

        foreach ($shortcut in $tool.Shortcuts) {
            if (! $shortcut.ContainsKey("Lnk") -or $null -eq $shortcut.Lnk) { $shortcut["Lnk"] = "" }
            if (! $shortcut.ContainsKey("Target") -or $null -eq $shortcut.Target) { $shortcut["Target"] = "" }
            if (! $shortcut.ContainsKey("Args") -or $null -eq $shortcut.Args) { $shortcut["Args"] = "" }
            if (! $shortcut.ContainsKey("Icon") -or $null -eq $shortcut.Icon) { $shortcut["Icon"] = "" }
            if (! $shortcut.ContainsKey("WorkDir") -or $null -eq $shortcut.WorkDir) { $shortcut["WorkDir"] = "" }
        }

        foreach ($verify in $tool.Verify) {
            if (! $verify.ContainsKey("Type") -or $null -eq $verify.Type) { $verify["Type"] = "" }
            if (! $verify.ContainsKey("Name") -or $null -eq $verify.Name) { $verify["Name"] = "" }
            if (! $verify.ContainsKey("Expect") -or $null -eq $verify.Expect) { $verify["Expect"] = "" }
        }

        foreach ($menu in @($tool.ContextMenu)) {
            if ($menu -isnot [System.Collections.IDictionary]) { continue }
            if (! $menu.ContainsKey("Extension") -or $null -eq $menu.Extension) { $menu["Extension"] = "" }
            if (! $menu.ContainsKey("Name") -or $null -eq $menu.Name) { $menu["Name"] = "" }
            if (! $menu.ContainsKey("Command") -or $null -eq $menu.Command) { $menu["Command"] = "" }
            if (! $menu.ContainsKey("Group") -or $null -eq $menu.Group) { $menu["Group"] = "" }
            if (! $menu.ContainsKey("Icon") -or $null -eq $menu.Icon) { $menu["Icon"] = "" }
        }
    }

    return $ToolDefinitions
}

function New-CreateToolFiles {
    param (
        [Parameter(Mandatory=$True)] [array]$ToolDefinitions,
        [Parameter(Mandatory=$True)] [string]$Source
    )

    if (Test-Path -Path "C:\Users\WDAGUtilityAccount\Documents\tools\wscommon.ps1") {
        $BASE_PATH = "C:\log\"
    } else {
        $BASE_PATH = ".\downloads"
    }

    if (! (Test-Path -Path "$BASE_PATH\dfirws")) {
        New-Item -ItemType Directory -Force -Path "$BASE_PATH\dfirws" | Out-Null
    }

    # Save the full unfiltered list before profile filtering so all tools (with profile
    # metadata) can be exported to the JSON used for documentation generation.
    $AllToolDefinitions = $ToolDefinitions

    # Apply profile filtering to metadata as a safety net so generated verify/install
    # scripts don't reference tools excluded by the active profile.
    if ((Test-Path variable:DFIRWS_EXCLUDE_TOOLS) -and $null -ne $DFIRWS_EXCLUDE_TOOLS -and $DFIRWS_EXCLUDE_TOOLS.Count -gt 0) {
        $filteredToolDefinitions = @()
        foreach ($toolDefinition in $ToolDefinitions) {
            $toolName = "$($toolDefinition.Name)"
            if ((Test-Path variable:DFIRWS_EXTRAS_RESOLVED) -and $null -ne $DFIRWS_EXTRAS_RESOLVED -and $DFIRWS_EXTRAS_RESOLVED -contains $toolName) {
                $filteredToolDefinitions += $toolDefinition
            } elseif ($DFIRWS_EXCLUDE_TOOLS -contains $toolName) {
                continue
            } else {
                $filteredToolDefinitions += $toolDefinition
            }
        }
        $ToolDefinitions = $filteredToolDefinitions
    }

    # Wrap in @() so a source with a single tool stays an array instead of being unrolled to a bare hashtable.
    $ToolDefinitions = @(Normalize-ToolDefinitions -ToolDefinitions $ToolDefinitions)
    # Normalize any tools that were filtered out so they are ready for JSON export too.
    $AllToolDefinitions = @(Normalize-ToolDefinitions -ToolDefinitions $AllToolDefinitions)

    # Remove old helper files for HTTP installations and create new ones.
    if (Test-Path -Path "$BASE_PATH\dfirws\verify_${source}.ps1") {
        Remove-Item -Force "$BASE_PATH\dfirws\verify_${source}.ps1" | Out-Null 2>&1
    }
    Set-Content -Path "$BASE_PATH\dfirws\verify_${source}.ps1" -Value "# verify_${source}.ps1`n# This file is autogenerated during setup. Do not edit manually.`n"

    if (Test-Path -Path "$BASE_PATH\dfirws\install_${source}.ps1") {
        Remove-Item -Force "$BASE_PATH\dfirws\install_${source}.ps1" | Out-Null 2>&1
    }
    Set-Content -Path "$BASE_PATH\dfirws\install_${source}.ps1" -Value "# install_${source}.ps1`n# This file is autogenerated during setup. Do not edit manually.`n"

    if (Test-Path -Path "$BASE_PATH\dfirws\dfirws_folder_${source}.ps1") {
        Remove-Item -Force "$BASE_PATH\dfirws\dfirws_folder_${source}.ps1" | Out-Null 2>&1
    }
    Set-Content -Path "$BASE_PATH\dfirws\dfirws_folder_${source}.ps1" -Value "# dfirws_folder_${source}.ps1`n# This file is autogenerated during setup. Do not edit manually.`n"

    # Iterate over $ToolDefinitions to create helper files for HTTP installations.
    for ($i = 0; $i -lt $ToolDefinitions.Count; $i++) {
        # Create helper file verify_${source}.ps1 called from verify.ps1.
        # Use $ToolDefinitions from this script.

        foreach ($test in $ToolDefinitions[$i].Verify) {
            $verify_type = $test.Type
            $verify_name = $test.Name
            $verify_expect = $test.Expect

            if ("command" -eq $verify_type) {
                Add-Content -Path "$BASE_PATH\dfirws\verify_${source}.ps1" -Value "Test-Command `"$verify_name`" `"$verify_expect`""
            }
        }

        # Create helper file install_${source}.ps1 called from install_all.ps1.
        # Use $ToolDefinitions from this script.
        $install_verify_command = $ToolDefinitions[$i].InstallVerifyCommand

        if ($null -ne $install_verify_command -and $install_verify_command -ne "") {
            # Wrap each tool's install command in its own try/catch so an unhandled
            # terminating error from one tool (e.g. a raw .NET exception) can't unwind
            # the whole script and silently skip every tool listed after it in this file.
            $installLines = @(
                "try {"
                "    $install_verify_command"
                "} catch {"
                ('    Write-Output "ERROR: {0} failed: $_"' -f $install_verify_command)
                "}"
            )
            Add-Content -Path "$BASE_PATH\dfirws\install_${source}.ps1" -Value $installLines
        }

        # Create helper file dfirws_folder_${source}.ps1 called from dfirws-install.ps1.
        # Use $ToolDefinitions from this script.
        foreach ($link in $ToolDefinitions[$i].Shortcuts) {
            $lnk = $link.Lnk
            $target = $link.Target
            $linkArgs = $link.Args
            $icon = $link.Icon
            $workdir = $link.WorkDir

            if ($null -eq $icon) {
                if ($null -eq $linkArgs) {
                    Add-Content -Path "$BASE_PATH\dfirws\dfirws_folder_${source}.ps1" -Value "Add-Shortcut -SourceLnk `"$lnk`" -DestinationPath `"$target`" -WorkingDirectory `"$workdir`""
                } else {
                    Add-Content -Path "$BASE_PATH\dfirws\dfirws_folder_${source}.ps1" -Value "Add-Shortcut -SourceLnk `"$lnk`" -DestinationPath `"$target`" -Arguments `"$linkArgs`" -WorkingDirectory `"$workdir`""
                }
            } else {
                if ($null -eq $linkArgs) {
                    Add-Content -Path "$BASE_PATH\dfirws\dfirws_folder_${source}.ps1" -Value "Add-Shortcut -SourceLnk `"$lnk`" -DestinationPath `"$target`" -IconLocation `"$icon`" -WorkingDirectory `"$workdir`""
                } else {
                    Add-Content -Path "$BASE_PATH\dfirws\dfirws_folder_${source}.ps1" -Value "Add-Shortcut -SourceLnk `"$lnk`" -DestinationPath `"$target`" -Arguments `"$linkArgs`" -IconLocation `"$icon`" -WorkingDirectory `"$workdir`""
                }
            }
        }
    }

    # Generate the right-click context menu registry fragment for this source
    # from the ContextMenu entries in TOOL_DEFINITIONS. The fragments are
    # imported in the sandbox by start_sandbox.ps1, which also replaces the
    # TERMINAL_INSTALL_DIR placeholder with the installed Windows Terminal
    # version directory (same mechanism as setup\reg\right-click.reg).
    #
    # Entries with RequiresInstall = "<Name>" belong to tools that are installed
    # on demand with dfirws-install.ps1 -<Name>. They are written to
    # ondemand_right_click_<source>_<name>.reg instead, which is not imported at
    # startup. Install-<Name> in wscommon.ps1 imports it with
    # Import-OnDemandContextMenu after a successful install.
    $contextMenuEntries = Get-ContextMenuEntry -ToolDefinitions $ToolDefinitions -Source $Source
    Write-ContextMenuFiles -Entries $contextMenuEntries -Source $Source -Directory "$BASE_PATH\dfirws"

    # Build a lookup of which named profiles exclude each tool so the documentation
    # generator can show or filter by profile availability.
    # $DFIRWS_PROFILES is populated by local/defaults/profiles.ps1 which is dot-sourced
    # by downloadFiles.ps1 before calling the download sub-scripts.
    $profileExcludeMaps = @{}
    if ((Test-Path variable:DFIRWS_PROFILES) -and $null -ne $DFIRWS_PROFILES) {
        foreach ($profileName in $DFIRWS_PROFILES.Keys) {
            $excludeList = $DFIRWS_PROFILES[$profileName].ExcludeTools
            if ($null -ne $excludeList) {
                $profileExcludeMaps[$profileName] = $excludeList
            }
        }
    }

    # Export tool metadata for documentation generation.
    # Use the unfiltered $AllToolDefinitions so excluded tools are still present in the
    # JSON, annotated with the profiles that include them.  The helper scripts above
    # (verify / install / dfirws_folder) only reference the filtered set.
    $tools_export = @()
    for ($i = 0; $i -lt $AllToolDefinitions.Count; $i++) {
        $tool = $AllToolDefinitions[$i]
        if ($null -eq $tool -or [string]::IsNullOrWhiteSpace($tool.Name)) {
            Write-SynchronizedLog "Warning: skipping tool at index $i with no Name in $Source."
            continue
        }
        $category_path = $null

        if ($null -ne $tool.Shortcuts -and $tool.Shortcuts.Count -gt 0) {
            $lnk = $tool.Shortcuts[0].Lnk
            if ($null -ne $lnk) {
                $category_match = [regex]::Match($lnk, "\\Desktop\\dfirws\\(.+)\\[^\\]+$")
                if ($category_match.Success) {
                    $category_path = $category_match.Groups[1].Value
                }
            }
        }

        $category = if (-not [string]::IsNullOrWhiteSpace($tool.Category)) { $tool.Category } else { "Uncategorized" }
        if ($null -ne $category_path -and $category_path -ne "") {
            $category = ($category_path -split "\\")[0]
        }

        # Determine which profiles include this tool.
        $tool_profiles = [System.Collections.Generic.List[string]]::new()
        $tool_profiles.Add("Full")
        if ($profileExcludeMaps.Count -gt 0) {
            foreach ($profileName in $profileExcludeMaps.Keys) {
                if ($profileName -eq "Full") { continue }
                $excludeList = $profileExcludeMaps[$profileName]
                $isExtra = (Test-Path variable:DFIRWS_EXTRAS_RESOLVED) -and $null -ne $DFIRWS_EXTRAS_RESOLVED -and $DFIRWS_EXTRAS_RESOLVED -contains $tool.Name
                $isExcluded = ($excludeList -contains $tool.Name) -and (-not $isExtra)
                if (-not $isExcluded) {
                    $tool_profiles.Add($profileName)
                }
            }
        } else {
            # profiles.ps1 was not loaded; assume the tool is available in all profiles.
            $tool_profiles.Add("Basic")
        }

        $tools_export += [ordered]@{
            Name                 = $tool.Name
            Homepage             = $tool.Homepage
            Vendor               = $tool.Vendor
            License              = $tool.License
            LicenseUrl           = $tool.LicenseUrl
            Category             = $category
            CategoryPath         = $category_path
            InstallVerifyCommand = $tool.InstallVerifyCommand
            Shortcuts            = $tool.Shortcuts
            Verify               = $tool.Verify
            Notes                = $tool.Notes
            Tips                 = $tool.Tips
            Usage                = $tool.Usage
            SampleCommands       = $tool.SampleCommands
            SampleFiles          = $tool.SampleFiles
            Tags                 = $tool.Tags
            FileExtensions       = $tool.FileExtensions
            ContextMenu          = $tool.ContextMenu
            ContextMenuSkipReason = $tool.ContextMenuSkipReason
            Dependencies         = $tool.Dependencies
            PythonVersion        = $tool.PythonVersion
            Profiles             = @($tool_profiles)
            SourceType           = $Source
            # Keep a legacy Source field for downstream tools that expect it.
            Source               = $Source
        }
    }

    $tools_doc = [ordered]@{
        GeneratedAt  = (Get-Date).ToString("s")
        SourceScript = "resources/download/${source}.ps1"
        Tools        = $tools_export
    }

    Set-Content -Path "$BASE_PATH\dfirws\tools_${source}.json" -Value ($tools_doc | ConvertTo-Json -Depth 8)
}
