<#
.SYNOPSIS
    Regenerate the tool documentation and open a pull request with the changes.

.DESCRIPTION
    Updates main, creates the branch docs/update-<date>-<time>, runs
    scripts/generate-tools-docs.py and, when files under setup/mkdocs changed,
    commits them, pushes the branch and opens a pull request with gh. With no
    changes the branch is deleted. The script returns to the branch it started
    on.

    The working tree must be clean, so unrelated changes are never committed.

.PARAMETER KeepOrphans
    Keep pages that are no longer generated from the tool metadata, for example
    after a tool was removed or moved to another category. By default they are
    deleted (generate-tools-docs.py --delete-orphans).

.PARAMETER DryRun
    Run the generator on the new branch and show the changes, but do not
    commit, push or open a pull request. The branch is kept for review.

.PARAMETER Base
    Branch to start from and open the pull request against. Default: main.

.EXAMPLE
    .\scripts\update-docs.ps1
    .\scripts\update-docs.ps1 -DryRun
#>
param (
    [switch]$DryRun,
    [switch]$KeepOrphans,
    [string]$Base = "main"
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
$docsPaths = @("setup/mkdocs")

function Invoke-Git {
    param ([string[]]$Arguments)

    & git @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "git $($Arguments -join ' ') failed with exit code $LASTEXITCODE"
    }
}

function Get-GhPath {
    $gh = Get-Command gh -ErrorAction SilentlyContinue
    if ($gh) {
        return $gh.Source
    }
    $default = "${env:ProgramFiles}\GitHub CLI\gh.exe"
    if (Test-Path $default) {
        return $default
    }
    throw "gh (GitHub CLI) not found"
}

function Get-PythonPath {
    foreach ($name in @("python3", "python", "py")) {
        $python = Get-Command $name -ErrorAction SilentlyContinue
        if ($python) {
            return $python.Source
        }
    }
    throw "Python not found"
}

Push-Location $repoRoot
try {
    if (git status --porcelain) {
        throw "The working tree has uncommitted changes. Commit or stash them first."
    }

    $gh = if ($DryRun) { $null } else { Get-GhPath }
    $python = Get-PythonPath
    $startBranch = (git rev-parse --abbrev-ref HEAD).Trim()
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $branch = "docs/update-$stamp"

    Write-Output "Updating $Base and creating $branch"
    Invoke-Git -Arguments @("fetch", "--quiet", "origin", $Base)
    Invoke-Git -Arguments @("switch", "--quiet", $Base)
    Invoke-Git -Arguments @("merge", "--quiet", "--ff-only", "origin/$Base")
    Invoke-Git -Arguments @("switch", "--quiet", "--create", $branch)

    $committed = $false
    try {
        Write-Output "Generating documentation"
        $generatorArgs = @(".\scripts\generate-tools-docs.py", "--docs-root", ".\setup\mkdocs\docs")
        if (-not $KeepOrphans) {
            $generatorArgs += "--delete-orphans"
        }
        & $python @generatorArgs
        if ($LASTEXITCODE -ne 0) {
            throw "generate-tools-docs.py failed with exit code $LASTEXITCODE"
        }

        Invoke-Git -Arguments (@("add", "--all", "--") + $docsPaths)
        $changed = @(git diff --cached --no-renames --name-only)
        if ($changed.Count -eq 0) {
            Write-Output "No documentation changes."
            return
        }

        $other = @(git status --porcelain -- . ":(exclude)setup/mkdocs")
        if ($other.Count -gt 0) {
            Write-Warning "Files outside setup/mkdocs changed and are not committed:`n$($other -join "`n")"
        }

        $added = @(git diff --cached --no-renames --name-only --diff-filter=A).Count
        $deleted = @(git diff --cached --no-renames --name-only --diff-filter=D).Count
        $modified = $changed.Count - $added - $deleted
        $summary = "$($changed.Count) files: $modified modified, $added added, $deleted deleted"
        Write-Output "Changes: $summary"

        if ($DryRun) {
            git diff --cached --stat
            Write-Output "Dry run: changes are staged on $branch and not committed."
            $committed = $true
            return
        }

        $date = Get-Date -Format "yyyy-MM-dd"
        Invoke-Git -Arguments @("commit", "--quiet", "-m", "Update tool documentation $date", "-m", "Standard update of the generated tool pages with scripts/generate-tools-docs.py ($summary).")
        $committed = $true

        Write-Output "Pushing $branch"
        Invoke-Git -Arguments @("push", "--quiet", "--set-upstream", "origin", $branch)

        $body = @"
Standard update of the generated tool documentation in ``setup/mkdocs/docs`` with ``scripts/generate-tools-docs.py``.

$summary.
"@
        & $gh pr create --base $Base --head $branch --title "Update tool documentation $date" --body $body
        if ($LASTEXITCODE -ne 0) {
            throw "gh pr create failed with exit code $LASTEXITCODE"
        }
    } finally {
        if (-not $DryRun -or -not $committed) {
            if (-not $committed) {
                # Throw away generated files and the empty branch
                git reset --quiet --hard
                git clean --quiet -fd -- @docsPaths
            }
            git switch --quiet $startBranch
            if (-not $committed) {
                git branch --quiet -D $branch
            }
        }
    }
} finally {
    Pop-Location
}
