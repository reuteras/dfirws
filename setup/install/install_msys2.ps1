$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

. "C:\Users\WDAGUtilityAccount\Documents\tools\wscommon.ps1"

# This script runs in a Windows sandbox to install msys2 tools.
Write-Output "Install or upgrade MSYS2."
Write-DateLog "Install or upgrade MSYS2" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"

New-Item -ItemType Directory "${WSDFIR_TEMP}" 2>&1 | ForEach-Object{ "$_" } | Out-Null

& "C:\Users\WDAGUtilityAccount\Documents\tools\install\progress_window.ps1" -LogFile "C:\log\msys2.txt"

# Update path
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
$env:CHERE_INVOKING = 'yes'
$env:MSYSTEM = 'UCRT64'

# Explicitly installed packages - also used for changelog version tracking.
$MSYS2_PACKAGES = @(
    "bc", "binutils", "cpio", "expect", "git", "openbsd-netcat",
    "mingw-w64-ucrt-x86_64-autotools", "mingw-w64-ucrt-x86_64-cmake",
    "mingw-w64-ucrt-x86_64-gcc", "mingw-w64-ucrt-x86_64-make",
    "mingw-w64-ucrt-x86_64-toolchain", "nasm", "ncurses", "ncurses-devel",
    "pv", "rsync", "tree", "zsh", "vim"
)

# Remove Russian (.ru) mirrors from the pacman mirrorlists. They are in MSYS2's default
# lists (e.g. mirror.yandex.ru) but are slow/unreliable from here and we do not want to
# depend on infrastructure in Russia. Safe to call repeatedly; the mirrorlists are
# backup-flagged in the package, so upgrades keep our edits (as .pacnew) but we rerun anyway.
function Remove-RussianMirrors {
    param([string]$Bash)
    & $Bash -lc "sed -i -E '/^[[:space:]]*Server[[:space:]]*=[[:space:]]*https?:\/\/[^\/]*\.ru([:\/]|$)/d' /etc/pacman.d/mirrorlist.*" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
}

# pacman installs nothing when one of the packages or groups does not exist. Report those
# that MSYS2 has removed or renamed, and return the rest.
function Get-AvailableMsys2Package {
    param([string]$Bash, [string[]]$Packages)
    $available = @(& $Bash -lc "pacman -Slq; pacman -Sg" 2>$null | ForEach-Object { "$_".Trim() })
    # Leave the error to pacman if the package lists could not be read.
    if ($available.Count -eq 0) { return $Packages }
    foreach ($package in $Packages) {
        if ($available -ccontains $package) {
            $package
        } else {
            Write-DateLog "WARNING: MSYS2 package $package does not exist anymore, skipping it. Update install_msys2.ps1." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
        }
    }
}

# An msys2-runtime update cannot be applied in place: pacman itself has msys-2.0.dll
# loaded, and Cygwin's move-in-use-file-aside trick does not work on the mapped C:\Tools
# folder ("Can't create '/usr/bin/msys-2.0.dll'"). The package db then says the new
# runtime is installed while the old DLL stays on disk, breaking later builds. bash.exe
# has the same problem ("Can't create '/usr/bin/bash.exe'"). When either update is
# pending, reinstall from the (nightly) installer instead.
if (Test-Path -Path "C:\Tools\msys64\usr\bin\bash.exe") {
    Remove-RussianMirrors -Bash "C:\Tools\msys64\usr\bin\bash.exe"
    & "C:\Tools\msys64\usr\bin\bash.exe" -lc 'pacman --noconfirm -Sy' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    $MSYS2_PENDING = @(& "C:\Tools\msys64\usr\bin\bash.exe" -lc 'pacman -Qqu' 2>$null)
    # A runtime update applied in place by an earlier run leaves the db ahead of the DLL on
    # disk; -Qkk detects that through the package mtree checksums. The modification time
    # always differs after the copy to C:\Tools, so it says nothing about the content.
    $MSYS2_RUNTIME_BROKEN = [bool](& "C:\Tools\msys64\usr\bin\bash.exe" -lc 'pacman -Qkk msys2-runtime' 2>&1 | ForEach-Object{ "$_" } | Select-String -Pattern "msys-2\.0\.dll(?! \(Modification time mismatch\))" -Quiet)
    if (($MSYS2_PENDING -contains "msys2-runtime") -or ($MSYS2_PENDING -contains "bash") -or $MSYS2_RUNTIME_BROKEN) {
        Write-DateLog "msys2-runtime or bash update pending, or runtime mismatch, reinstalling MSYS2." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
        Write-Output "msys2-runtime or bash update pending, reinstalling MSYS2."
        & "C:\Tools\msys64\usr\bin\bash.exe" -lc 'gpgconf --kill all' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
        Get-Process | Where-Object { try { $_.MainModule.FileName -like "C:\Tools\msys64\*" } catch { $false } } | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 3
        Get-ChildItem -Path "C:\Tools\msys64" -Force | Remove-Item -Recurse -Force 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    }
}

