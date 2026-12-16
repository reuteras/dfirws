# Validates the $TOOL_DEFINITIONS metadata blocks in the download/install
# scripts without executing them (static AST parse via lib/Get-ToolDefinitionAst.ps1).
#
# Severity tiers:
#   error   - missing/empty Name or Category, unknown keys (typos), Category
#             not in docs/categories-and-tags.md or not matching the first
#             shortcut folder, fewer than 2 or more than 6 Tags, tags not in
#             the canonical list or not lowercase-hyphenated
#   warning - empty Homepage, Vendor, License, LicenseUrl;
#             duplicate Names across files (some tools are intentionally
#             delivered via two channels, e.g. a git clone and a release binary)
#   info    - empty Usage, Tips and file extensions without menus (see -ShowInfo)
#
# Exit code is non-zero when errors are found; -Strict also fails on warnings.
# CI runs with -Strict.
# Run from anywhere: pwsh ./scripts/validate-tool-metadata.ps1 [-Strict]
# -RepoRoot points at another tree (used by tests/validate-tool-metadata.Tests.ps1).

param (
    [switch]$Strict,
    [switch]$ShowInfo,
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
    param($Definition, $Location)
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
        $menuCoverage.Skipped++
    } elseif ($entries.Count) {
        $menuCoverage.WithMenu++
    } elseif ($Definition.Keys.Contains('FileExtensions') -and
        $Definition.Keys.FileExtensions.Ast.Extent.Text -match '\.[a-z0-9]') {
        $menuCoverage.Review++
        $infos.Add("$Location has file extensions but no context menu")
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
        if ($fields.ContainsKey('Group')) {
            $group = $fields.Group
            if ($group -isnot [System.Management.Automation.Language.PipelineAst] -or
                $group.PipelineElements[0] -isnot [System.Management.Automation.Language.CommandExpressionAst] -or
                $group.PipelineElements[0].Expression -isnot [System.Management.Automation.Language.StringConstantExpressionAst] -or
                $group.PipelineElements[0].Expression.Value -notmatch '^[a-z0-9]+(?: [a-z0-9]+)*$') {
                $errors.Add("$Location invalid menu group. Use a literal label containing letters, digits and single spaces.")
            }
        }
        $command = [string]$fields['Command']
        if ($command -match '^\(New-ExplorerCommand\b') {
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
            $fields[$key] = @(Get-MenuValues $fields[$key].PipelineElements[0].Expression $entry)
        }
        foreach ($extension in $fields.Extension) {
            if ($extension -notin '*', 'directory' -and $extension -notmatch '^\.[a-z0-9_-]+$') {
                $errors.Add("$Location invalid menu extension '$extension'")
            }
            foreach ($name in $fields.Name) {
                if ([string]::IsNullOrWhiteSpace($name)) { $errors.Add("$Location empty menu name") }
                $id = "$extension/$name"
                if ($menuNames.ContainsKey($id)) { $errors.Add("$Location duplicate menu '$id' also in $($menuNames[$id])") }
                $menuNames[$id] = $Location
            }
        }
    }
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

foreach ($dir in $scanDirs) {
    foreach ($file in (Get-ChildItem -Path $dir -Filter "*.ps1" | Sort-Object Name)) {
        try {
            $definitions = @(Get-ToolDefinitionsFromFile -Path $file.FullName)
        } catch {
            $errors.Add("$($file.Name): $($_.Exception.Message)")
            continue
        }
        $fileText = [System.IO.File]::ReadAllText($file.FullName)

        foreach ($def in $definitions) {
            $allDefinitions.Add($def)
            $where = "$($file.Name):$($def.Line)"
            Test-MenuDefinition $def "$where ($($def.Name))"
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
