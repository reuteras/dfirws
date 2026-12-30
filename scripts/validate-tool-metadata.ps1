# Validates the $TOOL_DEFINITIONS metadata blocks in the download/install
# scripts without executing them (static AST parse via lib/Get-ToolDefinitionAst.ps1).
#
# Severity tiers:
#   error   - missing/empty Name or Category, unknown keys (typos), Category
#             not in docs/categories-and-tags.md or not matching the first
#             shortcut folder, fewer than 2 or more than 6 Tags, tags not in
#             the canonical list or not lowercase-hyphenated,
#             a download without a tool definition, and a tool without a menu,
#             verification or sample commands, unless the gap is listed in
#             scripts/tool-metadata-exceptions.psd1
#   warning - empty Homepage, Vendor, License, LicenseUrl;
#             duplicate Names across files (some tools are intentionally
#             delivered via two channels, e.g. a git clone and a release binary)
#   info    - empty Usage, Tips and unmapped samples (see -ShowInfo)
#
# Exit code is non-zero when errors are found; -Strict also fails on warnings.
# CI runs with -Strict.
# Run from anywhere: pwsh ./scripts/validate-tool-metadata.ps1 [-Strict] [-ShowInfo] [-CoveragePath report.json]
# -RepoRoot points at another tree (used by tests/validate-tool-metadata.Tests.ps1).

param (
    [switch]$Strict,
    [switch]$ShowInfo,
    [string]$CoveragePath,
    [string]$RepoRoot = ""
)

Set-StrictMode -Version Latest

. "$PSScriptRoot/lib/Get-ToolDefinitionAst.ps1"

$repoRoot = if ($RepoRoot) { Resolve-Path $RepoRoot } else { Resolve-Path "$PSScriptRoot/.." }
$scanDirs = @(
    (Join-Path $repoRoot "resources/download"),
    (Join-Path $repoRoot "setup/install")
)

$warningKeys = @("Homepage", "Vendor", "License", "LicenseUrl")
$infoKeys    = @("Usage", "Tips")

$errors   = [System.Collections.Generic.List[string]]::new()
$warnings = [System.Collections.Generic.List[string]]::new()
$infos    = [System.Collections.Generic.List[string]]::new()
$allDefinitions = [System.Collections.Generic.List[PSCustomObject]]::new()

# Resolve the literal lists in foreach-based menus without running download scripts.
function Get-MenuValues {
    param($Expression, $Entry)
    if ($Expression -is [System.Management.Automation.Language.VariableExpressionAst]) {
        for ($node = $Entry.Parent; $node; $node = $node.Parent) {
            if ($node -is [System.Management.Automation.Language.ForEachStatementAst] -and
                $node.Variable.VariablePath.UserPath -eq $Expression.VariablePath.UserPath) {
                return $node.Condition.FindAll({
                    param($item)
                    $item -is [System.Management.Automation.Language.StringConstantExpressionAst]
                }, $true) | ForEach-Object Value
            }
        }
    } elseif ($Expression -is [System.Management.Automation.Language.StringConstantExpressionAst]) {
        return $Expression.Value
    }
}

# Read the sandbox runner's fixture declarations without executing it.
# A mapping means that the runner knows where to look, not that the sample
# repository has been downloaded or contains a suitable file for every verb.
# The test runner makes a folder and a minidump itself.
$sampleExtensions = @('directory', '.dmp')
$sampleVerbs = @()
$runner = Join-Path $repoRoot 'setup/utils/test-context-menus.ps1'
if (Test-Path $runner) {
    $runnerAst = [System.Management.Automation.Language.Parser]::ParseFile($runner, [ref]$null, [ref]$null)
    foreach ($assignment in $runnerAst.FindAll({
        param($node)
        $node -is [System.Management.Automation.Language.AssignmentStatementAst]
    }, $true)) {
        $variable = $assignment.Left.Extent.Text
        if ($variable -in '$SAMPLE_MAP', '$BENIGN_SAMPLE_MAP', '$VERB_SAMPLE_MAP', '$textSamples', '$mediaSamples', '$renamedSamples') {
            $map = $assignment.Right.Find({ param($n) $n -is [System.Management.Automation.Language.HashtableAst] }, $true)
            # Skip assignments such as $SAMPLE_MAP = $BENIGN_SAMPLE_MAP that copy another map.
            if (!$map) { continue }
            foreach ($pair in $map.KeyValuePairs) {
                if ($variable -eq '$VERB_SAMPLE_MAP') { $sampleVerbs += $pair.Item1.Value }
                else { $sampleExtensions += $pair.Item1.Value }
            }
        } elseif ($variable -in '$office', '$archiveSamples') {
            $sampleExtensions += $assignment.Right.FindAll({
                param($n)
                $n -is [System.Management.Automation.Language.StringConstantExpressionAst]
            }, $true) | ForEach-Object Value
        }
    }
}

