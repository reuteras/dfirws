$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

. "C:\Users\WDAGUtilityAccount\Documents\tools\wscommon.ps1"

# Run install_*.ps1 helper scripts.  Each script is launched in its own
# PowerShell subprocess via Start-Process -Wait so that a fatal error in one
# script (an installer that terminates its parent process, an `exit` call in
# a generated helper, etc.) cannot prevent the next script from running.
$INSTALL_SCRIPTS = Get-ChildItem -Path "${SETUP_PATH}\dfirws" -Filter "install_*.ps1" -ErrorAction SilentlyContinue
if (!$INSTALL_SCRIPTS) { Write-SynchronizedLog "ERROR: No generated install scripts found." }
foreach ($script in $INSTALL_SCRIPTS) {
    Set-Content C:\log\verify-progress.txt "Running $($script.Name)"
    Write-SynchronizedLog "Started install script: $($script.Name)"
    try {
        $output = Join-Path $env:TEMP "$($script.Name).out"
        # The output goes to a file, so its console window would stay empty.
        $proc = Start-Process -WindowStyle Hidden -RedirectStandardOutput $output -RedirectStandardError "$output.err" -ErrorAction Stop -Wait -PassThru "${POWERSHELL_EXE}" -ArgumentList @(
            "-NoProfile",
            "-ExecutionPolicy", "Bypass",
            "-File", "`"$($script.FullName)`""
        )
        Get-Content -LiteralPath $output | Where-Object { $_ -match '^ERROR\b' } | ForEach-Object {
            Write-SynchronizedLog "ERROR: $($script.Name) $_"
        }
        if ((Get-Item "$output.err").Length) {
            Write-SynchronizedLog "WARNING: $($script.Name) wrote to stderr. $(Get-Content "$output.err" -First 1)"
        }
        Write-SynchronizedLog "Finished install script: $($script.Name) (exit code $($proc.ExitCode))"
        if ($proc.ExitCode -ne 0) {
            Write-SynchronizedLog "ERROR: $($script.Name) exited with code $($proc.ExitCode)."
        }
    }
    catch {
        Write-SynchronizedLog "ERROR in install script $($script.Name): $_"
    }
}

Write-SynchronizedLog "Install all tools in the sandbox."
Write-OutPut "Install all tools in the sandbox."
if (Test-Path -Path C:\venv\visualstudio.txt) {
    Write-SynchronizedLog ([string](dfirws-install.ps1 -VisualStudioBuildTools))
}

Write-SynchronizedLog "Install all tools in the sandbox completed."
