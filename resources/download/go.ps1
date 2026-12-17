. ".\resources\download\common.ps1"

${ROOT_PATH} = "${PWD}"

Write-DateLog "Start Sandbox to install GoLang based tools for dfirws." > "${ROOT_PATH}\log\golang.txt"

$STATUS = $false

$LATEST_PROTODUMP_VERSION = (curl -s https://api.github.com/repos/arkadiyt/protodump/commits | ConvertFrom-Json)[0].commit.url.Split("commits/")[1].Substring(0,12)

if (Test-Path -Path "${ROOT_PATH}\mount\golang\pkg\mod\github.com\arkadiyt\*" ) {
    $STATUS = (Get-ChildItem "${ROOT_PATH}\mount\golang\pkg\mod\github.com\arkadiyt\*" | Select-String -Pattern "${LATEST_PROTODUMP_VERSION}").Matches.Success
}

# Rebuild cached menus when the sandbox tool definitions have changed.
$goMenu = "${ROOT_PATH}\downloads\dfirws\right_click_go.reg"
if (!(Test-Path $goMenu) -or (Get-Item $goMenu).LastWriteTimeUtc -lt (Get-Item "${ROOT_PATH}\setup\install\install_golang_tools.ps1").LastWriteTimeUtc) {
    $STATUS = $false
}

if (! ${STATUS}) {
    Write-DateLog "Install and update GoLang tools in Sandbox." >> "${ROOT_PATH}\log\golang.txt"
    if (! (Test-Path -Path "${ROOT_PATH}\tmp\golang" )) {
        New-Item -ItemType Directory -Force -Path "${ROOT_PATH}\tmp\golang" | Out-Null
    } elseif (Test-Path -Path "${ROOT_PATH}\tmp\golang\done" ) {
        Remove-Item "${ROOT_PATH}\tmp\golang\done" | Out-Null
    }

    if (Test-Path -Path "${ROOT_PATH}\mount\golang" ) {
        Remove-Item -r -Force "${ROOT_PATH}\mount\golang" | Out-Null
    }

    New-Item -ItemType Directory -Force -Path "${ROOT_PATH}\mount\golang" | Out-Null

    (Get-Content "${ROOT_PATH}\resources\templates\generate_golang.wsb.template").replace("__SANDBOX__", "${ROOT_PATH}\") | Set-Content "${ROOT_PATH}\tmp\generate_golang.wsb"
    Start-Process "${ROOT_PATH}\tmp\generate_golang.wsb"
    Wait-Sandbox -WSBPath "${ROOT_PATH}\tmp\generate_golang.wsb" -WaitForPath "${ROOT_PATH}\tmp\golang\done"

    rclone.exe sync --verbose --checksum "${ROOT_PATH}\tmp\golang" "${ROOT_PATH}\mount\golang" >> "${ROOT_PATH}\log\golang.txt" 2>&1
    Remove-Item -Recurse -Force "${ROOT_PATH}\tmp\golang" 2>&1 | Out-Null

    Write-DateLog "GoLang tools done." >> "${ROOT_PATH}\log\golang.txt"
} else {
    Write-DateLog "GoLang tools already installed and up to date." >> "${ROOT_PATH}\log\golang.txt"
}

if (Test-Path -Path "${ROOT_PATH}\log\dfirws" ) {
    Copy-Item "${ROOT_PATH}\log\dfirws\*_go.ps1" "${ROOT_PATH}\downloads\dfirws\" -Force
    Copy-Item "${ROOT_PATH}\log\dfirws\tools_go.json" "${ROOT_PATH}\downloads\dfirws\" -Force
    Copy-Item "${ROOT_PATH}\log\dfirws\right_click_go.reg" "${ROOT_PATH}\downloads\dfirws\" -Force -ErrorAction SilentlyContinue
    Remove-Item "${ROOT_PATH}\downloads\dfirws\ondemand_right_click_go_*.reg" -Force -ErrorAction SilentlyContinue
    Copy-Item "${ROOT_PATH}\log\dfirws\ondemand_right_click_go_*.reg" "${ROOT_PATH}\downloads\dfirws\" -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force "${ROOT_PATH}\log\dfirws" 2>&1 | Out-Null
}

# Changelog metadata is written to C:\log inside the sandbox (C:\Tools is
# read-only there); move it to mount\Tools\.metadata where changelog.ps1 reads it.
if (Test-Path -Path "${ROOT_PATH}\log\.metadata\go" ) {
    New-Item -ItemType Directory -Force -Path "${ROOT_PATH}\mount\Tools\.metadata\go" | Out-Null
    Copy-Item "${ROOT_PATH}\log\.metadata\go\*.json" "${ROOT_PATH}\mount\Tools\.metadata\go\" -Force
    Remove-Item -Recurse -Force "${ROOT_PATH}\log\.metadata\go" 2>&1 | Out-Null
}