# Known gaps. The lists may only get shorter: an entry that is no longer needed is
# an error, just as a gap that is not listed.
$exceptionsFile = Join-Path $repoRoot 'scripts/tool-metadata-exceptions.psd1'
$exceptions = if (Test-Path $exceptionsFile) { Import-PowerShellDataFile $exceptionsFile } else { @{} }
$usedExceptions = @{}

function Add-Gap {
    param([string]$List, [string]$Name, [string]$Message)
    $known = if (!$exceptions.ContainsKey($List)) { $false }
        elseif ($exceptions[$List] -is [hashtable]) { $exceptions[$List].ContainsKey($Name) }
        else { $Name -in $exceptions[$List] }
    if ($known) { $usedExceptions["$List/$Name"] = $true } else { $errors.Add($Message) }
}

$coverage = [System.Collections.Generic.List[object]]::new()
$registryKeys = @{}
$menuNames = @{}
$menuCoverage = @{ WithMenu = 0; Skipped = 0; Review = 0 }
$installer = Join-Path $repoRoot 'setup/utils/dfirws-install.ps1'
$installSwitches = @()
if (Test-Path $installer) {
    $installerAst = [System.Management.Automation.Language.Parser]::ParseFile($installer, [ref]$null, [ref]$null)
    $installSwitches = @($installerAst.ParamBlock.Parameters | Where-Object StaticType -eq ([switch]) |
        ForEach-Object { $_.Name.VariablePath.UserPath })
}

# A switch alone does not make a menu appear after installation.
$menuImports = @()
$common = Join-Path $repoRoot 'setup/wscommon.ps1'
if (Test-Path $common) {
    $commonAst = [System.Management.Automation.Language.Parser]::ParseFile($common, [ref]$null, [ref]$null)
    $menuImports = @($commonAst.FindAll({
        param($node)
        $node -is [System.Management.Automation.Language.CommandAst] -and
            $node.GetCommandName() -eq 'Import-OnDemandContextMenu'
    }, $true) | ForEach-Object {
        $call = $_
        $parent = $call.Parent
        while ($parent -and $parent -isnot [System.Management.Automation.Language.FunctionDefinitionAst]) {
            $parent = $parent.Parent
        }
        if ($parent -and $call.CommandElements.Count -ge 3 -and $call.CommandElements[1].Extent.Text -eq '-Name') {
            $name = $call.CommandElements[2].Extent.Text.Trim('"', "'")
            if ($parent.Name -eq "Install-$name") { $name }
        }
    })
}

