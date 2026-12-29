. ".\resources\download\common.ps1"

$ROOT_PATH = "${PWD}"

Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - [Verify] Starting offline sandbox"
Set-Content "$ROOT_PATH\log\verify-progress.txt" "Waiting for sandbox setup"

if (Test-Path -Path "${ROOT_PATH}\log\verify_done" ) {
    Remove-Item -Force "${ROOT_PATH}\log\verify_done" | Out-Null
}

(Get-Content ${ROOT_PATH}\resources\templates\generate_verify.wsb.template).replace('__SANDBOX__', "${ROOT_PATH}/") | Set-Content "${ROOT_PATH}\tmp\generate_verify.wsb"
Start-Process -ErrorAction Stop "${ROOT_PATH}\tmp\generate_verify.wsb"
Wait-Sandbox -WSBPath "${ROOT_PATH}\tmp\generate_verify.wsb" -WaitForPath "${ROOT_PATH}\log\verify_done" -ProgressLog "$ROOT_PATH\log\verify-progress.txt"

Write-SynchronizedLog "Verify done."
