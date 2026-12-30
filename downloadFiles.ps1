<#

.SYNOPSIS
    Download files and prepare the sandbox.

.DESCRIPTION
    This script downloads files and prepares the sandbox for DFIRWS.

.EXAMPLE
    .\downloadFiles.ps1
    This will download all files needed for DFIRWS.

.EXAMPLE
    .\downloadFiles.ps1 -AllTools -Enrichment
    This will download all files needed for DFIRWS and update enrichments.

.EXAMPLE
    .\downloadFiles.ps1 -Python
    This will download and update packages for Python but no other files.

.EXAMPLE
    .\downloadFiles.ps1 -Basic
    This will only run basic.ps1 and update the runtimes, build tools and installers used in sandboxes, such as Java, Python and Ghidra. No sandboxes are started.

.EXAMPLE
    .\downloadFiles.ps1 -Freshclam
    This will download and update ClamAV databases with Freshclam.

.EXAMPLE
    .\downloadFiles.ps1 -SkipSupplyChainAudit
    This will download all files needed for DFIRWS but skip supply chain security audit checks (pip-audit, npm audit, govulncheck, cargo audit).

.EXAMPLE
    .\downloadFiles.ps1 -ShowErrors
    This will only show errors, warnings and failures from the log files without doing any updates.

.EXAMPLE
    .\downloadFiles.ps1 -VerifyOnSuccess
    Run all checks only after clean downloads. -Verify takes precedence if both switches are supplied.

.EXAMPLE
    .\downloadFiles.ps1 -Verify -SkipFunctionalTests
    Check the existing cache, run Pester and verify the offline sandbox without launching menu commands.

.EXAMPLE
    .\downloadFiles.ps1 -ContextMenus
    Rebuild the right-click menu files and the desktop shortcuts in downloads\dfirws from the tool metadata (tools_*.json) without downloading anything or starting a sandbox. Every update also does this at the end.

.EXAMPLE
    .\downloadFiles.ps1 -ClamScan
    This will run a ClamAV scan of installed tools in an isolated sandbox.

.EXAMPLE
    .\downloadFiles.ps1 -YaraScan
    This will run a YARA scan of installed tools in an isolated sandbox.

.EXAMPLE
    .\downloadFiles.ps1 -ClamScan -YaraScan
    This will run ClamAV and YARA scans in parallel within the same sandbox.

.EXAMPLE
    .\downloadFiles.ps1 -AllTools -Enrichment -Freshclam
    This will download all files needed for DFIRWS, update enrichments and ClamAV databases with Freshclam.

.EXAMPLE
    .\downloadFiles.ps1 -DistributionProfile Basic
    Download a basic distribution without large optional tools and without Rust, Go, and MSYS2 toolchains.

.EXAMPLE
    .\downloadFiles.ps1 -DistributionProfile Full
    Download all tools (same as default behavior).

.NOTES
    File Name      : downloadFiles.ps1
    Author         : Peter R

.LINK
    https://github.com/reuteras/dfirws
#>

param(
    [Parameter(HelpMessage = "Select distribution profile (Basic or Full).")]
    [ValidateSet("Basic", "Full")]
    [string]$DistributionProfile = "",
    [Parameter(HelpMessage = "Download all tools for dfirws.")]
    [Switch]$AllTools,
    [Parameter(HelpMessage = "Update the files in basic.ps1: runtimes, build tools and installers used in sandboxes.")]
    [Switch]$Basic,
    [Parameter(HelpMessage = "Update Didier Stevens tools.")]
    [Switch]$Didier,
    [Parameter(HelpMessage = "Debug downloads.")]
    [Switch]$DebugDownloads,
    [Parameter(HelpMessage = "Update enrichment.")]
    [Switch]$Enrichment,
    [Parameter(HelpMessage = "Run ClamAV scan of installed tools in sandbox.")]
    [Switch]$ClamScan,
    [Parameter(HelpMessage = "Run YARA scan of installed tools in sandbox.")]
    [Switch]$YaraScan,
    [Parameter(HelpMessage = "Only rebuild the right-click menu files and the desktop shortcuts from the tool metadata in downloads\dfirws.")]
    [Switch]$ContextMenus,
    [Parameter(HelpMessage = "Update ClamAV databases with Freshclam.")]
    [Switch]$Freshclam,
    [Parameter(HelpMessage = "Update git repositories.")]
    [Switch]$Git,
    [Parameter(HelpMessage = "Update GoLang.")]
    [Switch]$GoLang,
    [Parameter(HelpMessage = "Update files downloaded via HTTP.")]
    [Switch]$Http,
    [Parameter(HelpMessage = "Don't update Visual Studio Code Extensions via http.")]
    [Switch]$HttpNoVSCodeExtensions,
    [Parameter(HelpMessage = "Update KAPE.")]
    [Switch]$Kape,
    [Parameter(HelpMessage = "Update Threat Intel for LogBoost.")]
    [Switch]$LogBoost,
    [Parameter(HelpMessage = "Update MSYS2.")]
    [Switch]$MSYS2,
    [Parameter(HelpMessage = "Update Node.")]
    [Switch]$Node,
    [Parameter(HelpMessage = "Update PowerShell and modules.")]
    [Switch]$PowerShell,
    [Parameter(HelpMessage = "Update Python.")]
    [Switch]$Python,
    [Parameter(HelpMessage = "Update releases from GitHub.")]
    [Switch]$Release,
    [Parameter(HelpMessage = "Update Rust.")]
    [Switch]$Rust,
    [Parameter(HelpMessage = "Update tools downloaded via winget.")]
    [Switch]$Winget,
    [Parameter(HelpMessage = "Run host checks and offline sandbox verification.")]
    [Switch]$Verify,
    [Parameter(HelpMessage = "Run verification only after downloads with no logged errors, warnings or failures.")]
    [Switch]$VerifyOnSuccess,
    [Parameter(HelpMessage = "Check menu registrations, programs and samples without launching menu commands.")]
    [Switch]$SkipFunctionalTests,
    [Parameter(HelpMessage = "Install and Update Visual Studio buildtools.")]
    [Switch]$VisualStudioBuildTools,
    [Parameter(HelpMessage = "Update Zimmerman tools.")]
    [Switch]$Zimmerman,
    [Parameter(HelpMessage = "Allow curl alias.")]
    [Switch]$AllowCurlAlias,
    [Parameter(HelpMessage = "Skip supply chain security audit checks (pip-audit, npm audit, govulncheck, cargo audit).")]
    [Switch]$SkipSupplyChainAudit,
    [Parameter(HelpMessage = "Show errors, warnings and failures from log files without doing any updates.")]
    [Switch]$ShowErrors
    )