function Test-MenuDefinition {
    param($Definition, $Location, $Source)
    $state = 'NoExtensions'
    $reasonText = ''
    $declared = @()
    if ($Definition.Keys.Contains('FileExtensions')) {
        $declared = @($Definition.Keys.FileExtensions.Ast.FindAll({
            param($node)
            $node -is [System.Management.Automation.Language.StringConstantExpressionAst]
        }, $true) | ForEach-Object Value)
    }
    $actions = [System.Collections.Generic.List[object]]::new()
    $entries = @()
    if ($Definition.Keys.Contains('ContextMenu')) {
        $entries = @($Definition.Keys.ContextMenu.Ast.FindAll({
            param($node)
            $node -is [System.Management.Automation.Language.HashtableAst]
        }, $true))
    }
    if ($Definition.Keys.Contains('ContextMenuSkipReason')) {
        $reason = $Definition.Keys.ContextMenuSkipReason
        if (!$reason.IsString -or $reason.IsEmpty -or $reason.Ast.PipelineElements[0].Expression -isnot [System.Management.Automation.Language.StringConstantExpressionAst]) {
            $errors.Add("$Location ContextMenuSkipReason must be a non-empty literal string")
        }
        if ($entries.Count) { $errors.Add("$Location declares both a menu and ContextMenuSkipReason") }
        $state = 'Skipped'
        $reasonText = $reason.Value
        $menuCoverage.Skipped++
    } elseif ($entries.Count) {
        $state = 'WithMenu'
        $menuCoverage.WithMenu++
    } elseif ($declared -match '^\.[a-z0-9]') {
        $state = 'Review'
        $menuCoverage.Review++
        Add-Gap -List MissingMenu -Name $Definition.Name -Message "$Location has file extensions but no ContextMenu (or ContextMenuSkipReason)"
    }
    foreach ($entry in $entries) {
        $fields = @{}
        foreach ($pair in $entry.KeyValuePairs) {
            $fields[$pair.Item1.SafeGetValue()] = $pair.Item2
        }
        foreach ($field in $fields.Keys) {
            if ($field -notin 'Name', 'Extension', 'Command', 'Icon', 'RequiresInstall', 'Group') {
                $errors.Add("$Location unknown menu field '$field'")
            }
        }
        $groupName = ''
        if ($fields.ContainsKey('Group')) {
            $group = $fields.Group
            if ($group -isnot [System.Management.Automation.Language.PipelineAst] -or
                $group.PipelineElements[0] -isnot [System.Management.Automation.Language.CommandExpressionAst] -or
                $group.PipelineElements[0].Expression -isnot [System.Management.Automation.Language.StringConstantExpressionAst] -or
                $group.PipelineElements[0].Expression.Value -notmatch '^[a-z0-9]+(?: [a-z0-9]+)*$') {
                $errors.Add("$Location invalid menu group. Use a literal label containing letters, digits and single spaces.")
            } else {
                $groupName = $group.PipelineElements[0].Expression.Value
                if ($groupName -cnotmatch '^[A-Z0-9]') { $errors.Add("$Location invalid menu group capitalization '$groupName'") }
            }
        }
        $command = [string]$fields['Command']
        if ($command -match '^\(New-ExplorerCommand\b') {
            $literal = $fields.Command.Find({
                param($n)
                $n -is [System.Management.Automation.Language.StringConstantExpressionAst] -and
                    $n.StringConstantType -ne 'BareWord'
            }, $true)
            # A tool that always writes to the current folder may first move into a new
            # output folder: Set-Location (New-Item -ItemType Directory ...) && <program>.
            # A tool that only starts in its own folder may use Push-Location C:\... && <program>.
            $program = if ($literal) { $literal.Value -replace '^(?:Set-Location \(New-Item -ItemType Directory [^&]*\)|Push-Location [A-Za-z]:\\[^&]*) && ', '' }
            if (!$program -or $program -notmatch "^(?:& ')?[A-Za-z]:\\") {
                $errors.Add("$Location terminal command must use an absolute program path")
            }
            if ($command -match '%1|;') { $errors.Add("$Location unsafe Explorer placeholder or Terminal separator") }
            if (!$command.Contains('$args[0]')) { $errors.Add("$Location missing path argument") }
        } else {
            if ($command -match 'wt\.exe|pwsh\.exe') {
                $errors.Add("$Location terminal verbs must use New-ExplorerCommand")
            }
            if (!$command.Contains('%1')) { $errors.Add("$Location missing %1 placeholder") }
            if ($command -match 'wt\.exe|pwsh\.exe' -and $command -notmatch '-WorkingDirectory\s+\S*\\Desktop\\readwrite\b') {
                $errors.Add("$Location missing readwrite working directory")
            }
        }
        if ($fields.ContainsKey('RequiresInstall')) {
            $switchName = $fields.RequiresInstall.Extent.Text.Trim('"', "'")
            if ($switchName -notin $installSwitches) {
                $errors.Add("$Location invalid RequiresInstall '$switchName'")
            } elseif ($switchName -notin $menuImports) {
                $errors.Add("$Location Install-$switchName must call Import-OnDemandContextMenu -Name $switchName")
            }
        }
        foreach ($key in 'Name', 'Extension') {
            if (!$fields.ContainsKey($key)) {
                $errors.Add("$Location missing menu $key")
                $fields[$key] = @()
                continue
            }
            $value = $fields[$key]
            $fields[$key] = @()
            if ($value -is [System.Management.Automation.Language.PipelineAst] -and
                $value.PipelineElements[0] -is [System.Management.Automation.Language.CommandExpressionAst]) {
                $fields[$key] = @(Get-MenuValues $value.PipelineElements[0].Expression $entry)
            }
            if (!$fields[$key].Count) { $errors.Add("$Location cannot resolve menu $key from a literal or foreach list") }
        }
        foreach ($extension in $fields.Extension) {
            if ($extension -notin '*', 'directory' -and $extension -notmatch '^\.[a-z0-9_-]+$') {
                $errors.Add("$Location invalid menu extension '$extension'")
            }
            if ($extension -notin '*', 'directory' -and $extension -notin $declared) {
                $errors.Add("$Location menu extension '$extension' missing from FileExtensions")
            }
            foreach ($name in $fields.Name) {
                $verbKey = $name -replace '[^A-Za-z0-9_]', '_'
                $registryId = "$extension/$groupName/$verbKey"
                if ($registryKeys.ContainsKey($registryId) -and $registryKeys[$registryId].File -ne $Definition.File) {
                    $errors.Add("$Location registry key collision '$registryId' with $($registryKeys[$registryId].Location)")
                }
                $registryKeys[$registryId] = @{ File = $Definition.File; Location = $Location }
                $mapped = $extension -in $sampleExtensions
                foreach ($pattern in $sampleVerbs) {
                    if ($name -like $pattern) { $mapped = $true }
                }
                $actions.Add([pscustomobject]@{ Extension = $extension; Group = $groupName; Name = $name; SampleMapped = $mapped })
                if ([string]::IsNullOrWhiteSpace($name)) { $errors.Add("$Location empty menu name") }
                $id = "$extension/$name"
                if ($menuNames.ContainsKey($id)) { $errors.Add("$Location duplicate menu '$id' also in $($menuNames[$id])") }
                $menuNames[$id] = $Location
            }
        }
    }
    $category = if ($Definition.Keys.Contains('Category')) { $Definition.Keys.Category.Value } else { '' }
    $coverage.Add([pscustomobject]@{
        Name = $Definition.Name
        Source = $Source
        Category = $category
        Status = $state
        Reason = $reasonText
        Actions = $actions.ToArray()
    })
}

