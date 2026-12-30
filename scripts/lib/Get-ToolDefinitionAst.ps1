# Shared AST-based extraction of $TOOL_DEFINITIONS blocks from the dfirws
# download/install scripts. The scripts are parsed statically and never
# executed, so this is safe to run on any host (including CI).
# Dot-source this file from scripts/validate-tool-metadata.ps1 and
# scripts/update-tool-metadata.ps1.

# Canonical schema - keep in sync with Normalize-ToolDefinitions in setup/shared.ps1.
$TOOL_DEFINITION_KEYS = @(
    "Name", "Homepage", "Vendor", "License", "LicenseUrl", "Category",
    "Shortcuts", "InstallVerifyCommand", "Verify", "Notes", "Tips", "Usage",
    "SampleCommands", "SampleFiles", "Tags", "FileExtensions", "ContextMenu", "ContextMenuSkipReason",
    "Dependencies", "PythonVersion"
)

# Returns one object per `$TOOL_DEFINITIONS += @{...}` block in the file:
#   File, Line, Name, Keys (key -> {Value, IsString, IsEmpty, StartOffset, EndOffset}),
#   GitHubRepo (nearest preceding Get-GitHubRelease -repo value),
#   WingetId (nearest preceding Get-WinGet AppId).
function Get-ToolDefinitionsFromFile {
    param (
        [Parameter(Mandatory=$True)] [string]$Path
    )

    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
        (Resolve-Path $Path), [ref]$null, [ref]$parseErrors)
    if ($parseErrors.Count -gt 0) {
        throw "Parse errors in ${Path}: $($parseErrors[0].Message)"
    }

    # Collect download commands so each definition can be associated with the
    # nearest preceding source (GitHub repo or winget AppId).
    $sourceMarkers = @()
    $commands = $ast.FindAll({ param($node)
        $node -is [System.Management.Automation.Language.CommandAst] }, $true)
    foreach ($cmd in $commands) {
        $cmdName = $cmd.GetCommandName()
        if ($cmdName -eq "Get-GitHubRelease") {
            for ($i = 0; $i -lt $cmd.CommandElements.Count - 1; $i++) {
                $el = $cmd.CommandElements[$i]
                if ($el -is [System.Management.Automation.Language.CommandParameterAst] -and
                    $el.ParameterName -eq "repo") {
                    $val = $cmd.CommandElements[$i + 1]
                    if ($val.PSObject.Properties["Value"]) {
                        $sourceMarkers += [PSCustomObject]@{
                            Offset = $cmd.Extent.StartOffset
                            Type   = "github"
                            Value  = $val.Value
                        }
                    }
                }
            }
        } elseif ($cmdName -eq "Get-WinGet") {
            # First positional argument is the winget AppId.
            $positional = $cmd.CommandElements |
                Select-Object -Skip 1 |
                Where-Object { $_ -isnot [System.Management.Automation.Language.CommandParameterAst] } |
                Select-Object -First 1
            if ($positional -and $positional.PSObject.Properties["Value"]) {
                $sourceMarkers += [PSCustomObject]@{
                    Offset = $cmd.Extent.StartOffset
                    Type   = "winget"
                    Value  = $positional.Value
                }
            }
        }
    }

    $assignments = $ast.FindAll({ param($node)
        $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $node.Operator -eq [System.Management.Automation.Language.TokenKind]::PlusEquals -and
        $node.Left -is [System.Management.Automation.Language.VariableExpressionAst] -and
        $node.Left.VariablePath.UserPath -eq "TOOL_DEFINITIONS" }, $true)

    $definitions = [System.Collections.Generic.List[PSCustomObject]]::new()
    foreach ($assignment in $assignments) {
        $hashtable = $assignment.Right.Find({ param($node)
            $node -is [System.Management.Automation.Language.HashtableAst] }, $true)
        if ($null -eq $hashtable) {
            continue
        }

        $keys = [ordered]@{}
        foreach ($pair in $hashtable.KeyValuePairs) {
            $keyName = $pair.Item1.SafeGetValue()
            $valueAst = $pair.Item2

            $value = $null
            $isString = $false
            # A simple value is a pipeline with one CommandExpressionAst.
            $expr = $null
            if ($valueAst -is [System.Management.Automation.Language.PipelineAst] -and
                $valueAst.PipelineElements.Count -eq 1 -and
                $valueAst.PipelineElements[0] -is [System.Management.Automation.Language.CommandExpressionAst]) {
                $expr = $valueAst.PipelineElements[0].Expression
            }
            if ($expr -is [System.Management.Automation.Language.StringConstantExpressionAst] -or
                $expr -is [System.Management.Automation.Language.ExpandableStringExpressionAst]) {
                $value = $expr.Value
                $isString = $true
            }

            $keys[$keyName] = [PSCustomObject]@{
                Ast         = $valueAst
                Value       = $value
                IsString    = $isString
                IsEmpty     = ($isString -and [string]::IsNullOrWhiteSpace($value))
                StartOffset = $valueAst.Extent.StartOffset
                EndOffset   = $valueAst.Extent.EndOffset
            }
        }

        $offset = $assignment.Extent.StartOffset
        $name = $null
        if ($keys.Contains("Name") -and $keys["Name"].IsString) {
            $name = $keys["Name"].Value
        }

        # Prefer the repo whose name matches the tool name (downloads and definitions are
        # often in separate blocks, so "nearest preceding" alone picks the last repo of the
        # block); fall back to the nearest preceding Get-GitHubRelease call.
        $github = $null
        if ($name) {
            $normalizedName = $name.ToLower() -replace "[ _.]", "-"
            $github = $sourceMarkers |
                Where-Object { $_.Type -eq "github" -and
                    (($_.Value -split "/")[-1].ToLower() -replace "[ _.]", "-") -eq $normalizedName } |
                Select-Object -First 1
        }
        if (-not $github) {
            $github = $sourceMarkers |
                Where-Object { $_.Type -eq "github" -and $_.Offset -lt $offset } |
                Sort-Object Offset | Select-Object -Last 1
        }
        $winget = $sourceMarkers |
            Where-Object { $_.Type -eq "winget" -and $_.Offset -lt $offset } |
            Sort-Object Offset | Select-Object -Last 1

        $definitions.Add([PSCustomObject]@{
            File       = "$Path"
            Line       = $assignment.Extent.StartLineNumber
            Name       = $name
            Keys       = $keys
            GitHubRepo = if ($github) { $github.Value } else { $null }
            WingetId   = if ($winget) { $winget.Value } else { $null }
        })
    }

    return $definitions
}