if ($SkipFunctionalTests -and !$Verify -and !$VerifyOnSuccess -and !$ShowErrors) {
    throw 'Use -SkipFunctionalTests with -Verify or -VerifyOnSuccess.'
}

if (Test-Path ".\resources\download\common.ps1") {
    . ".\resources\download\common.ps1"
} else {
    Write-DateLog "Error: common.ps1 not found. Please check your installation."
    Exit 1
}

if (Test-Path ".\dfirws-config.ps1") {
    . ".\dfirws-config.ps1"
} elseif (Test-Path ".\dfirws-config.ps1.template") {
    . ".\dfirws-config.ps1.template"
} else {
    Write-DateLog "Error: Neither dfirws-config.ps1 nor dfirws-config.ps1.template found. Please check your installation."
    Exit 1
}

if (Test-Path ".\local\defaults\profiles.ps1") {
    . ".\local\defaults\profiles.ps1"
}

if (Test-Path ".\local\profile-config.ps1") {
    . ".\local\profile-config.ps1"
}

# Load sandbox config for download-time settings (e.g. WSDFIR_CHANGELOG)
# .txt files cannot be dot-sourced directly (PowerShell opens them in Notepad),
# so copy to a .ps1 temp file first, matching the pattern in start_sandbox.ps1.
$configTmp = Join-Path $env:TEMP "dfirws_config_$PID.ps1"
if (Test-Path ".\local\config.txt") {
    Copy-Item ".\local\config.txt" $configTmp -Force
} elseif (Test-Path ".\local\defaults\config.txt") {
    Copy-Item ".\local\defaults\config.txt" $configTmp -Force
}
if (Test-Path $configTmp) {
    . $configTmp
    Remove-Item $configTmp -Force -ErrorAction SilentlyContinue
}
if (-not (Test-Path variable:WSDFIR_CHANGELOG)) { $WSDFIR_CHANGELOG = "Yes" }

# Resolve active profile: CLI parameter > config file > none (Full)
if ($DistributionProfile -ne "") {
    $activeProfileName = $DistributionProfile
} elseif ((Test-Path variable:DFIRWS_PROFILE) -and $DFIRWS_PROFILE -ne "") {
    $activeProfileName = $DFIRWS_PROFILE
} else {
    $activeProfileName = ""
}

# Build effective configuration from profile
if ($activeProfileName -ne "" -and (Test-Path variable:DFIRWS_PROFILES) -and $DFIRWS_PROFILES.ContainsKey($activeProfileName)) {
    Write-DateLog "Using profile: $activeProfileName"
    $activeProfile = $DFIRWS_PROFILES[$activeProfileName]

    # Script toggles (with per-script overrides from user config)
    $profileNodeEnabled    = $activeProfile.Scripts["node"]
    $profileRustEnabled    = $activeProfile.Scripts["rust"]
    $profileGoEnabled      = $activeProfile.Scripts["go"]
    $profileMsys2Enabled   = $activeProfile.Scripts["msys2"]

    if (Test-Path variable:DFIRWS_PROFILE_NODE)    { $profileNodeEnabled    = $DFIRWS_PROFILE_NODE }
    if (Test-Path variable:DFIRWS_PROFILE_RUST)    { $profileRustEnabled    = $DFIRWS_PROFILE_RUST }
    if (Test-Path variable:DFIRWS_PROFILE_GO)      { $profileGoEnabled      = $DFIRWS_PROFILE_GO }
    if (Test-Path variable:DFIRWS_PROFILE_MSYS2)   { $profileMsys2Enabled   = $DFIRWS_PROFILE_MSYS2 }

    # Resolve extras include list
    $DFIRWS_EXTRAS_RESOLVED = @()
    if ((Test-Path variable:DFIRWS_EXTRAS) -and $null -ne $DFIRWS_EXTRAS) {
        $DFIRWS_EXTRAS_RESOLVED = $DFIRWS_EXTRAS
    }

    # Build effective exclude list (extras override exclusions)
    $DFIRWS_EXCLUDE_TOOLS = [System.Collections.Generic.List[string]]::new()
    foreach ($tool in $activeProfile.ExcludeTools) {
        if ($DFIRWS_EXTRAS_RESOLVED -notcontains $tool) {
            $DFIRWS_EXCLUDE_TOOLS.Add($tool)
        }
    }

    if ($DFIRWS_EXCLUDE_TOOLS.Count -gt 0) {
        Write-DateLog "Profile excludes: $($DFIRWS_EXCLUDE_TOOLS -join ', ')"
    }
    if ($DFIRWS_EXTRAS_RESOLVED.Count -gt 0) {
        Write-DateLog "Extras included: $($DFIRWS_EXTRAS_RESOLVED -join ', ')"
    }

    # Build git repo exclude list (consumed by git.ps1 via dot-sourcing)
    $DFIRWS_EXCLUDE_GIT_REPOS = @()
    if ($null -ne $activeProfile.ExcludeGitRepos) {
        $DFIRWS_EXCLUDE_GIT_REPOS = $activeProfile.ExcludeGitRepos
    }
    if ($DFIRWS_EXCLUDE_GIT_REPOS.Count -gt 0) {
        Write-DateLog "Profile excludes git repos: $($DFIRWS_EXCLUDE_GIT_REPOS -join ', ')"
    }
} else {
    # No profile = Full behavior (everything included)
    $profileNodeEnabled    = $true
    $profileRustEnabled    = $true
    $profileGoEnabled      = $true
    $profileMsys2Enabled   = $true
    $DFIRWS_EXCLUDE_TOOLS = @()
    $DFIRWS_EXTRAS_RESOLVED = @()
    $DFIRWS_EXCLUDE_GIT_REPOS = @()
}