# Canonical categories and tags: the backticked first column of the tables in
# docs/categories-and-tags.md. Categories come before "## Canonical Tag List",
# tags between it and the next level-2 heading.
$canonicalCategories = [System.Collections.Generic.HashSet[string]]::new()
$canonicalTags = [System.Collections.Generic.HashSet[string]]::new()
$categoriesDoc = Join-Path $repoRoot "docs/categories-and-tags.md"
if (-not (Test-Path $categoriesDoc)) {
    $errors.Add("docs/categories-and-tags.md not found; cannot check categories and tags")
} else {
    $docText = (Get-Content -Raw $categoriesDoc) -split "## Canonical Tag List", 2
    foreach ($m in [regex]::Matches($docText[0], '(?m)^\| `([^`]+)` \|')) {
        [void]$canonicalCategories.Add($m.Groups[1].Value)
    }
    if ($docText.Count -gt 1) {
        $tagSection = ($docText[1] -split '(?m)^## ', 2)[0]
        foreach ($m in [regex]::Matches($tagSection, '(?m)^\| `([^`]+)` \|')) {
            [void]$canonicalTags.Add($m.Groups[1].Value)
        }
    }
}

$shortcutNames = @{}
$toolSources = [System.Collections.Generic.List[object]]::new()
foreach ($dir in $scanDirs) {
    foreach ($file in (Get-ChildItem -Path $dir -Filter "*.ps1" | Sort-Object Name)) {
        try {
            $definitions = @(Get-ToolDefinitionsFromFile -Path $file.FullName)
            Get-ToolSourcesFromFile -Path $file.FullName | ForEach-Object { $toolSources.Add($_) }
        } catch {
            $errors.Add("$($file.Name): $($_.Exception.Message)")
            continue
        }
        $fileText = [System.IO.File]::ReadAllText($file.FullName)

        $source = if ($fileText -match 'New-CreateToolFiles\s+-ToolDefinitions\s+\$TOOL_DEFINITIONS\s+-Source\s+"([^"]+)"') {
            $Matches[1]
        } else { $file.BaseName }
        foreach ($def in $definitions) {
            $allDefinitions.Add($def)
            $where = "$($file.Name):$($def.Line)"
            Test-MenuDefinition -Definition $def -Location "$where ($($def.Name))" -Source $source
            $label = if ($def.Name) { $def.Name } else { "<unnamed>" }

            if (-not $def.Name) {
                $errors.Add("${where}: tool definition has missing or empty Name")
            }
            if (-not $def.Keys.Contains("Category") -or $def.Keys["Category"].IsEmpty) {
                $errors.Add("${where} (${label}): missing or empty Category")
            } else {
                $category = $def.Keys["Category"].Value
                if ($canonicalCategories.Count -gt 0 -and -not $canonicalCategories.Contains($category)) {
                    $errors.Add("${where} (${label}): Category '$category' is not in docs/categories-and-tags.md")
                }
                # New-CreateToolFiles takes the category from the first shortcut's folder,
                # so the Category field must name the same folder.
                if ($def.Keys.Contains("Shortcuts")) {
                    $shortcuts = $def.Keys["Shortcuts"]
                    $shortcutText = $fileText.Substring($shortcuts.StartOffset, $shortcuts.EndOffset - $shortcuts.StartOffset)
                    $lnkMatch = [regex]::Match($shortcutText, 'Lnk\s*=\s*"[^"]*?\\Desktop\\dfirws\\(.+?)\\[^\\"]+\.lnk"')
                    if ($lnkMatch.Success -and $lnkMatch.Groups[1].Value -ne $category) {
                        $errors.Add("${where} (${label}): Category '$category' differs from the shortcut folder '$($lnkMatch.Groups[1].Value)'")
                    }
                    # Shortcuts are only created from the definitions, so check that each
                    # one starts something and that no other tool uses the same name.
                    foreach ($block in [regex]::Matches($shortcutText, '(?s)@\{(.*?)\n\s*\}')) {
                        $lnk = [regex]::Match($block.Value, 'Lnk\s*=\s*"([^"]+)"').Groups[1].Value
                        if (!$lnk) { continue }
                        if ($block.Value -match 'Target\s*=\s*"`\$\{CLI_TOOL\}"' -and $block.Value -notmatch 'Args\s*=\s*"[^"\r\n]*-command \S') {
                            $errors.Add("${where} (${label}): shortcut '$($lnk.Split('\')[-1])' opens a terminal without a command")
                        }
                        if ($shortcutNames.ContainsKey($lnk)) {
                            $errors.Add("${where} (${label}): shortcut '$($lnk.Split('\')[-1])' also defined at $($shortcutNames[$lnk])")
                        } else { $shortcutNames[$lnk] = $where }
                    }
                }
            }

            # Tags: 2-6, canonical and lowercase-hyphenated. Libraries and runtimes
            # reach two with the library or runtime tag.
            $tags = @()
            if ($def.Keys.Contains("Tags")) {
                $tagsValue = $def.Keys["Tags"]
                $tagsText = $fileText.Substring($tagsValue.StartOffset, $tagsValue.EndOffset - $tagsValue.StartOffset)
                $tags = @([regex]::Matches($tagsText, '"([^"]*)"') | ForEach-Object { $_.Groups[1].Value })
            }
            if ($tags.Count -lt 2 -or $tags.Count -gt 6) {
                $errors.Add("${where} (${label}): $($tags.Count) tags, use 2-6 (add library or runtime for libraries and runtimes)")
            }
            foreach ($tag in $tags) {
                if ($tag -cnotmatch '^[a-z0-9]+(-[a-z0-9]+)*$') {
                    $errors.Add("${where} (${label}): tag '$tag' is not lowercase and hyphen-separated")
                } elseif ($canonicalTags.Count -gt 0 -and -not $canonicalTags.Contains($tag)) {
                    $errors.Add("${where} (${label}): tag '$tag' is not in docs/categories-and-tags.md")
                }
            }

            # A tool that can be started needs a check that it is installed, and a
            # command line tool needs examples.
            $text = @{}
            foreach ($key in 'Shortcuts', 'ContextMenu', 'Verify') {
                $text[$key] = if ($def.Keys.Contains($key)) { $def.Keys[$key].Ast.Extent.Text } else { '' }
            }
            $started = @([regex]::Matches($text.Shortcuts, 'Args\s*=\s*"([^\r\n]*)"') | ForEach-Object Value | Where-Object { $_ -notmatch 'dfirws-install' })
            $examples = @(if ($def.Keys.Contains('SampleCommands')) {
                $def.Keys['SampleCommands'].Ast.FindAll({ param($node)
                    $node -is [System.Management.Automation.Language.StringConstantExpressionAst] -or
                    $node -is [System.Management.Automation.Language.ExpandableStringExpressionAst] }, $true) |
                    Where-Object { $_.Value -and $_.Value -ne 'N/A' }
            })
            if (($started.Count -or $text.ContextMenu -match '@\{') -and $text.Verify -notmatch '@\{') {
                Add-Gap -List MissingVerify -Name $def.Name -Message "${where} (${label}): can be started but has no Verify"
            }
            if (('cli' -in $tags -or "$started" -match '\$\{CLI_TOOL_ARGS\}') -and 'library' -notin $tags -and
                !$examples.Count) {
                Add-Gap -List MissingSampleCommands -Name $def.Name -Message "${where} (${label}): command line tool without SampleCommands"
            }

            foreach ($key in $def.Keys.Keys) {
                if ($key -notin $TOOL_DEFINITION_KEYS) {
                    $errors.Add("${where} (${label}): unknown key '$key' (typo? schema is defined in setup/shared.ps1)")
                }
            }

            foreach ($key in $warningKeys) {
                if (-not $def.Keys.Contains($key) -or $def.Keys[$key].IsEmpty) {
                    $warnings.Add("${where} (${label}): empty $key")
                }
            }

            foreach ($key in $infoKeys) {
                if (-not $def.Keys.Contains($key) -or $def.Keys[$key].IsEmpty) {
                    $infos.Add("${where} (${label}): empty $key")
                }
            }
        }
    }
}