function Get-NormalizedToolName {
    param([string]$Name)
    ($Name -replace '\s*\(.*\)$').ToLowerInvariant() -replace '[^a-z0-9]'
}

# Returns what a script downloads or installs, one object per item:
#   Id (owner/repo, package name, winget AppId or downloaded file), Type, Line, Offset.
# The items that only exist while the script runs, such as addresses found on a
# web page, are identified by the file they are saved in.
function Get-ToolSourcesFromFile {
    param (
        [Parameter(Mandatory=$True)] [string]$Path
    )
    $ast = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path $Path), [ref]$null, [ref]$null)
    $isText = { param($node) $node -is [System.Management.Automation.Language.StringConstantExpressionAst] -or
        $node -is [System.Management.Automation.Language.ExpandableStringExpressionAst] }

    $found = [System.Collections.Generic.List[object]]::new()
    $add = {
        param($Type, $Id, $Extent)
        if ($Type -eq 'package') { $Id = $Id -replace '^git\+' -replace '[\[<>=].*$' -replace '(?<=.)@[^/]*$' }
        if ($Id -match '(?:github|githubusercontent)\.com/([^/]+/[^/]+?)(?:\.git)?(?:/|$)') { $Id = $Matches[1] }
        $found.Add([PSCustomObject]@{ Type = $Type; Id = $Id; File = "$Path"; Line = $Extent.StartLineNumber; Offset = $Extent.StartOffset })
    }

    # Values of a command argument: a literal, or the list of a surrounding foreach.
    $resolve = {
        param($Node)
        if ($Node -is [System.Management.Automation.Language.VariableExpressionAst]) {
            for ($parent = $Node.Parent; $parent; $parent = $parent.Parent) {
                if ($parent -is [System.Management.Automation.Language.ForEachStatementAst] -and
                    $parent.Variable.VariablePath.UserPath -eq $Node.VariablePath.UserPath) {
                    return $parent.Condition.FindAll($isText, $true)
                }
            }
        } elseif (& $isText $Node) { return $Node }
    }

    foreach ($command in $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.CommandAst] }, $true)) {
        $elements = $command.CommandElements
        $named = @{}
        $positional = @()
        for ($i = 1; $i -lt $elements.Count; $i++) {
            if ($elements[$i] -is [System.Management.Automation.Language.CommandParameterAst]) {
                if ($i + 1 -lt $elements.Count) { $named[$elements[$i].ParameterName] = $elements[$i + 1]; $i++ }
            } else { $positional += $elements[$i] }
        }
        switch ($command.GetCommandName()) {
            'Get-GitHubRelease' { foreach ($value in (& $resolve $named['repo'])) { & $add 'github' $value.Value $value.Extent } }
            'Get-RawGitHubFile' { foreach ($value in (& $resolve $named['Url'])) { & $add 'github' $value.Value $value.Extent } }
            'Install-UvTool' { foreach ($value in (& $resolve $named['Package'])) { & $add 'package' $value.Value $value.Extent } }
            'Get-WinGet' { if ($positional.Count) { & $add 'winget' $positional[0].Value $command.Extent } }
            'Get-FileFromUri' {
                if ($named['FilePath'] -and (& $isText $named['FilePath'])) { & $add 'file' ($named['FilePath'].Value -split '[\\/]')[-1] $command.Extent }
            }
            { $_ -in 'npm', 'cargo', 'go' } {
                $words = @($elements | Where-Object { $_ -isnot [System.Management.Automation.Language.CommandParameterAst] } | ForEach-Object { $_.Extent.Text.Trim('"') } | Where-Object { $_ -notlike '--*' })
                if ($words.Count -gt 2 -and $words[1] -eq 'install' -and $command.Extent.Text -notmatch '--package-lock-only') { & $add 'package' $words[-1] $command.Extent }
            }
        }
    }

    # The list of repositories in git.ps1.
    foreach ($assignment in $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $node.Left.Extent.Text -eq '$repourls' }, $true)) {
        foreach ($value in $assignment.Right.FindAll($isText, $true)) { & $add 'github' $value.Value $value.Extent }
    }
    return $found
}