# Shortcuts are built once here and only unpacked when a sandbox starts.
function Update-DesktopShortcuts {
    try {
        $count = Update-ShortcutArchive -Directory ".\downloads\dfirws" -TerminalArchive ".\downloads\terminal.zip" -ExcludedTools $DFIRWS_EXCLUDE_TOOLS
        Write-DateLog "Created $count shortcuts."
    } catch {
        Write-DateLog "WARNING: Could not create shortcuts.zip, so the shortcuts are created when the sandbox starts: $_"
    }
}

# Menu files are built from tools_<source>.json, so they can be rebuilt without
# downloads or sandboxes, for example after a change to the menu generator.
if ($ContextMenus.IsPresent) {
    $rebuilt = @(Update-ContextMenuFiles -Directory ".\downloads\dfirws" -ExcludedTools $DFIRWS_EXCLUDE_TOOLS)
    Write-DateLog "Rebuilt the context menus of $($rebuilt.Count) sources: $($rebuilt -join ', ')."
    Update-DesktopShortcuts
    if (@($PSBoundParameters.Keys | Where-Object { $_ -notin 'ContextMenus', 'DistributionProfile' }).Count -eq 0) {
        exit 0
    }
}

# Scan log files for errors, warnings and failures, using the same filters as -ShowErrors.
# Used both to gate -VerifyOnSuccess and for the final summary at the end of the script.
function Get-LogIssues {
    # The tool reports list file names such as error_prone_annotations-2.35.1.jar. A failed
    # check is logged as ERROR in verify.txt.
    $excludedLogs = "verify.txt", "verify-progress.txt", "security.txt", "*-tools.txt", "*-tools.csv", "verify-summary.json", "menu-coverage.json",
        "metadata-validation.txt", "pester-output.txt", "pester-results.xml", "menu-output.txt",
        "shortcut-results.csv", "context-menu-results.csv"
    # context-menu-logs holds tool output from failed menu tests; verify.txt reports them.
    $logFiles = Get-ChildItem .\log\* -Recurse -File -Exclude $excludedLogs | Where-Object { $_.FullName -notmatch '[\\/]context-menu-logs[\\/]' }

    $warnings = $logFiles | Select-String -Pattern "warning" | Where-Object {
        # npm audit advisory titles ("pkg: ... - https://github.com/advisories/GHSA-...") can
        # contain words like "error"; the advisories are reported in security.txt instead.
        $_.Line -notmatch "https://github.com/advisories/GHSA-" -and
        $_.Line -notmatch " INFO " -and
        $_.Line -notmatch "This is taking longer than usual" -and
        $_.Line -notmatch "Installing collected packages" -and
        $_.Line -notmatch "pymispwarninglists" -and
        $_.Line -notmatch "warning: be sure to add" -and
        $_.Line -notmatch "create mode " -and
        $_.Line -notmatch "delete mode " -and
        $_.Line -notmatch "rename " -and
        $_.Line -notmatch "reinstalling" -and
        $_.Line -notmatch "origin/main Updating" -and
        $_.Line -notmatch "new branch" -and
        $_.Line -notmatch "warnings.py" -and
        $_.Line -notmatch "core_perl" -and
        $_.Line -notmatch "unused import" -and
        $_.Line -notmatch "unused variable" -and
        $_.Line -notmatch "is never used" -and
        $_.Line -notmatch "is never constructed" -and
        $_.Line -notmatch "elided elsewhere is confusing" -and
        $_.Line -notmatch "generated [0-9]+ warnings" -and
        $_.Line -notmatch "EVTX-ATTACK-SAMPLES" -and
        $_.line -notmatch "skipping tool at index" -and
        $_.Line -notmatch "the report will be incomplete" -and
        $_.Line -notmatch "allowed warnings? found in" -and
        $_.Line -notmatch "unmaintained" -and
        $_.Line -notmatch "unsound" -and
        $_.Line -notmatch "WARNING: Defender:" -and
        $_.Line -notmatch "WARNING: Files" -and
        # pacman's notice before a core update. install_msys2.ps1 only lets core updates run
        # on the sandbox's local disk; a failed one still shows as "Can't create '...'".
        $_.Line -notmatch "warning: terminate other MSYS2 programs before proceeding" -and
        # pacman keeps a modified config file and writes the packaged one next to it as
        # .pacnew (e.g. the mirrorlists when the pacman-mirrors package updates). Nothing to act on.
        $_.Line -notmatch "warning: \S+ installed as \S+\.pacnew" -and
        # Harmless CMake "developer warning": CMAKE_SH is deliberately passed on the
        # command line to bypass the MinGW Makefiles generator's sh.exe-on-PATH check
        # (see install_msys2.ps1), and CMake flags it as unused-cli because it's read by
        # its own generator startup code rather than by the project's CMakeLists.txt.
        $_.Line -notmatch "CMake Warning \(unused-cli\)" -and
        # Build notices about the dependencies of upstream Rust tools: yanked crates pinned in
        # their Cargo.lock files, deprecated std modules and Cargo's future-incompatibility
        # report. Nothing to change in dfirws. Advisories are reported in security.txt.
        $_.Line -notmatch "in Cargo\.lock is yanked in registry" -and
        $_.Line -notmatch "^Warning:\s+yanked" -and
        $_.Line -notmatch "warning: use of deprecated " -and
        $_.Line -notmatch "will be rejected by a future version of Rust"
    }

    $errors = $logFiles | Select-String -Pattern "error" | Where-Object {
        # npm audit advisory titles ("pkg: ... - https://github.com/advisories/GHSA-...") can
        # contain words like "error"; the advisories are reported in security.txt instead.
        $_.Line -notmatch "https://github.com/advisories/GHSA-" -and
        $_.Line -notmatch "Error: no test specified" -and
        $_.Line -notmatch "pretty.errors" -and
        $_.Line -notmatch "Copied (replaced existing)" -and
        $_.Line -notmatch "INFO" -and
        $_.Line -notmatch "perl-Error" -and
        # Hide cargo's "Downloaded <crate>" lines, but keep "Error: Downloaded file ... is
        # not the correct type" from Get-Winget so failed downloads block -VerifyOnSuccess.
        $_.Line -notmatch "(?<!Error: )Downloaded " -and
        $_.Line -notmatch "/cffi/error.py" -and
        $_.Line -notmatch "github/workflows" -and
        $_.Line -notmatch " Compiling " -and
        $_.Line -notmatch "create mode " -and
        $_.Line -notmatch "delete mode " -and
        $_.Line -notmatch "rename " -and
        $_.Line -notmatch "new branch" -and
        $_.Line -notmatch "origin/main Updating" -and
        $_.Line -notmatch "libgpg-error" -and
        $_.Line -notmatch "could not be locally" -and
        $_.Line -notmatch "via WKD" -and
        $_.Line -notmatch "ERROR: 9DD0D4217D75" -and
        $_.Line -notmatch "msys64\\usr\\" -and
        $_.Line -notmatch "gpg-error.exe" -and
        $_.Line -notmatch "gpg: error reading key: Network error" -and
        $_.Line -notmatch "gpg: error reading key: No data" -and
        $_.Line -notmatch "gpg: error reading key: general error" -and
        $_.Line -notmatch "ERROR: Could not update key:" -and
        $_.Line -notmatch "Error Getting File from" -and
        $_.Line -notmatch "Adding thiserror" -and
        $_.Line -notmatch "gpg-error" -and
        $_.Line -notmatch "gpg: error reading key: Try again later" -and
        $_.Line -notmatch "EVTX-ATTACK-SAMPLES" -and
        $_.Line -notmatch "error\[vulnerability\]" -and
        $_.Line -notmatch "error\[unmaintained\]" -and
        $_.Line -notmatch "error\[unsound\]" -and
        $_.Line -notmatch "error\[notice\]" -and
        # cargo audit per-binary summary ("error: 2 vulnerabilities found in C:\cargo\bin\x.exe").
        # The RUSTSEC advisories themselves are reported in security.txt.
        $_.Line -notmatch "vulnerabilit(y|ies) found in" -and
        # cargo audit advisory titles such as "Title: Unsoundness in `Error::downcast_mut()`"
        # contain "error"; the advisories are reported in security.txt.
        $_.Line -notmatch "^Title:\s" -and
        # Cargo's future-incompatibility notice matches only through a crate name
        # (proc-macro-error2).
        $_.Line -notmatch "will be rejected by a future version of Rust" -and
        $_.Line -notmatch "SIGNATURE_BASE_" -and
        $_.Line -notmatch "Total errors:" -and
        $_.Line -notmatch "error scanning C:"
    }

    $failed = $logFiles | Select-String -Pattern "Failed" | Where-Object {
        # npm audit advisory titles ("pkg: ... - https://github.com/advisories/GHSA-...") can
        # contain words like "error"; the advisories are reported in security.txt instead.
        $_.Line -notmatch "https://github.com/advisories/GHSA-" -and
        $_.Line -notmatch "A connection attempt failed because the connected party did not" -and
        $_.Line -notmatch "ucrt64/share" -and
        $_.Line -notmatch "origin/main Updating" -and
        $_.Line -notmatch "origin/master Updating" -and
        $_.Line -notmatch "EVTX-ATTACK-SAMPLES" -and
        $_.Line -notmatch "failed-to-read-json.js" -and
        $_.Line -notmatch "LUMEN/src/sigma-master"
    }

    # Match the severity only. A successful tool name or a reference to
    # -ShowErrors in the details must never turn a warning into a failure.
    if (Test-Path .\log\verify.txt) {
        $errors = @($errors | Where-Object { $_ }) + @(Select-String -Path .\log\verify.txt -Pattern '^(?:[\d: -]+ - )?ERROR\b')
        $warnings = @($warnings | Where-Object { $_ }) + @(Select-String -Path .\log\verify.txt -Pattern '^(?:[\d: -]+ - )?WARNING\b')
    }

    return [PSCustomObject]@{
        Warnings = $warnings
        Errors   = $errors
        Failed   = $failed
    }
}