# Duplicate tool names across all scanned files.
$allDefinitions | Where-Object { $_.Name } | Group-Object Name |
    Where-Object { $_.Count -gt 1 } | ForEach-Object {
        $locations = ($_.Group | ForEach-Object { "$(Split-Path $_.File -Leaf):$($_.Line)" }) -join ", "
        $warnings.Add("duplicate tool name '$($_.Name)' defined at: $locations")
    }

# Everything that is downloaded or installed needs a definition: it is what the
# menus, shortcuts, findtool, the documentation and the verification are made from.
# Something matches a definition with the same name or repository. A downloaded file
# can also be followed by its definition before the next download.
$definedNames = @{}
$definedRepos = @{}
foreach ($def in $allDefinitions) {
    if ($def.Name) {
        $definedNames[(Get-NormalizedToolName $def.Name)] = $true
        $definedNames[($def.Name.ToLowerInvariant() -replace '[^a-z0-9]')] = $true
    }
    foreach ($key in 'Homepage', 'LicenseUrl') {
        if (!$def.Keys.Contains($key)) { continue }
        $url = "$($def.Keys[$key].Value)"
        if ($url -match '(?:github|githubusercontent)\.com/([^/]+/[^/]+?)(?:\.git)?(?:/|$)') { $definedRepos[$Matches[1]] = $true }
        if ($url -match 'pypi\.org/project/([^/]+)') { $definedNames[(Get-NormalizedToolName $Matches[1])] = $true }
    }
}
foreach ($group in ($toolSources | Group-Object File)) {
    $items = @($group.Group | Sort-Object Offset)
    $lines = @($allDefinitions | Where-Object File -eq $group.Name | ForEach-Object Line)
    for ($i = 0; $i -lt $items.Count; $i++) {
        $item = $items[$i]
        $candidates = @($item.Id, ($item.Id -split '/')[-1])
        if ($item.Type -eq 'winget') { $candidates += $item.Id -split '\.' }
        if ($item.Type -eq 'file') { $candidates += [IO.Path]::GetFileNameWithoutExtension($item.Id) }
        if ($definedRepos.ContainsKey($item.Id)) { continue }
        if ($candidates | Where-Object { $definedNames.ContainsKey((Get-NormalizedToolName $_)) }) { continue }
        if ($item.Type -eq 'file') {
            $next = if ($i + 1 -lt $items.Count) { $items[$i + 1].Line } else { [int]::MaxValue }
            if ($lines | Where-Object { $_ -gt $item.Line -and $_ -lt $next }) { continue }
        }
        Add-Gap -List WithoutDefinition -Name $item.Id -Message "$(Split-Path $item.File -Leaf):$($item.Line): '$($item.Id)' is downloaded but has no tool definition. Add one, or list it with a reason in scripts/tool-metadata-exceptions.psd1"
    }
}

