# Shows the progress window in a temporary build sandbox.
#
# Writes C:\Progress.ps1 (follows the log file) and a Progress.cmd link on the
# desktop to reopen it. Then it opens the progress window and tiles the
# screen: the calling install script's console on the left half and the
# progress window on the right half.
#
# Used by the scripts in setup\install that run in temporary build sandboxes,
# and by start_sandbox.ps1 in a verification run (-Verify). Never in an
# analysis sandbox that a user starts.
param(
    [Parameter(Mandatory = $true)]
    [string]$LogFile
)

# Get-Content -Wait exits at once if the log does not exist yet.
if (!(Test-Path -LiteralPath $LogFile)) {
    New-Item -ItemType File -Force -Path $LogFile | Out-Null
}

$logName = Split-Path -Leaf $LogFile
Write-Output "`$Host.UI.RawUI.WindowTitle = 'Progress: $logName'" | Out-File -FilePath "C:\Progress.ps1" -Encoding "ascii"
Write-Output "Get-Content $LogFile -Wait" | Out-File -FilePath "C:\Progress.ps1" -Encoding "ascii" -Append
Write-Output "PowerShell.exe -ExecutionPolicy Bypass -File C:\Progress.ps1" | Out-File -FilePath "$HOME\Desktop\Progress.cmd" -Encoding "ascii"

# Window placement is a convenience: never let it stop the install.
try {
    Add-Type -AssemblyName System.Windows.Forms
    if (-not ("Dfirws.ProgressWindow" -as [type])) {
        Add-Type -Namespace "Dfirws" -Name "ProgressWindow" -MemberDefinition @'
[DllImport("kernel32.dll")]
public static extern IntPtr GetConsoleWindow();
[DllImport("user32.dll")]
public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("user32.dll")]
public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
'@
    }

    $SW_RESTORE = 9
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $leftWidth = [int][math]::Floor($area.Width / 2)

    $ownWindow = [Dfirws.ProgressWindow]::GetConsoleWindow()
    if ($ownWindow -ne [IntPtr]::Zero) {
        [Dfirws.ProgressWindow]::ShowWindow($ownWindow, $SW_RESTORE) | Out-Null
        [Dfirws.ProgressWindow]::MoveWindow($ownWindow, $area.X, $area.Y, $leftWidth, $area.Height, $true) | Out-Null
    }

    $progress = Start-Process -PassThru "PowerShell.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File C:\Progress.ps1"
    $deadline = (Get-Date).AddSeconds(15)
    while ($progress.MainWindowHandle -eq [IntPtr]::Zero -and -not $progress.HasExited -and (Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 200
        $progress.Refresh()
    }
    if ($progress.MainWindowHandle -ne [IntPtr]::Zero) {
        [Dfirws.ProgressWindow]::ShowWindow($progress.MainWindowHandle, $SW_RESTORE) | Out-Null
        [Dfirws.ProgressWindow]::MoveWindow($progress.MainWindowHandle, $area.X + $leftWidth, $area.Y, $area.Width - $leftWidth, $area.Height, $true) | Out-Null
    }
} catch {
    Write-Output "Could not arrange the progress window: $_"
}