if (-not $ShowErrors.IsPresent) {

$ProgressPreference = "SilentlyContinue"

# Ensure that we have the necessary tools installed
if (! (Get-Command "git.exe" -ErrorAction SilentlyContinue)) {
    Write-DateLog "Error: git.exe not found. Please install Git for Windows and add it to PATH."
    Exit 1
}

if (! (Get-Command "rclone.exe" -ErrorAction SilentlyContinue)) {
    Write-DateLog "Error: rclone.exe not found. Please install rclone and add it to PATH."
    Exit 1
}

if (! (Get-Command "7z.exe" -ErrorAction SilentlyContinue)) {
    $found = @("${env:ProgramFiles}\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (! $found) {
        Write-DateLog "Error: 7z.exe not found. Please install 7-Zip."
        Exit 1
    }
}

if (! (Get-Command "winget.exe" -ErrorAction SilentlyContinue)) {
    Write-DateLog "Error: winget.exe not found."
    Exit 1
}

if (! $AllowCurlAlias.IsPresent) {
    $cmd = Get-Command curl

    if ($cmd.CommandType -eq "Alias") {
        Write-DateLog "Error: curl is an alias to $($cmd.Definition) which won't work in this script."
        Exit 1
    }
}

# Ensure configuration exists for rclone
rclone.exe config touch | Out-Null

# Keep Invoke-SandboxTest.ps1 from starting a sandbox until this run ends. Do not wrap
# the run in try/finally: errors that it now continues after would then stop it.
. "$PSScriptRoot\scripts\lib\SandboxLock.ps1"
$sandboxLock = Enter-SandboxLock -Root $PSScriptRoot
if (!$sandboxLock) {
    Write-DateLog "Another download or a test sandbox start is running, or a stopped download has not released tmp\sandbox.lock. Close its PowerShell window."
    Exit 1
}

if ( tasklist | Select-String "(WindowsSandboxClient|WindowsSandboxRemote)" ) {
    Write-DateLog "Sandbox can't be running while updating."
    Exit 1
}

if ($AllTools.IsPresent) {
    Write-DateLog "Download all tools for dfirws."
    $all = $true
} elseif ($Basic.IsPresent -or $ClamScan.IsPresent -or $YaraScan.IsPresent -or $Didier.IsPresent -or $Enrichment.IsPresent -or $Freshclam.IsPresent -or $Git.IsPresent -or $GoLang.IsPresent -or $Http.IsPresent -or $Kape.IsPresent -or $LogBoost.IsPresent -or $MSYS2.IsPresent -or $Node.IsPresent -or $PowerShell.IsPresent -or $Python.IsPresent -or $Release.IsPresent -or $Rust.IsPresent -or $Winget.IsPresent -or $Verify.IsPresent -or $VerifyOnSuccess.IsPresent -or $VisualStudioBuildTools.IsPresent -or $Zimmerman.IsPresent) {
    $all = $false
} elseif ($DistributionProfile -ne "") {
    Write-DateLog "Download tools for dfirws using profile: $DistributionProfile"
    $all = $true
} else {
    Write-DateLog "No arguments given. Will download all tools for dfirws."
    $all = $true
}

if ($all -eq $false) {
    if (! (Test-Path "${TOOLS}\bin" )) {
        Write-DateLog "No tools directory found. You have to run this script without arguments first."
        Exit 1
    }
}

# Create directories
if (!(Test-Path "${SETUP_PATH}")) {
    New-Item -ItemType Directory -Force -Path "${SETUP_PATH}" 2>&1 | Out-Null
}

if (!(Test-Path "${SETUP_PATH}\dfirws")) {
    New-Item -ItemType Directory -Force -Path "${SETUP_PATH}\dfirws" 2>&1 | Out-Null
}

if (!(Test-Path "${SETUP_PATH}\.etag")) {
    New-Item -ItemType Directory -Force -Path "${SETUP_PATH}\.etag" 2>&1 | Out-Null
}

if (!(Test-Path "${TOOLS}")) {
    New-Item -ItemType Directory -Force -Path "${TOOLS}" 2>&1 | Out-Null
}

if (!(Test-Path "${TOOLS}\bin")) {
    New-Item -ItemType Directory -Force -Path "${TOOLS}\bin" 2>&1 | Out-Null
}

# Apply defaults for supply chain security settings if not set by config
if (-not (Test-Path variable:SUPPLY_CHAIN_SECURITY_AUDIT)) { $SUPPLY_CHAIN_SECURITY_AUDIT = $true }
if (-not (Test-Path variable:RUSTSEC_ALLOWLIST))           { $RUSTSEC_ALLOWLIST = @("RUSTSEC-2021-0139", "RUSTSEC-2021-0153", "RUSTSEC-2026-0002") }
if (-not (Test-Path variable:NPM_AUDIT_ALLOWLIST))         { $NPM_AUDIT_ALLOWLIST = @() }
if (-not (Test-Path variable:PIP_AUDIT_ALLOWLIST))         { $PIP_AUDIT_ALLOWLIST = @() }
if (-not (Test-Path variable:GO_VULN_ALLOWLIST))           { $GO_VULN_ALLOWLIST = @() }
# CLI flag overrides config setting
if ($SkipSupplyChainAudit.IsPresent) { $SUPPLY_CHAIN_SECURITY_AUDIT = $false }

# Write profile settings for sandbox scripts to read
$rustsecAllowlistFormatted  = ($RUSTSEC_ALLOWLIST  | ForEach-Object { "`"$_`"" }) -join ", "
$npmAllowlistFormatted      = ($NPM_AUDIT_ALLOWLIST | ForEach-Object { "`"$_`"" }) -join ", "
$pipAllowlistFormatted      = ($PIP_AUDIT_ALLOWLIST | ForEach-Object { "`"$_`"" }) -join ", "
$goAllowlistFormatted       = ($GO_VULN_ALLOWLIST   | ForEach-Object { "`"$_`"" }) -join ", "
$profileContent = @"
# Auto-generated by downloadFiles.ps1 - do not edit
`$DFIRWS_EXCLUDE_TOOLS = @($( ($DFIRWS_EXCLUDE_TOOLS | ForEach-Object { "`"$_`"" }) -join ", " ))
`$SUPPLY_CHAIN_SECURITY_AUDIT = `$$($SUPPLY_CHAIN_SECURITY_AUDIT.ToString().ToLower())
`$RUSTSEC_ALLOWLIST  = @($rustsecAllowlistFormatted)
`$NPM_AUDIT_ALLOWLIST = @($npmAllowlistFormatted)
`$PIP_AUDIT_ALLOWLIST = @($pipAllowlistFormatted)
`$GO_VULN_ALLOWLIST   = @($goAllowlistFormatted)
"@
$profileContent | Set-Content "${TOOLS}\dfirws-profile.ps1" -Encoding UTF8

if (!(Test-Path "${TOOLS}\lib")) {
    New-Item -ItemType Directory -Force -Path "${TOOLS}\lib" 2>&1 | Out-Null
}

if (!(Test-Path "${TOOLS}\Zimmerman")) {
    New-Item -ItemType Directory -Force -Path "${TOOLS}\Zimmerman" 2>&1 | Out-Null
}

if (Test-Path "${TOOLS}\Debug") {
    Remove-Item -Recurse -Force "${TOOLS}\Debug" 2>&1 | Out-Null
}

if (! (Test-Path -Path ".\log" )) {
    New-Item -ItemType Directory -Force -Path ".\log" > $null
}
Get-Date > ".\log\log.txt"
Get-Date > ".\log\logboost.txt"
Get-Date > ".\log\jobs.txt"
Get-Date | Set-Content ".\log\verify.txt" -Encoding UTF8

# install-logs no longer gets written to (it held per-script stdout/stderr
# and event log exports added while diagnosing a since-fixed -verify issue).
# Remove any leftover directory from an older run so its stale content can't
# keep being misread as coming from this run.
if (Test-Path ".\log\install-logs") {
    Remove-Item -Recurse -Force ".\log\install-logs" | Out-Null
}

if ($DebugDownloads.IsPresent) {
    Write-DateLog "Debug mode enabled."
    New-Item -ItemType Directory -Force -Path "${TOOLS}\Debug" 2>&1 | Out-Null
}

if ($all -or $Basic.IsPresent -or $Didier.IsPresent -or $GoLang.IsPresent -or $Http.IsPresent -or $Python.IsPresent -or $Release.IsPresent) {
    if ($GITHUB_USERNAME -ne "YOUR GITHUB USERNAME" -and $GITHUB_TOKEN -ne "YOUR GITHUB TOKEN") {
        $GH_USER = "${GITHUB_USERNAME}"
        $GH_PASS = "${GITHUB_TOKEN}"
    } else {
        Write-DateLog "Use GitHub username and token to avoid problems with rate limits on GitHub."
        $GH_USER = Read-Host "Enter GitHub user name"
        $PASS = Read-Host "Enter GitHub token" -AsSecureString
        $GH_PASS =[Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($PASS))
        $null = $GH_PASS
        $null = $GH_USER
    }
    if (("" -eq $GH_USER) -or ("" -eq $GH_PASS)) {
        Write-DateLog "Error: No GitHub username or token given. Can't continue."
        Exit 1
    }
    switch (Test-GitHubToken -User $GH_USER -Token $GH_PASS) {
        "invalid" {
            Write-DateLog "Error: GitHub rejected the token (invalid or expired). Create a new token, or remove the old one from dfirws-config.ps1 to be prompted. Can't continue."
            Exit 1
        }
        "unknown" {
            Write-DateLog "Warning: Could not verify the GitHub token (network problem?). Continuing."
        }
    }
}

if ($all -or $Basic.IsPresent -or $Freshclam.IsPresent -or $GoLang.IsPresent -or $LogBoost.IsPresent -or $MSYS2.IsPresent -or $Node.IsPresent -or $Python.IsPresent -or $Rust.IsPresent -or $Zimmerman.IsPresent -or $Kape.IsPresent) {
    Write-DateLog "Download common files needed in Sandboxes for installation."
    .\resources\download\basic.ps1
}

if ($VisualStudioBuildTools.IsPresent) {
    Write-DateLog "Download or update Visual Studio buildtools."
    .\resources\download\visualstudiobuildtools.ps1 | Out-Null
}

if ($all -or $Release.IsPresent) {
    Write-DateLog "Download releases from GitHub."
    .\resources\download\release.ps1
}

if ($all -or $Http.IsPresent) {
    Write-DateLog "Download files via HTTP."
    if ($HttpNoVSCodeExtensions) {
        .\resources\download\http.ps1 -NoVSCodeExtensions
    } else {
        .\resources\download\http.ps1
    }
}

if (($all -and $profileNodeEnabled) -or $Node.IsPresent) {
    Write-Output "" > .\log\node.txt
    Write-DateLog "Setup Node and install npm packages."
    .\resources\download\node.ps1 | Out-Null
}

if ($all -or $Git.IsPresent) {
    Write-DateLog "Download and update git repositories"
    .\resources\download\git.ps1
}

if (($all -and $profileMsys2Enabled) -or $MSYS2.IsPresent) {
    Write-DateLog "Download MSYS2."
    .\resources\download\msys2.ps1 | Out-Null
}

if (($all -and $profileGoEnabled) -or $GoLang.IsPresent) {
    Write-Output "" > .\log\golang.txt
    Write-DateLog "Setup GoLang and install packages."
    .\resources\download\go.ps1 | Out-Null
}

if ($all -or $Python.IsPresent) {
    Write-Output "" > .\log\python.txt
    Write-DateLog "Setup Python and install packages in virtual environments."
    .\resources\download\python.ps1 | Out-Null
}

if (($all -and $profileRustEnabled) -or $Rust.IsPresent) {
    Write-Output "" > .\log\rust.txt
    Write-DateLog "Setup Rust and install packages with cargo."
    .\resources\download\rust.ps1 | Out-Null
}

if ($all -or $Didier.IsPresent) {
    Write-DateLog "Download Didier Stevens tools."
    .\resources\download\didier.ps1
}

if ($all -or $Winget.IsPresent) {
    Write-DateLog "Download tools via winget."
    .\resources\download\winget.ps1
}

# KAPE is updated in the Zimmerman sandbox, so -Kape runs it too.
if ($all -or $Zimmerman.IsPresent -or $Kape.IsPresent) {
    Write-DateLog "Download Zimmerman tools (and update KAPE if local\kape.zip exists)."
    .\resources\download\zimmerman.ps1
}

if ($all -or $Kape.IsPresent) {
    if (Test-Path ".\local\kape.zip") {
        Write-DateLog "Create KAPE metadata."
        .\resources\download\kape.ps1
    }
}

if ($all -or $PowerShell.IsPresent) {
    Write-DateLog "Download PowerShell and modules."
    .\resources\download\powershell.ps1
}

if ($Freshclam.IsPresent) {
    Write-DateLog "Download and update ClamAV databases with freshclam."
    .\resources\download\freshclam.ps1 | Out-Null
}

if ($Enrichment.IsPresent) {
    Write-DateLog "Download enrichment data."
    .\resources\download\enrichment.ps1
}

if ($all -or $LogBoost.IsPresent) {
    if ($null -eq $DFIRWS_EXCLUDE_TOOLS -or $DFIRWS_EXCLUDE_TOOLS -notcontains "LogBoost") {
        Write-DateLog "Update Threat Intel for LogBoost."
        .\resources\download\logboost.ps1 | Out-Null
    } else {
        Write-DateLog "Skipping LogBoost TI update (excluded by profile)."
    }
}

Copy-Item "README.md" ".\downloads\" -Force | Out-Null
Copy-Item ".\resources\images\dfirws.jpg" .\downloads\ -Force | Out-Null
Copy-Item ".\setup\utils\PowerSiem.ps1" ".\mount\Tools\bin\" -Force | Out-Null

if (Test-Path ".\mount\Tools\Ghidra\") {
    foreach ($directory in (Get-ChildItem ".\mount\Tools\Ghidra\" -Directory).Name | findstr PUBLIC) {
        if (Test-Path ".\mount\Tools\Ghidra\${directory}\Ghidra\Features\Python\") {
            Copy-Item ".\downloads\capa_explorer.py" ".\mount\Tools\Ghidra\${directory}\Ghidra\Features\Python\ghidra_scripts" -Force
        } elseif (Test-Path ".\mount\Tools\Ghidra\${directory}\Ghidra\Features\Jython\") {
            Copy-Item ".\downloads\capa_explorer.py" ".\mount\Tools\Ghidra\${directory}\Ghidra\Features\Jython\ghidra_scripts" -Force
        }
    }
}

# Rebuild the menus of every source, including the build sandboxes that were
# skipped because their tools are unchanged, so all menus use the current generator.
$rebuilt = @(Update-ContextMenuFiles -Directory ".\downloads\dfirws" -ExcludedTools $DFIRWS_EXCLUDE_TOOLS)
Write-DateLog "Rebuilt the context menus of $($rebuilt.Count) sources."
Update-DesktopShortcuts

# done.txt is used to display last update in sandbox with bginfo
Write-Output "" > ".\downloads\done.txt"

# Remove temp files
if (Test-Path ".\tmp\downloads") {
    Remove-Item -Recurse -Force .\tmp\downloads\ 2>&1 | Out-Null
}
if (Test-Path ".\tmp\enrichment") {
    Remove-Item -Recurse -Force .\tmp\enrichment 2>&1 | Out-Null
}
if (Test-Path ".\tmp\mount") {
    Remove-Item -Recurse -Force .\tmp\mount\ 2>&1 | Out-Null
}
if (Test-Path ".\tmp\msys2") {
    Remove-Item -Recurse -Force .\tmp\msys2\ 2>&1 | Out-Null
}

Write-DateLog "Updating tool changelog."
. ".\resources\download\changelog.ps1"
Update-ToolChangelog

if (!(Test-Path ".\mount\golang")){
    New-Item -ItemType Directory -Force -Path ".\mount\golang" 2>&1 | Out-Null
}

if ($Verify.IsPresent -or $VerifyOnSuccess.IsPresent) {
    . .\scripts\lib\Verification.ps1
    Write-DateLog "Checking downloads and preparing verification."
    $verification = Invoke-Verification -OnlyOnSuccess:(!$Verify.IsPresent) -DownloadIssues (Get-LogIssues) `
        -ExcludedTools $DFIRWS_EXCLUDE_TOOLS -SkipFunctionalTests:$SkipFunctionalTests
}

if ($ClamScan.IsPresent -and $YaraScan.IsPresent) {
    # Run both scans in the same sandbox: YARA starts as a background job while ClamAV installs and scans.
    Write-DateLog "Run ClamAV and YARA scans in parallel in sandbox."
    .\resources\download\clamscan_yarascan.ps1 | Out-Null
    Write-DateLog "ClamAV and YARA scans done."
} elseif ($ClamScan.IsPresent) {
    Write-DateLog "Run ClamAV scan of installed tools in sandbox."
    .\resources\download\clamscan.ps1 | Out-Null
    Write-DateLog "ClamAV scan done."
} elseif ($YaraScan.IsPresent) {
    Write-DateLog "Run YARA scan of installed tools in sandbox."
    .\resources\download\yarascan.ps1 | Out-Null
    Write-DateLog "YARA scan done."
}

$sandboxLock.Dispose()

} # end if (-not $ShowErrors.IsPresent)

# Check for errors and warnings in log files
$logIssues = Get-LogIssues
$warnings = $logIssues.Warnings
$errors = $logIssues.Errors
$failed = $logIssues.Failed

# Check for security audit findings (npm audit, govulncheck, pip-audit, cargo audit)
if ( -not $ShowErrors.IsPresent) {
    $securityFindings = $null
    if ($SUPPLY_CHAIN_SECURITY_AUDIT) {
        $auditLogFiles = @(".\log\npm.txt", ".\log\golang.txt", ".\log\python.txt", ".\log\rust.txt")
        $auditFindingPatterns = @(
            "found [1-9][0-9]* vulnerabilit",      # npm audit: "found 3 vulnerabilities"
            "Vulnerability #[0-9]",                # govulncheck: "Vulnerability #1: GO-2024-..."
            "Found [1-9][0-9]* known vulnerabilit", # pip-audit: "Found 2 known vulnerabilities"
            "error\[vulnerability\]",              # cargo audit: "error[vulnerability]: ..."
            "error\[unmaintained\]",               # cargo audit: unmaintained crate advisory
            "error\[unsound\]",                    # cargo audit: unsound code advisory
            "RUSTSEC-[0-9]",                       # cargo audit advisory ID
            "GO-[0-9]{4}-[0-9]{4}",               # govulncheck advisory ID
            "GHSA-[0-9a-z]+-[0-9a-z]+-[0-9a-z]+"  # GitHub Security Advisory ID (npm/pip-audit)
        )
        # Build combined allowlist pattern from all ecosystem allowlists
        $allAllowlist = @() + $RUSTSEC_ALLOWLIST + $NPM_AUDIT_ALLOWLIST + $PIP_AUDIT_ALLOWLIST + $GO_VULN_ALLOWLIST
        $allowlistPattern = if ($allAllowlist.Count -gt 0) { $allAllowlist -join "|" } else { $null }

        $securityFindings = $auditLogFiles | Where-Object { Test-Path $_ } | ForEach-Object {
            $logFile = $_
            $auditFindingPatterns | ForEach-Object {
                Select-String -Path $logFile -Pattern $_ -ErrorAction SilentlyContinue
            }
        } | Where-Object { $_ } | Where-Object {
            -not $allowlistPattern -or $_.Line -notmatch $allowlistPattern
        } | Where-Object {
            $_.Line -notmatch "testdata/vulndb" -and
            $_.Line -notmatch "testdata/common/vulndb-v1" -and
            $_.Line -notmatch "testdata/main/vulndb-v1" -and
            $_.Line -notmatch "testdata/stdlib/vulndb-v1" -and
            $_.Line -notmatch "testdata/strip/vulndb-v1"
        }

        $securityLog = ".\log\security.txt"
        if ($securityFindings) {
            $securityFindings | ForEach-Object { "[$($_.Filename)] $($_.Line.Trim())" } | Set-Content -Path $securityLog -Encoding UTF8
            $perFile = ($securityFindings | Group-Object Filename | ForEach-Object { "$($_.Name): $($_.Count)" }) -join ", "
            Write-DateLog "SECURITY: $(@($securityFindings).Count) vulnerability audit findings ($perFile)."
            Write-DateLog "SECURITY: Details written to ${securityLog}. Consider updating affected packages."
        } elseif (Test-Path $securityLog) {
            Remove-Item -Force $securityLog
        }
    }
}

if ($warnings -or $errors -or $failed) {
    Write-DateLog "Errors or warnings were found in log files. Please check the log files for details."
    if ($ShowErrors.IsPresent) {
        if ($errors) {
            Write-DateLog "Errors:"
            $errors
        }
        if ($warnings) {
            Write-DateLog "Warnings:"
            $warnings
        }
        if ($failed) {
            Write-DateLog "Failed:"
            $failed
        }
    }
} elseif ($ShowErrors.IsPresent) {
    Write-DateLog "No errors, warnings or failures found in log files."
} elseif (-not $securityFindings) {
    Write-DateLog "Downloads and preparations done."
}

if (!$ShowErrors -and ($Verify -or $VerifyOnSuccess)) {
    if (!$verification -or $verification.Counts.Failed -or $errors -or $failed) { exit 1 }
    exit 0
}