foreach ($list in $exceptions.Keys) {
    $names = if ($exceptions[$list] -is [hashtable]) { $exceptions[$list].Keys } else { $exceptions[$list] }
    foreach ($name in $names) {
        if (!$usedExceptions.ContainsKey("$list/$name")) {
            $errors.Add("tool-metadata-exceptions.psd1: '$name' in $list is no longer needed, remove it")
        }
    }
}

function Get-CoverageSummary {
    param([string]$Property)
    foreach ($bucket in ($coverage | Group-Object -Property $Property | Sort-Object Name)) {
        $counts = @{ WithMenu = 0; Skipped = 0; Review = 0; NoExtensions = 0 }
        foreach ($tool in $bucket.Group) { $counts[$tool.Status]++ }
        [pscustomobject]@{
            Name = $bucket.Name
            Total = $bucket.Count
            WithMenu = $counts.WithMenu
            Skipped = $counts.Skipped
            Review = $counts.Review
            NoExtensions = $counts.NoExtensions
        }
    }
}

$unmapped = @($coverage | ForEach-Object { $_.Actions } | Where-Object { !$_.SampleMapped } |
    Group-Object Extension | Sort-Object Name | ForEach-Object {
        $infos.Add("No sample mapping for $($_.Name) ($($_.Count) actions)")
        $_.Name
    })
