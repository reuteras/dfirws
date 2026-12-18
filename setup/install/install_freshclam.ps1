$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

. "C:\Users\WDAGUtilityAccount\Documents\tools\wscommon.ps1"

# This script runs in a Windows sandbox to install node tools.
Write-DateLog "Install ClamAV and run freshclam packages" | Tee-Object -FilePath "C:\log\freshclam.txt" -Append

New-Item -ItemType Directory "${WSDFIR_TEMP}" 2>&1 | Out-Null

& "C:\Users\WDAGUtilityAccount\Documents\tools\install\progress_window.ps1" -LogFile "C:\log\freshclam.txt"

Install-ClamAV
while (-not (Test-Path -Path "C:\Program Files\ClamAV\freshclam.exe")) {
    Start-Sleep -Seconds 1
}

& certutil -generateSSTFromWU roots.sst | Tee-Object -FilePath "C:\log\freshclam.txt" -Append
& certutil -addstore -f root roots.sst | Tee-Object -FilePath "C:\log\freshclam.txt" -Append

& 'C:\Program Files\ClamAV\freshclam.exe' --quiet 2>&1 | ForEach-Object{ "$_" } | Tee-Object -FilePath "C:\log\freshclam.txt" -Append

Write-DateLog "Freshclam update done." | Tee-Object -FilePath "C:\log\freshclam.txt" -Append

if (Test-Path -Path "${TOOLS}\Debug") {
    Read-Host "Press Enter to continue"
}

Write-Output "" > "${TOOLS}\ClamAV\done"