if (Test-Path -Path "C:\Tools\msys64\usr\bin\bash.exe") {
    Write-DateLog "MSYS2 already installed, updating." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Write-Output "MSYS2 already installed, updating."
    & "C:\Tools\msys64\usr\bin\bash.exe" -lc 'pacman --noconfirm -Syuu' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    # Add packages that are new in the list or missing after a failed installation.
    $MSYS2_AVAILABLE = @(Get-AvailableMsys2Package -Bash "C:\Tools\msys64\usr\bin\bash.exe" -Packages $MSYS2_PACKAGES)
    & "C:\Tools\msys64\usr\bin\bash.exe" -lc "pacman --noconfirm -S --needed --quiet $($MSYS2_AVAILABLE -join ' ')" 2>&1 |
        ForEach-Object{ "$_" } | Where-Object { $_ -notmatch "is up to date -- skipping" } >> "C:\log\msys2.txt"
    Save-Msys2Metadata -Packages $MSYS2_PACKAGES 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Write-DateLog "MSYS2 update done." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Write-Output "MSYS2 update done."
} else {
    Write-DateLog "MSYS2 installation." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Write-Output "MSYS2 installation."
    # Install and run the first updates on the sandbox's local disk. The nightly installer
    # can ship an older msys2-runtime than the repo, and that update only works where the
    # in-use msys-2.0.dll can be moved aside, which is not possible on the mapped C:\Tools.
    $MSYS2_LOCAL = "${WSDFIR_TEMP}\msys64"
    $MSYS2_BASH = "${MSYS2_LOCAL}\usr\bin\bash.exe"
    if (Test-Path -Path $MSYS2_LOCAL) {
        Remove-Item -Recurse -Force $MSYS2_LOCAL 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    }
    & "${SETUP_PATH}\msys2.exe" -y "-o${WSDFIR_TEMP}" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    & $MSYS2_BASH -lc ' ' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Remove-RussianMirrors -Bash $MSYS2_BASH
    & $MSYS2_BASH -lc 'rm -rf /etc/pacman.d/gnupg/' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    & $MSYS2_BASH -lc 'pacman-key --init' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    & $MSYS2_BASH -lc 'pacman-key --populate msys2' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    & $MSYS2_BASH -lc 'pacman-key --populate' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    & $MSYS2_BASH -lc 'pacman-key --populate' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    # pacman-key starts gpg-agent which holds msys-gcrypt-20.dll open; kill it before
    # pacman upgrade so libgcrypt can be replaced (otherwise GPGME breaks for all later runs).
    & $MSYS2_BASH -lc 'gpgconf --kill all' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Get-Process | Where-Object { try { $_.MainModule.FileName -like "${MSYS2_LOCAL}\*" } catch { $false } } | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    & $MSYS2_BASH -lc 'pacman --noconfirm -Syuu' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    & $MSYS2_BASH -lc 'gpgconf --kill all' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Get-Process | Where-Object { try { $_.MainModule.FileName -like "${MSYS2_LOCAL}\*" } catch { $false } } | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    Remove-RussianMirrors -Bash $MSYS2_BASH
    & $MSYS2_BASH -lc 'pacman --noconfirm -Syuu' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    $MSYS2_AVAILABLE = @(Get-AvailableMsys2Package -Bash $MSYS2_BASH -Packages $MSYS2_PACKAGES)
    & $MSYS2_BASH -lc "pacman --noconfirm -Syu $($MSYS2_AVAILABLE -join ' ')" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    & $MSYS2_BASH -lc 'gpgconf --kill all' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Get-Process | Where-Object { try { $_.MainModule.FileName -like "${MSYS2_LOCAL}\*" } catch { $false } } | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    Write-DateLog "Copy MSYS2 to C:\Tools\msys64." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    # /NJS drops the summary table, whose "FAILED" column header trips the log scan;
    # failures are reported from the exit code below.
    robocopy $MSYS2_LOCAL "C:\Tools\msys64" /MIR /R:2 /W:1 /NFL /NDL /NP /NJH /NJS 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    if ($LASTEXITCODE -ge 8) {
        Write-DateLog "ERROR: Copying MSYS2 to C:\Tools\msys64 failed (robocopy exit code ${LASTEXITCODE})." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    }
    Remove-Item -Recurse -Force $MSYS2_LOCAL 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Save-Msys2Metadata -Packages $MSYS2_PACKAGES 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Write-DateLog "MSYS2 installation done." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Write-Output "MSYS2 installation done."
}