if ($CoveragePath) {
    [pscustomobject]@{
        Total = $coverage.Count
        BySource = @(Get-CoverageSummary Source)
        ByCategory = @(Get-CoverageSummary Category)
        UnmappedExtensions = $unmapped
        Tools = $coverage.ToArray()
    } | ConvertTo-Json -Depth 7 | Set-Content -LiteralPath $CoveragePath -Encoding utf8 -ErrorAction Stop
}

Write-Output "Scanned $($allDefinitions.Count) tool definitions."
Write-Output "Menus declared for $($menuCoverage.WithMenu) tools, $($menuCoverage.Skipped) intentionally skipped, $($menuCoverage.Review) with file extensions to review."
Write-Output ""

if ($errors.Count -gt 0) {
    Write-Output "=== Errors ($($errors.Count)) ==="
    $errors | ForEach-Object { Write-Output "  $_" }
    Write-Output ""
}

if ($warnings.Count -gt 0) {
    Write-Output "=== Warnings ($($warnings.Count)) ==="
    $warnings | ForEach-Object { Write-Output "  $_" }
    Write-Output ""
}

if ($ShowInfo -and $infos.Count -gt 0) {
    Write-Output "=== Info ($($infos.Count)) ==="
    $infos | ForEach-Object { Write-Output "  $_" }
    Write-Output ""
}

Write-Output "Summary: $($errors.Count) error(s), $($warnings.Count) warning(s), $($infos.Count) info."

if ($errors.Count -gt 0) {
    exit 1
}
if ($Strict -and $warnings.Count -gt 0) {
    exit 1
}
exit 0
