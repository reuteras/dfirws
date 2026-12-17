# DFIRWS

# Import common functions
. "${HOME}\Documents\tools\wscommon.ps1"

# Verify that the file command is installed

try {
    Get-Item -ErrorAction Stop 'C:\Program Files\Git\usr\bin\file.exe' | Out-Null
}
catch {
    Write-SynchronizedLog "ERROR: Command file.exe isn't available. Exiting."
    exit 1
}

# Basic tools
Test-Command 7z PE32

# Run tests in $SETUP_PATH\dfirws\verify_*.ps1 if they exists
$VERIFY_SCRIPTS = Get-ChildItem -Path "${SETUP_PATH}\dfirws" -Filter "verify_*.ps1" -ErrorAction SilentlyContinue
if (!$VERIFY_SCRIPTS) { Write-SynchronizedLog "ERROR: No generated verification scripts found." }
foreach ($script in $VERIFY_SCRIPTS) {
    Set-Content C:\log\verify-progress.txt "Running $($script.Name)"
    Write-SynchronizedLog "Started verify script: $($script.Name)"
    try {
        & $script.FullName 2>&1 | ForEach-Object {
            if ($_ -is [System.Management.Automation.ErrorRecord]) { Write-SynchronizedLog "ERROR: $($script.Name) $_" }
        }
        Write-SynchronizedLog "Finished verify script: $($script.Name)"
    }
    catch {
        Write-SynchronizedLog "ERROR in verify script $($script.Name): $_"
    }
}

# Extra tools can move between versioned installation directories.
$extras = @(
    @{ Installer = 'dokany.msi'; Root = 'Dokan'; Filter = 'dokanctl.exe'; Type = 'PE32' }
    @{ Installer = 'jadx.zip'; Root = 'Jadx'; Filter = '*.jar'; Type = 'Zip archive data' }
    @{ Installer = 'corretto.msi'; Root = 'Amazon Corretto'; Filter = 'jaccessinspector.exe'; Type = 'PE32' }
)
foreach ($extra in $extras) {
    if (!(Test-Path "$SETUP_PATH\$($extra.Installer)")) { continue }
    $file = Get-ChildItem "$env:ProgramFiles\$($extra.Root)" -File -Recurse -Filter $extra.Filter -ErrorAction SilentlyContinue |
        Select-Object -Last 1
    if ($file) { Test-Command $file.FullName $extra.Type }
    else { Write-SynchronizedLog "ERROR: Missing $($extra.Filter) after installing $($extra.Installer)" }
}

# Include paths created by third-party installers outside the DFIRWS folders.
Get-ChildItem "$env:ProgramData\Microsoft\Windows\Start Menu\Programs" -Recurse |
    Where-Object { $_.FullName.Length -gt 250 } |
    ForEach-Object { Write-SynchronizedLog "ERROR: Start Menu path too long $($_.FullName)" }