#
# pycdc - Python bytecode decompiler (pycdc) and disassembler (pycdas).
# Upstream publishes no binaries, so it is built here with the MSYS2 UCRT64
# toolchain and linked statically so it runs without the msys64 DLLs on PATH.
# Built from git, so the changelog version is the short commit hash.
#
Write-DateLog "Build pycdc." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
Write-Output "Build pycdc."
$BASH = "C:\Tools\msys64\usr\bin\bash.exe"
$PYCDC_SRC = "${WSDFIR_TEMP}\pycdc"
if (Test-Path -Path $PYCDC_SRC) {
    Remove-Item -Recurse -Force $PYCDC_SRC 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
}
& $BASH -lc 'git clone --depth 1 https://github.com/zrax/pycdc.git /c/tmp/pycdc' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
# The cmake configure/build step is written to a script file and run with `bash file.sh`
# rather than inlined into `bash -lc '...'`. A -G "MinGW Makefiles" value containing a
# space, passed as a single quoted argument through PowerShell's native-command line
# reconstruction into bash.exe's own argv parsing, is exactly the kind of value that can
# get split across that boundary (observed as cmake seeing just "MinGW" as -G); a script
# file removes that boundary entirely since bash reads the command text straight from disk.
$PYCDC_BUILD_SCRIPT = "${WSDFIR_TEMP}\build-pycdc.sh"
$pycdcBuildScript = @'
set -e
cd /c/tmp/pycdc
# CMAKE_SH=CMAKE_SH-NOTFOUND lets the MinGW generator run from an MSYS shell that has sh.exe on PATH.
cmake -S . -B build -G "MinGW Makefiles" -DCMAKE_SH=CMAKE_SH-NOTFOUND -DCMAKE_BUILD_TYPE=Release -DCMAKE_EXE_LINKER_FLAGS="-static"
cmake --build build --config Release
'@
[System.IO.File]::WriteAllText($PYCDC_BUILD_SCRIPT, ($pycdcBuildScript -replace "`r`n", "`n"), [System.Text.UTF8Encoding]::new($false))
& $BASH -lc 'bash /c/tmp/build-pycdc.sh' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"

if ((Test-Path -Path "${PYCDC_SRC}\build\pycdc.exe") -and (Test-Path -Path "${PYCDC_SRC}\build\pycdas.exe")) {
    New-Item -ItemType Directory -Force -Path "C:\Tools\bin" | Out-Null
    Copy-Item "${PYCDC_SRC}\build\pycdc.exe" "C:\Tools\bin\pycdc.exe" -Force
    Copy-Item "${PYCDC_SRC}\build\pycdas.exe" "C:\Tools\bin\pycdas.exe" -Force
    $PYCDC_COMMIT = (& $BASH -lc 'git -C /c/tmp/pycdc rev-parse --short HEAD' 2>$null | Out-String).Trim()
    if ($PYCDC_COMMIT) {
        $metadataDir = "C:\Tools\.metadata\msys2"
        if (!(Test-Path $metadataDir)) {
            New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
        }
        $metadata = [ordered]@{
            Name      = "pycdc"
            Version   = $PYCDC_COMMIT
            Source    = "msys2"
            FetchedAt = (Get-Date).ToString("s")
        }
        Set-Content -Path "$metadataDir\pycdc.json" -Value ($metadata | ConvertTo-Json -Depth 2)
    }
    Write-DateLog "pycdc build done (commit ${PYCDC_COMMIT})." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Write-Output "pycdc build done."
} else {
    Write-DateLog "ERROR: pycdc build failed, pycdc.exe/pycdas.exe not found." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\msys2.txt"
    Write-Output "ERROR: pycdc build failed."
}

if (Test-Path -Path "${TOOLS}\Debug") {
    Read-Host "Press Enter to continue"
}

Write-Output "" > "C:\Tools\msys64\done"
