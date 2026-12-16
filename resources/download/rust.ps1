. ".\resources\download\common.ps1"

$ROOT_PATH = "${PWD}"

Write-DateLog "Start Sandbox to install Rust based tools for dfirws." > "${ROOT_PATH}\log\rust.txt"

# Looks up the latest stable version of a crate on crates.io. Returns "" (instead of
# throwing) if the API call fails or the response doesn't have the expected shape, e.g.
# a rate-limit or error response without a "crate" field.
function Get-CratesIoVersion {
    param (
        [Parameter(Mandatory=$True)] [string]$CrateName
    )

    try {
        # crates.io's crawler policy rejects requests without a descriptive User-Agent
        # (returns 403), which curl's default UA doesn't satisfy.
        $response = curl --silent -L -A "dfirws (https://github.com/reuteras/dfirws)" "https://crates.io/api/v1/crates/$CrateName" | ConvertFrom-Json
    } catch {
        Write-SynchronizedLog "Warning: Could not fetch crates.io metadata for $CrateName."
        return ""
    }

    if ($null -eq $response) {
        Write-SynchronizedLog "Warning: crates.io returned no data for $CrateName."
        return ""
    }

    if (!$response.PSObject.Properties['crate'] -or $null -eq $response.crate) {
        Write-SynchronizedLog "Warning: crates.io response for $CrateName has no 'crate' field."
        return ""
    }

    return $response.crate.max_stable_version
}

# Requires gcc to compile
${CURRENT_VERSION_DFIR_TOOLKIT} = Get-CratesIoVersion -CrateName "dfir-toolkit"
${CURRENT_VERSION_CUTE_TUI} = Get-CratesIoVersion -CrateName "cute-tui"
${CURRENT_VERSION_USNJRNL} = Get-CratesIoVersion -CrateName "usnjrnl"
${STATUS} = $true

if (Test-Path -Path "${ROOT_PATH}\mount\Tools\cargo\.crates.toml" ) {
    ${STATUS} = (Get-Content "${ROOT_PATH}\mount\Tools\cargo\.crates.toml" | Select-String -Pattern "dfir-toolkit ${CURRENT_VERSION_DFIR_TOOLKIT}").Matches.Success
    if (${STATUS}) {
        ${STATUS} = (Get-Content "${ROOT_PATH}\mount\Tools\cargo\.crates.toml" | Select-String -Pattern "CuTE-tui ${CURRENT_VERSION_CUTE_TUI}").Matches.Success
    }
    if (${STATUS}) {
        ${STATUS} = (Get-Content "${ROOT_PATH}\mount\Tools\cargo\.crates.toml" | Select-String -Pattern "usnjrnl ${CURRENT_VERSION_USNJRNL}").Matches.Success
    }
} else {
    ${STATUS} = $false
}

# Rebuild cached menus when the sandbox tool definitions have changed.
$rustMenu = "${ROOT_PATH}\downloads\dfirws\right_click_rust.reg"
if (!(Test-Path $rustMenu) -or (Get-Item $rustMenu).LastWriteTimeUtc -lt (Get-Item "${ROOT_PATH}\setup\install\install_rust_tools.ps1").LastWriteTimeUtc) {
    ${STATUS} = $false
}

if (! ${STATUS}) {
    if (! (Test-Path -Path "${ROOT_PATH}\tmp\cargo" )) {
        New-Item -ItemType Directory -Force -Path "${ROOT_PATH}\tmp\cargo" | Out-Null
    } elseif (Test-Path -Path "${ROOT_PATH}\tmp\cargo\done" ) {
        Remove-Item "${ROOT_PATH}\tmp\cargo\done" | Out-Null
    }

    if (Test-Path -Path "${ROOT_PATH}\mount\Tools\cargo" ) {
        Remove-Item -r -Force "${ROOT_PATH}\mount\Tools\cargo" | Out-Null
    }
    New-Item -ItemType Directory -Force -Path "${ROOT_PATH}\mount\Tools\cargo" | Out-Null

    (Get-Content "${ROOT_PATH}\resources\templates\generate_rust.wsb.template").replace("__SANDBOX__", "${ROOT_PATH}\") | Set-Content "${ROOT_PATH}\tmp\generate_rust.wsb"
    Start-Process "${ROOT_PATH}\tmp\generate_rust.wsb"
    Wait-Sandbox -WSBPath "${ROOT_PATH}\tmp\generate_rust.wsb" -WaitForPath "${ROOT_PATH}\tmp\cargo\done"

    rclone.exe sync --verbose --checksum "${ROOT_PATH}\tmp\cargo" "${ROOT_PATH}\mount\Tools\cargo" >> "${ROOT_PATH}\log\rust.txt" 2>&1
    Remove-Item -Recurse -Force "${ROOT_PATH}\tmp\cargo" 2>&1 | Out-Null

    Write-DateLog "Rust tools done." >> "${ROOT_PATH}\log\rust.txt"
} else {
    Write-DateLog "Rust tools already installed and up to date." >> "${ROOT_PATH}\log\rust.txt"
}

if (Test-Path -Path "${ROOT_PATH}\log\dfirws" ) {
    Copy-Item "${ROOT_PATH}\log\dfirws\*_rust.ps1" "${ROOT_PATH}\downloads\dfirws\" -Force
    Copy-Item "${ROOT_PATH}\log\dfirws\tools_rust.json" "${ROOT_PATH}\downloads\dfirws\" -Force
    Copy-Item "${ROOT_PATH}\log\dfirws\right_click_rust.reg" "${ROOT_PATH}\downloads\dfirws\" -Force -ErrorAction SilentlyContinue
    Remove-Item "${ROOT_PATH}\downloads\dfirws\ondemand_right_click_rust_*.reg" -Force -ErrorAction SilentlyContinue
    Copy-Item "${ROOT_PATH}\log\dfirws\ondemand_right_click_rust_*.reg" "${ROOT_PATH}\downloads\dfirws\" -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force "${ROOT_PATH}\log\dfirws" 2>&1 | Out-Null
}

# Changelog metadata is written to C:\log inside the sandbox (C:\Tools is
# read-only there); move it to mount\Tools\.metadata where changelog.ps1 reads it.
if (Test-Path -Path "${ROOT_PATH}\log\.metadata\cargo" ) {
    New-Item -ItemType Directory -Force -Path "${ROOT_PATH}\mount\Tools\.metadata\cargo" | Out-Null
    Copy-Item "${ROOT_PATH}\log\.metadata\cargo\*.json" "${ROOT_PATH}\mount\Tools\.metadata\cargo\" -Force
    Remove-Item -Recurse -Force "${ROOT_PATH}\log\.metadata\cargo" 2>&1 | Out-Null
}
