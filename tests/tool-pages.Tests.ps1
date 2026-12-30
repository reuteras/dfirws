# The pages in setup/mkdocs/docs/tools are generated from the tool definitions with
# scripts/update-docs.ps1 (scripts/generate-tools-docs.py). These tests find definitions
# that were changed without updating the pages.

BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Get-ToolDefinitionAst.ps1"
    $script:toolsRoot = "$PSScriptRoot/../setup/mkdocs/docs/tools"
    $script:hint = 'run downloadFiles.ps1 for the changed sources and then scripts/update-docs.ps1'
    $files = @(Get-ChildItem "$PSScriptRoot/../resources/download/*.ps1") + @(Get-ChildItem "$PSScriptRoot/../setup/install/*.ps1")
    $script:definitions = @($files | ForEach-Object { Get-ToolDefinitionsFromFile -Path $_.FullName } | Where-Object Name)
    $script:pages = @{}
    foreach ($page in Get-ChildItem $script:toolsRoot -Directory | Get-ChildItem -Filter *.md | Where-Object Name -ne 'index.md') {
        $text = [IO.File]::ReadAllText($page.FullName) -replace "`r"
        $title = ($text -split "`r?`n", 2)[0] -replace '^# '
        $script:pages[$title] = $text
    }

    # The literal strings of a field. Text with variables is left out, since only the
    # download scripts know the values.
    function Get-LiteralText {
        param($Definition, [string]$Field)
        if (!$Definition.Keys.Contains($Field)) { return }
        $Definition.Keys[$Field].Ast.FindAll({ param($node)
            $node -is [System.Management.Automation.Language.StringConstantExpressionAst] }, $true) |
            Where-Object { $_.Value -and $_.Value -ne 'N/A' } | ForEach-Object { $_.Value -replace "`r" }
    }

    # Some actions depend on the profile or on what was downloaded.
    function Test-Conditional {
        param($Node)
        while ($Node.Parent) {
            $Node = $Node.Parent
            if ($Node -is [System.Management.Automation.Language.IfStatementAst]) {
                return $Node.Extent.Text -notmatch '\$TOOL_DEFINITIONS'
            }
        }
        return $false
    }
}

Describe "Generated tool pages" {
    It "has a page for every tool definition" {
        $missing = @($definitions.Name | Where-Object { !$pages.ContainsKey($_) } | Sort-Object -Unique)
        $missing | Should -BeNullOrEmpty -Because $hint
    }

    It "has no page without a tool definition" {
        $orphans = @($pages.Keys | Where-Object { $_ -notin $definitions.Name } | Sort-Object)
        $orphans | Should -BeNullOrEmpty -Because $hint
    }

    It "shows the current <_>" -ForEach 'Notes', 'Tips', 'Usage', 'SampleCommands', 'InstallVerifyCommand' {
        $field = $_
        $old = @(foreach ($definition in $definitions) {
            $page = $pages[$definition.Name]
            if ($page -and @(Get-LiteralText $definition $field | Where-Object { !$page.Contains($_) }).Count) { $definition.Name }
        })
        $old | Should -BeNullOrEmpty -Because $hint
    }

    It "shows the current right-click actions" {
        $old = @(foreach ($definition in $definitions) {
            if (!$definition.Keys.Contains('ContextMenu') -or !$pages[$definition.Name]) { continue }
            $names = $definition.Keys['ContextMenu'].Ast.FindAll({ param($node)
                $node -is [System.Management.Automation.Language.HashtableAst] }, $true) |
                Where-Object { $_.KeyValuePairs.Item1.Extent.Text -contains 'Command' } |
                Where-Object { !(Test-Conditional $_) } |
                ForEach-Object { $_.KeyValuePairs | Where-Object { $_.Item1.Extent.Text -eq 'Name' } } |
                Where-Object { $_.Item2.Extent.Text -match '^(["''])[^$]*\1$' } |
                ForEach-Object { $_.Item2.Extent.Text.Trim('"', "'") }
            if (@($names | Where-Object { !$pages[$definition.Name].Contains($_) }).Count) { $definition.Name }
        })
        $old | Should -BeNullOrEmpty -Because $hint
    }
}
