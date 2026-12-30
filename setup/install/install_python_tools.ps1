# Set default encoding to UTF8
# GHIDRA_INSTALL_DIR is referenced in commented-out code below
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param()

$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

Write-Output "Start installation of Python in Sandbox."

. "C:\Users\WDAGUtilityAccount\Documents\tools\wscommon.ps1"
. "C:\Users\WDAGUtilityAccount\Documents\tools\shared.ps1"

$TOOL_DEFINITIONS = @()
$PYTHON_DEFAULT = "3.11"

# Python interpreters available for uv tool installs, keyed by version. uv tool
# venvs reference the interpreter by absolute path, so every version listed here
# must also be installed by start_sandbox.ps1 in the final (offline) sandbox.
# To move a tool to a newer Python: pass -PythonVersion $PYTHON_UPGRADED to Install-UvTool
# and set PythonVersion in its TOOL_DEFINITIONS entry to the same value.
$PYTHON_INTERPRETERS = @{
    "3.11" = "C:\Program Files\Python311\python.exe"
    "3.13" = "C:\Program Files\Python313\python.exe"
}

# Installs a package with "uv tool install" on the requested Python version,
# logs the result and records changelog metadata.
#   -Package  requirement spec passed to uv (name, name[extra]@ver, git+https URL)
#   -Name     package name for metadata when -Package is not a plain name
#   -With     extra requirements (uv --with), comma separated
function Install-UvTool {
    param (
        [Parameter(Mandatory=$True)] [string]$Package,
        [Parameter(Mandatory=$False)] [string]$PythonVersion = $PYTHON_DEFAULT,
        [Parameter(Mandatory=$False)] [string]$With = "",
        [Parameter(Mandatory=$False)] [string]$Name = ""
    )

    $label = if ($Name) { $Name } else { $Package }
    $python = $PYTHON_INTERPRETERS[$PythonVersion]
    if (-not $python -or -not (Test-Path $python)) {
        Write-DateLog "ERROR: Python $PythonVersion is not installed, skipping $label." 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
        return
    }

    $uvArgs = @("tool", "install", "--python", $python)
    if ($With) {
        $uvArgs += @("--with", $With)
    }
    $uvArgs += $Package

    if (Invoke-UvWithRetry -Label $label -UvArgs $uvArgs) {
        Write-DateLog "Installed $label via uv tool install (Python $PythonVersion)." 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
        Save-UvToolMetadata -Package $label 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
    }
}

# Runs uv with the given arguments, logging to python.txt, and retries on failure.
# Usage: Invoke-UvWithRetry -Label default -UvArgs @("pip", "install", "-U", "pkg")
# Windows AV/indexer scanners transiently lock freshly-extracted wheel files, which uv reports as
# "os error 32, The process cannot access the file because it is being used by another process"
# or, when moving a download into the cache (C:\venv\cache is a mapped host folder), as
# "failed to rename file ... Access is denied. (os error 5)". Both go away on a retry.
# Returns $true on success.
function Invoke-UvWithRetry {
    param (
        [Parameter(Mandatory=$True)] [string]$Label,
        [Parameter(Mandatory=$True)] [string[]]$UvArgs
    )

    $maxAttempts = 3
    $exitCode = 0
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        uv @uvArgs 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
        $exitCode = $LASTEXITCODE
        if ($exitCode -eq 0) {
            return $true
        }
        if ($attempt -lt $maxAttempts) {
            Write-DateLog "WARNING: uv $($uvArgs[0..1] -join ' ') failed for $label (attempt $attempt/$maxAttempts, exit $exitCode), retrying." 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
            Start-Sleep -Seconds 5
        }
    }
    Write-DateLog "ERROR: uv $($uvArgs[0..1] -join ' ') failed for $label after $maxAttempts attempts (exit $exitCode)." 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
    return $false
}

# Version for tools that have moved past $PYTHON_DEFAULT. Profiles that exclude python3.13
# keep these tools on $PYTHON_DEFAULT.
$PYTHON_UPGRADED = if (Test-ToolIncludedSandbox -ToolName "python3.13") { "3.13" } else { $PYTHON_DEFAULT }

$GHIDRA_INSTALL_DIR = ""
if (Test-Path "${TOOLS}\ghidra\") {
    $GHIDRA_INSTALL_DIR = (Get-ChildItem "${TOOLS}\ghidra\").FullName | findstr.exe PUBLIC | Select-Object -Last 1
}

$env:UV_TOOL_BIN_DIR = "C:\venv\bin"
$env:UV_TOOL_DIR = "C:\venv\uv"
$env:UV_INSTALL_DIR = "C:\venv\pkg"
$env:UV_PYTHON_INSTALL_DIR = "C:\venv\python"
$env:UV_CACHE_DIR = "C:\venv\cache"
$env:UV_LINK_MODE = "copy"
$env:UV_CONCURRENT_INSTALLS = "1"

foreach ($dir in @($env:UV_TOOL_BIN_DIR, $env:UV_TOOL_DIR, $env:UV_INSTALL_DIR, $env:UV_CACHE_DIR)) {
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
}

$env:Path = [System.Environment]::GetEnvironmentVariable("Path","User")+ ";" + [System.Environment]::GetEnvironmentVariable("Path", "Machine")

Add-ToUserPath "${env:ProgramFiles}\Git\bin" | Out-Null
Add-ToUserPath "${env:ProgramFiles}\Git\cmd" | Out-Null
Add-ToUserPath "${TOOLS}\bin" | Out-Null
Add-ToUserPath "C:\venv\bin" | Out-Null

if (! (Test-Path "${WSDFIR_TEMP}")) {
    New-Item -ItemType Directory -Force -Path "${WSDFIR_TEMP}" | Out-Null
}

& "C:\Users\WDAGUtilityAccount\Documents\tools\install\progress_window.ps1" -LogFile "C:\log\python.txt"

# Ugly fix
reg add "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\CI\Policy" /v VerifiedAndReputablePolicyState /t REG_DWORD /d 0 /f
"`n" | CiTool.exe -r

# Install Visual C++ Redistributable 16 and 17
Start-Process -Wait "${SETUP_PATH}\vcredist_18_x64.exe" -ArgumentList "/passive /norestart"
Write-DateLog "Visual C++ Redistributable installed" | Tee-Object -FilePath "${WSDFIR_TEMP}\start_sandbox.log" -Append

Write-DateLog "Install Git." >> "C:\log\python.txt"
Install-Git | Out-Null
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","User") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "Machine")
git config --global --add safe.directory '*' 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"

Write-DateLog "Install Python in Sandbox." >> "C:\log\python.txt"
if (Test-ToolIncludedSandbox -ToolName "python3.13") {
    Start-Process "${SETUP_PATH}\python3.13.exe" -Wait -ArgumentList "/quiet InstallAllUsers=1 PrependPath=0 Include_test=0"
}
Start-Process "${SETUP_PATH}\python3.exe" -Wait -ArgumentList "/quiet InstallAllUsers=1 PrependPath=1 Include_test=0"
$iniPath = "$env:LOCALAPPDATA\py.ini"
Write-Output "[defaults]" > $iniPath
Write-Output "python=3.11" >> $iniPath
cp $iniPath "C:\Windows\py.ini" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
py -0 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
Get-Job | Receive-Job 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"

#
# Install Python packages
#
Write-DateLog "Install Python packages in sandbox." >> "C:\log\python.txt"
Install-UvTool -Package "git+https://github.com/msuhanov/dfir_ntfs.git" -Name "dfir_ntfs" -PythonVersion $PYTHON_UPGRADED
Install-UvTool -Package "regipy[rust]>=4.0.0" -With "click, libfwsi-python, mcp, python-evtx, tabulate, zipp" -Name "regipy"
Install-UvTool -Package "peepdf-3" -With "pyreadline3, stpyv8"
# shodan imports pkg_resources, which setuptools 81 and later may not have.
Install-UvTool -Package "shodan" -With "setuptools<81"
Install-UvTool -Package "visidata" -With "openpyxl, xlrd"
Install-UvTool -Package "zensical"
# marimo runs notebooks in its own tool venv (no kernel like Jupyter), so list the DFIR libraries notebooks should import.
# "marimo edit --sandbox" needs the network (uv resolves PEP 723 deps), so it does not work in the offline sandbox.
Install-UvTool -Package "marimo[recommended]" -With "pandas, matplotlib, networkx, openpyxl, pefile, lief, yara-python, dissect, evtx, python-registry, olefile" -Name "marimo" -PythonVersion $PYTHON_UPGRADED
Install-UvTool -Package "git+https://github.com/Hexastrike/PyrsistenceSniper.git" -Name "PyrsistenceSniper"

if (Test-ToolIncludedSandbox -ToolName "binary-refinery") {
    Install-UvTool -Package "binary-refinery[extended]@0.9.26" -Name "binary-refinery"
}

foreach ($package in `
    "apkid", `
    "chepy", `
    "csvkit", `
    "deep_translator", `
    "extract-msg>=0.48.4", `
    "frida-tools", `
    "ghidrecomp", `
    "ghidriff", `
    "grip", `
    "jupyterlab", `
    "LnkParse3", `
    "magika", `
    "maldump", `
    "malwarebazaar[cli]", `
    "markitdown[all]", `
    "mkyara", `
    "msoffcrypto-tool", `
    "mvt", `
    "mwcp", `
    "numpy", `
    "oletools[full]", `
    "pcode2code", `
    "pdfalyzer", `
    "protodeep", `
    "pynvim", `
    "stego-lsb", `
    "sqlit-tui[all]", `
    "unpy2exe", `
    "XLMMacroDeobfuscator" ) {
        Install-UvTool -Package $package
}

foreach ($package in `
    "autoit-ripper", `
    "cart", `
    "docx2txt", `
    "flatten_json", `
    "hachoir", `
    "jsbeautifier", `
    "litecli", `
    "minidump", `
    "name-that-hash", `
    "netaddr", `
    "pip", `
    "ptpython", `
    "pwncat", `
    "pyinstxtractor-ng", `
    "pyOneNote", `
    "pypng", `
    "rexi", `
    "scapy", `
    "time-decode", `
    "toolong", `
    "xlrd", `
    "XlsxWriter" ) {
        Install-UvTool -Package $package -PythonVersion $PYTHON_UPGRADED
}

# speakeasy-emulator requires setuptools (pkg_resources); use python -m venv + pip to ensure it is available
# uv pip install does not reliably expose pkg_resources even when setuptools is installed
& "C:\Program Files\Python311\python.exe" -m venv "C:\venv\speakeasy" 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
& "C:\venv\speakeasy\Scripts\pip.exe" install setuptools speakeasy-emulator 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
Copy-Item "C:\venv\speakeasy\Scripts\speakeasy.exe" "C:\venv\bin\speakeasy.exe" -Force 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
Save-VenvPackageMetadata -Venv "speakeasy" -Python "C:\venv\speakeasy\Scripts\python.exe" 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
Write-DateLog "Installed speakeasy-emulator in dedicated venv." 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"

# Download IOCs for mvt
 mvt-ios download-iocs 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
 New-Item -ItemType Directory -Force -Path "C:\venv\iocs" | Out-Null
 Copy-Item "C:\Users\WDAGUtilityAccount\AppData\Local\mvt" "C:\venv\iocs" -Recurse -Force 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"

# Profile-conditional Python packages
if (Test-ToolIncludedSandbox -ToolName "jpterm") {
    Install-UvTool -Package "jpterm"
}

# Tools that need a newer Python than $PYTHON_DEFAULT. filterforge requires >= 3.12.
if ((Test-ToolIncludedSandbox -ToolName "python3.13") -and (Test-ToolIncludedSandbox -ToolName "filterforge")) {
    Install-UvTool -Package "git+https://github.com/cloudflare/filterforge.git" -Name "filterforge" -PythonVersion "3.13"
}

Write-DateLog "Install extra scripts in Tools\bin." >> "C:\log\python.txt"
Set-Location "C:\Tools\bin"
Get-RawGitHubFile -OutFile "machofile.py" -Url "https://raw.githubusercontent.com/pstirparo/machofile/main/machofile.py"
Get-RawGitHubFile -OutFile "msidump.py" -Url "https://raw.githubusercontent.com/mgeeky/msidump/main/msidump.py"
Get-RawGitHubFile -OutFile "shellconv.py" -Url "https://raw.githubusercontent.com/hasherezade/shellconv/master/shellconv.py"
Get-RawGitHubFile -OutFile "smtpsmug.py" -Url "https://raw.githubusercontent.com/hannob/smtpsmug/main/smtpsmug"
Get-RawGitHubFile -OutFile "SQLiteWalker.py" -Url "https://raw.githubusercontent.com/stark4n6/SQLiteWalker/main/SQLiteWalker.py"
Get-RawGitHubFile -OutFile "CanaryTokenScanner.py" -Url "https://raw.githubusercontent.com/0xNslabs/CanaryTokenScanner/main/CanaryTokenScanner.py"
Get-RawGitHubFile -OutFile "sigs.py" -Url "https://raw.githubusercontent.com/clausing/scripts/master/sigs.py"
Get-RawGitHubFile -OutFile "defender-dump.py" -Url "https://raw.githubusercontent.com/AlexJ4n6/Defender-Quarantine-Dump/refs/heads/main/defender-dump.py"

# Copy executables to bin folder
Copy-Item "C:\venv\uv\chepy\Scripts\pyjwt.exe" "C:\venv\bin\pyjwt.exe" -Force 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"

# Copy scripts to bin folder
if (Test-Path "C:\git\bmc-tools\bmc-tools.py") {
    Copy-Item "C:\git\bmc-tools\bmc-tools.py" "C:\Tools\bin\bmc-tools.py"
}

if (Test-Path "C:\git\dotnetfile\tools\dotnetfile_dump.py") {
    Copy-Item "C:\git\dotnetfile\tools\dotnetfile_dump.py" "C:\Tools\bin\dotnetfile_dump.py"
}

foreach ($iShutdown in @("iShutdown_detect.py", "iShutdown_parse.py", "iShutdown_stats.py")) {
    if (Test-Path "C:\git\iShutdown\$iShutdown") {
        Copy-Item "C:\git\iShutdown\$iShutdown" "C:\Tools\bin\$iShutdown"
    }
}

#
# venv default
#
# Include all needed by Didier's tools, https://github.com/DidierStevens/DidierStevensSuite/blob/master/requirements.txt
Write-DateLog "Install packages in venv default in sandbox." >> "C:\log\python.txt"
uv venv --python "C:\Program Files\Python311\python.exe" "C:\venv\default" >> "C:\log\python.txt"
C:\venv\default\Scripts\Activate.ps1 >> "C:\log\python.txt"
Set-Location "C:\venv\default"
$null = Invoke-UvWithRetry -Label "default" -UvArgs @(
    "pip", "install", "-U",
    "acquire",
    "aiodns",
    "aiohttp[speedups]",
    "Aspose.Email-for-Python-via-Net",
    "BeautifulSoup4",
    "bitstruct",
    "cabarchive",
    "capstone",
    "colorama",
    "compressed_rtf",
    "dissect",
    "dissect.target[yara]",
    "dnslib",
    "dotnetfile",
    "dpkt",
    "elasticsearch",
    "evtx",
    "flatten_json",
    "flow.record",
    "graphviz",
    "geoip2",
    "flare-capa[ghidra]",
    "javaobj-py3",
    "keystone-engine",
    "lief",
    "matplotlib",
    "memprocfs",
    "minidump",
    "msoffcrypto-tool",
    "msticpy",
    "neo4j",
    "neo4j-driver",
    "netaddr",
    "networkx",
    "numpy",
    "olefile",
    "oletools",
    "openpyxl",
    "orjson",
    "pandas",
    "paramiko",
    "pathlab",
    "pefile",
    "pfp",
    "ppdeep",
    "prettytable",
    "pyasn1",
    "pycares",
    "pycryptodome",
    "pydivert",
    "pyghidra",
    "pypdf",
    "pypdf2",
    "pyshark",
    "PySocks",
    "python-dateutil",
    "python-docx",
    "python-dotenv",
    "python-magic-bin",
    "python-registry",
    "pytz",
    "pyvis",
    "pywin32",
    "pyzipper",
    "requests",
    "rzpipe",
    "setuptools",
    "sigma-cli",
        "pysigma-backend-elasticsearch",
        "pySigma-backend-loki",
        "pysigma-backend-splunk",
        "pysigma-backend-sqlite",
        "pysigma-pipeline-sysmon",
        "pysigma-pipeline-windows",
    "simplejson",
    "six",
    "termcolor",
    "textsearch",
    "tomlkit",
    "tqdm",
    "treelib",
    "unicorn",
    "XlsxWriter",
    "xxhash",
    "yara-python",
    "yara-x",
    "win_inet_pton"
)

Save-VenvPackageMetadata -Venv "default" -Python "C:\venv\default\Scripts\python.exe" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"

# pySigma downloads MITRE ATT&CK data the first time "sigma check" validates tags and caches
# it in ~\.cache\pysigma. The analysis sandbox is offline, so fill the cache here and let
# start_sandbox.ps1 copy it to the user profile. Download with curl.exe: Python checks the
# certificate against the Windows store, where a new sandbox lacks the root until Windows
# fetches it, which Schannel (curl.exe) does and Python does not.
$attackJson = "${WSDFIR_TEMP}\enterprise-attack.json"
C:\Windows\System32\curl.exe -L --silent --show-error --fail -o "${attackJson}" "https://github.com/mitre-attack/attack-stix-data/raw/refs/heads/master/enterprise-attack/enterprise-attack.json" 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
$attackLoaded = $false
if ($LASTEXITCODE -eq 0 -and (Test-Path "${attackJson}")) {
    C:\venv\default\Scripts\python.exe -c "import sys; from sigma.data import mitre_attack; mitre_attack.set_url(sys.argv[1]); print('pySigma MITRE ATT&CK data version', mitre_attack.mitre_attack_version)" "${attackJson}" 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
    $attackLoaded = $LASTEXITCODE -eq 0
    Remove-Item "${attackJson}" -Force -ErrorAction SilentlyContinue
} else {
    Write-DateLog "ERROR: Failed to download MITRE ATT&CK data for pySigma." >> "C:\log\python.txt"
}
if ($attackLoaded -and (Test-Path "C:\Users\WDAGUtilityAccount\.cache\pysigma")) {
    New-Item -ItemType Directory -Force -Path "C:\venv\iocs" | Out-Null
    Copy-Item "C:\Users\WDAGUtilityAccount\.cache\pysigma" "C:\venv\iocs" -Recurse -Force 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
}

#
# venv white-phoenix
#
if (Test-ToolIncludedSandbox -ToolName "White-Phoenix") {
    Write-DateLog "Install packages in venv white-phoenix in sandbox (needs specific versions of packages)." >> "C:\log\python.txt"
    C:\Windows\System32\curl.exe -L --silent -o "${WSDFIR_TEMP}\white-phoenix.txt" "https://raw.githubusercontent.com/cyberark/White-Phoenix/main/requirements.txt" 2>&1 >> "C:\log\python.txt"
    uv venv --python "C:\Program Files\Python311\python.exe" "C:\venv\white-phoenix" >> "C:\log\python.txt"
    C:\venv\white-phoenix\Scripts\Activate.ps1 >> "C:\log\python.txt"
    Set-Location "C:\venv\white-phoenix"
    $null = Invoke-UvWithRetry -Label "white-phoenix" -UvArgs @("pip", "install", "-r", "${WSDFIR_TEMP}\white-phoenix.txt")
    Save-VenvPackageMetadata -Venv "white-phoenix" -Python "C:\venv\white-phoenix\Scripts\python.exe" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    deactivate
    Write-DateLog "Python venv white-phoenix done." >> "C:\log\python.txt"
}

### venv for Kanvas
if (Test-ToolIncludedSandbox -ToolName "Kanvas") {
    Write-DateLog "Install packages in venv kanvas in sandbox (needs specific versions of packages)." >> "C:\log\python.txt"
    git clone https://github.com/WithSecureLabs/Kanvas.git C:\venv\Kanvas 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    Set-Location "C:\venv\Kanvas"
    uv venv --python "C:\Program Files\Python311\python.exe" "C:\venv\Kanvas\.venv" >> "C:\log\python.txt"
    C:\venv\Kanvas\.venv\Scripts\Activate.ps1 >> "C:\log\python.txt"
    $null = Invoke-UvWithRetry -Label "Kanvas" -UvArgs @("pip", "install", "-r", ".\requirements.txt")
    C:\Users\WDAGUtilityAccount\Documents\tools\utils\kanvas_update.ps1 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    Save-VenvPackageMetadata -Venv "Kanvas" -Python "C:\venv\Kanvas\.venv\Scripts\python.exe" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    deactivate
    Write-DateLog "Python venv kanvas done." >> "C:\log\python.txt"
}

#
# venv dfir-unfurl
#
Write-DateLog "Install packages in venv dfir-unfurl in sandbox (needs specific versions of packages)." >> "C:\log\python.txt"
uv venv --python "C:\Program Files\Python311\python.exe" "C:\venv\dfir-unfurl" >> "C:\log\python.txt"
C:\venv\dfir-unfurl\Scripts\Activate.ps1 >> "C:\log\python.txt"
Set-Location "C:\venv\dfir-unfurl"
$null = Invoke-UvWithRetry -Label "dfir-unfurl" -UvArgs @(
    "pip", "install", "-U",
    "dfir-unfurl[ui]",
    "hexdump",
    "maclookup",
    "tomlkit"
)
Save-VenvPackageMetadata -Venv "dfir-unfurl" -Python "C:\venv\dfir-unfurl\Scripts\python.exe" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"

# Download each file and update the base.html content with the local path
$baseHtmlPath = "C:\venv\dfir-unfurl\Lib\site-packages\unfurl\templates\base.html"
$baseHtmlContent = Get-Content $baseHtmlPath -Raw
$urls = [regex]::Matches($baseHtmlContent, 'https://cdnjs.cloudflare.com[^"]+')
foreach ($url in $urls) {
    $fileName = $url.Value.Split("/")[-1]
    $staticPath = "C:\venv\dfir-unfurl\Lib\site-packages\unfurl\static\$fileName"
    Write-DateLog "Downloading $url.Value to $staticPath." >> "C:\log\python.txt"
    Invoke-WebRequest -Uri $url.Value -OutFile $staticPath
    $baseHtmlContent = $baseHtmlContent.Replace($url.Value, "/static/$fileName")
}
Set-Content -Path $baseHtmlPath -Value $baseHtmlContent
deactivate
Set-Content "C:\venv\dfir-unfurl\Scripts\python.exe C:\venv\dfir-unfurl\Scripts\unfurl_app.py" -Encoding Ascii -Path "C:\venv\default\Scripts\unfurl_app.ps1"
Set-Content "C:\venv\dfir-unfurl\Scripts\python.exe C:\venv\dfir-unfurl\Scripts\unfurl_cli.py `$args" -Encoding Ascii -Path "C:\venv\default\Scripts\unfurl_cli.ps1"
Write-DateLog "Python venv dfir-unfurl done." >> "C:\log\python.txt"

#
# venv pe2pic
#
Write-DateLog "Install packages in venv pe2pic in sandbox (needs specific versions of packages)." >> "C:\log\python.txt"
Set-Location "C:\tmp"
Get-RawGitHubFile -OutFile "pe2pic.py" -Url "https://raw.githubusercontent.com/hasherezade/pe2pic/master/pe2pic.py" 2>&1 >> "C:\log\python.txt"
C:\Windows\System32\curl.exe -L --silent -o "pe2pic_requirements.txt" "https://raw.githubusercontent.com/hasherezade/pe2pic/master/requirements.txt" 2>&1 >> "C:\log\python.txt"
uv venv --python "C:\Program Files\Python311\python.exe" "C:\venv\pe2pic"
C:\venv\pe2pic\Scripts\Activate.ps1 >> "C:\log\python.txt"
$null = Invoke-UvWithRetry -Label "pe2pic" -UvArgs @("pip", "install", "-r", "C:\tmp\pe2pic_requirements.txt")
Save-VenvPackageMetadata -Venv "pe2pic" -Python "C:\venv\pe2pic\Scripts\python.exe" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
Copy-Item "C:\tmp\pe2pic.py" "C:\venv\pe2pic\Scripts\pe2pic.py" -Force 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
deactivate
Set-Content "C:\venv\pe2pic\Scripts\python.exe C:\venv\pe2pic\Scripts\pe2pic.py `$args" -Encoding Ascii -Path C:\venv\default\Scripts\pe2pic.ps1
Write-DateLog "Python venv pe2pic done." >> "C:\log\python.txt"

#
# venv evt2sigma
#
if (Test-ToolIncludedSandbox -ToolName "evt2sigma") {
    Write-DateLog "Install packages in venv evt2sigma in sandbox (needs specific versions of packages)." >> "C:\log\python.txt"
    Set-Location "C:\tmp"
    Get-RawGitHubFile -OutFile "evt2sigma.py" -Url "https://raw.githubusercontent.com/Neo23x0/evt2sigma/master/evt2sigma.py" 2>&1 >> "C:\log\python.txt"
    C:\Windows\System32\curl.exe -L --silent -o "evt2sigma_requirements.txt" "https://raw.githubusercontent.com/Neo23x0/evt2sigma/master/requirements.txt" 2>&1 >> "C:\log\python.txt"
    uv venv --python $PYTHON_INTERPRETERS[$PYTHON_UPGRADED] "C:\venv\evt2sigma"
    C:\venv\evt2sigma\Scripts\Activate.ps1 >> "C:\log\python.txt"
    $null = Invoke-UvWithRetry -Label "evt2sigma" -UvArgs @("pip", "install", "-r", "C:\tmp\evt2sigma_requirements.txt")
    Save-VenvPackageMetadata -Venv "evt2sigma" -Python "C:\venv\evt2sigma\Scripts\python.exe" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    Copy-Item "C:\tmp\evt2sigma.py" "C:\venv\evt2sigma\Scripts\evt2sigma.py"
    Set-Content "C:\venv\evt2sigma\Scripts\python.exe C:\venv\evt2sigma\Scripts\evt2sigma.py `$args" -Encoding Ascii -Path "C:\venv\default\Scripts\evt2sigma.ps1"
    deactivate
    Write-DateLog "Python venv evt2sigma done." >> "C:\log\python.txt"
}


#
# venv scare
#
Write-DateLog "Install packages in venv scare in sandbox (needs specific versions of packages)." >> "C:\log\python.txt"
uv venv --python $PYTHON_INTERPRETERS[$PYTHON_UPGRADED] "C:\venv\scare"
Copy-Item -Recurse "C:\git\scare" "C:\venv\scare"
Set-Location "C:\venv\scare\scare"
C:\venv\scare\Scripts\Activate.ps1 >> "C:\log\python.txt"
$null = Invoke-UvWithRetry -Label "scare" -UvArgs @("pip", "install", "ptpython", "pyreadline3")
$null = Invoke-UvWithRetry -Label "scare" -UvArgs @("pip", "install", "-r", ".\requirements.txt")
Save-VenvPackageMetadata -Venv "scare" -Python "C:\venv\scare\Scripts\python.exe" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
(Get-Content .\scarelib.py -raw) -replace "print\(splash\)","splash = 'Simple Configurable Asm REPL && Emulator'`n    print(splash)" | Set-Content -Path ".\scarelib2.py" -Encoding ascii
Copy-Item scarelib2.py scarelib.py
Remove-Item scarelib2.py
Copy-Item C:\venv\scare\scare\*.py "C:\venv\scare\Scripts"
deactivate
Set-Content "cd C:\venv\scare\scare && C:\venv\scare\Scripts\ptpython.exe -- C:\venv\scare\scare\scare.py `$args" -Encoding Ascii -Path "C:\venv\default\Scripts\scare.ps1"
Write-DateLog "Python venv scare done." >> "C:\log\python.txt"


#
# Prepare APT-Hunter independently of the default forensic Python environment.
if ((Test-ToolIncludedSandbox -ToolName "APT-Hunter") -and (Test-Path "C:\git\APT-Hunter\requirements.txt")) {
    uv venv --python $PYTHON_INTERPRETERS[$PYTHON_UPGRADED] "C:\venv\apt-hunter" >> "C:\log\python.txt"
    $null = Invoke-UvWithRetry -Label "APT-Hunter" -UvArgs @(
        "pip", "install", "--python", "C:\venv\apt-hunter\Scripts\python.exe", "-r", "C:\git\APT-Hunter\requirements.txt"
    )
    Save-VenvPackageMetadata -Venv "apt-hunter" -Python "C:\venv\apt-hunter\Scripts\python.exe" 2>&1 >> "C:\log\python.txt"
}

# venv eventhawk - EVTX analysis with ATT&CK mapping, IOC extraction and a Qt GUI.
# Cloned by git.ps1; the repository has no package, so it runs from the checkout.
#
if ((Test-ToolIncludedSandbox -ToolName "EventHawk") -and (Test-Path "C:\git\EventHawk\requirements.txt")) {
    Write-DateLog "Install packages in venv eventhawk in sandbox." >> "C:\log\python.txt"
    uv venv --python "C:\Program Files\Python311\python.exe" "C:\venv\eventhawk" >> "C:\log\python.txt"
    C:\venv\eventhawk\Scripts\Activate.ps1 >> "C:\log\python.txt"
    Copy-Item -Recurse "C:\git\EventHawk" "C:\venv\eventhawk" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    Set-Location "C:\venv\eventhawk\EventHawk"
    $null = Invoke-UvWithRetry -Label "eventhawk" -UvArgs @("pip", "install", "-r", ".\requirements.txt")
    Save-VenvPackageMetadata -Venv "eventhawk" -Python "C:\venv\eventhawk\Scripts\python.exe" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    deactivate
    Set-Content "C:\venv\eventhawk\Scripts\python.exe C:\venv\eventhawk\EventHawk\evtx_tool.py `$args" -Encoding Ascii -Path "C:\venv\bin\eventhawk.ps1"
    Write-DateLog "Python venv eventhawk done." >> "C:\log\python.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "EventHawk"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\EventHawk (Windows EVTX analysis - ATT&CK mapping, IOC extraction, profiles, diff and Qt GUI).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command eventhawk.ps1 --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\eventhawk\Scripts\python.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".evtx")
    ContextMenuSkipReason = "Needs a choice of profile or filter."
    Tags = @("event-log", "log-analysis", "threat-hunting", "mitre-attack", "ioc")
    Notes = "EventHawk parses Windows EVTX logs at speed, maps events to MITRE ATT&CK techniques, extracts IOCs and exports to JSON, CSV, XML, HTML, PDF, STIX 2.1, OpenIOC and YARA. Analysis profiles focus on themes such as logon activity, and the Sentinel module builds a baseline from known-good logs and flags anomalies with Sigma rules. Includes a Qt GUI."
    Tips = "Run it through eventhawk.ps1 so the dedicated virtual environment is used. Start with 'eventhawk.ps1 profiles' to list the built-in analysis profiles, then 'parse' a folder of EVTX files with --profile and --output. Use --juggernaut for very large collections (DuckDB backed). Hayabusa integration is optional and picks up the hayabusa binary already in dfirws."
    Usage = "eventhawk.ps1 parse <evtx folder> --profile <profile> --output results.json"
    SampleCommands = @(
        "eventhawk.ps1 profiles",
        "eventhawk.ps1 parse C:\Users\WDAGUtilityAccount\Desktop\readwrite\evtx --profile `"Logon/Logoff Activity`" --output results.json",
        "eventhawk.ps1 gui"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/Mihir-Choudhary/EventHawk"
    Vendor = "Mihir-Choudhary"
    License = "Apache License 2.0"
    LicenseUrl = "https://github.com/Mihir-Choudhary/EventHawk/blob/main/LICENSE"
}

#
# Venvs that needs Visual Studio Build Tools
#

$NeedVSBuildTools = $false

if (((Test-Path "${TOOLS}\VSLayout\vs_BuildTools.exe") -and ($NeedVSBuildTools -eq $true)))  {
    Write-Output "" >> "${WSDFIR_TEMP}\visualstudio.txt"

    # Install Visual Studio Build Tools
    Write-DateLog "Start installation of Visual Studio Build Tools." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    # https://learn.microsoft.com/en-us/visualstudio/install/workload-component-id-vs-build-tools?view=vs-2019
    # https://learn.microsoft.com/en-us/visualstudio/install/use-command-line-parameters-to-install-visual-studio?view=vs-2019
    # https://wiki.python.org/moin/WindowsCompilers
    if (Test-Path "${TOOLS}\VSLayout\vs_BuildTools.exe") {
        Start-Process -Wait "C:\Tools\VSLayout\vs_BuildTools.exe" -ArgumentList "--passive --norestart --force --installWhileDownloading --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --add Microsoft.VisualStudio.Component.VC.Tools.x86.x64 --add Microsoft.VisualStudio.Component.Windows10SDK.19041 --add Microsoft.VisualStudio.Component.TestTools.BuildTools --add Microsoft.VisualStudio.Component.VC.CMake.Project --add Microsoft.VisualStudio.Component.VC.CLI.Support --installPath C:\BuildTools"
    } else {
        Start-Process -Wait "${SETUP_PATH}\vs_BuildTools.exe" -ArgumentList "--passive --norestart --force --installWhileDownloading --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --add Microsoft.VisualStudio.Component.VC.Tools.x86.x64 --add Microsoft.VisualStudio.Component.Windows10SDK.19041 --add Microsoft.VisualStudio.Component.TestTools.BuildTools --add Microsoft.VisualStudio.Component.VC.CMake.Project --add Microsoft.VisualStudio.Component.VC.CLI.Support --installPath C:\BuildTools"
    }

    ## Set environment variables for Visual Studio Build Tools
    $env:DISTUTILS_USE_SDK=1
    $env:MSSdk=1
    $env:LIB = "C:\BuildTools\VC\Tools\MSVC\14.29.30133\lib\x64;C:\Program Files (x86)\Windows Kits\10\Lib\10.0.19041.0\um\x64;C:\Program Files (x86)\Windows Kits\10\Lib\10.0.19041.0\ucrt\x64;C:\Program Files (x86)\Windows Kits\10\Lib\10.0.19041.0\shared\x64;" + $env:LIB
    $env:INCLUDE = "C:\BuildTools\VC\Tools\MSVC\14.29.30133\include" + ";C:\Program Files (x86)\Windows Kits\10\Include\10.0.19041.0\ucrt;C:\Program Files (x86)\Windows Kits\10\Include\10.0.19041.0\shared;C:\Program Files (x86)\Windows Kits\10\Include\10.0.19041.0\um;C:\Program Files (x86)\Windows Kits\10\Include\10.0.19041.0" + $env:INCLUDE
    C:\BuildTools\VC\Auxiliary\Build\vcvarsall.bat amd64 >> "C:\log\python.txt"
    $env:Path = "C:\Users\WDAGUtilityAccount\.local\bin" + ";" + [System.Environment]::GetEnvironmentVariable("Path","User") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";C:\BuildTools\VC\Tools\MSVC\14.29.30133\bin\Hostx64\x64;C:\Program Files (x86)\Windows Kits\10\bin\10.0.19041.0\x64"

    # Install Java for jep
    #Write-DateLog "Start installation of Corretto Java." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    #Start-Process -Wait msiexec -ArgumentList "/i ${SETUP_PATH}\corretto.msi /qn /norestart"
    #Get-Job | Receive-Job 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    #$env:JAVA_HOME="C:\Program Files\Amazon Corretto\"+(Get-ChildItem 'C:\Program Files\Amazon Corretto\').Name

    #Write-DateLog "Install Python packages in sandbox needing Visual Studio Build Tools." >> "C:\log\python.txt"
    #uv venv --python "C:\Program Files\Python311\python.exe" "C:\venv\jep" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    #C:\venv\jep\Scripts\Activate.ps1 >> "C:\log\python.txt"

    # Build Ghidrathon for Gidhra
    #Write-DateLog "Build Ghidrathon for Ghidra." >> "C:\log\python.txt"
    #Copy-Item -Force -Recurse "${TOOLS}\ghidrathon" "${WSDFIR_TEMP}"
    #Set-Location "${WSDFIR_TEMP}\ghidrathon"
    #Get-Content requirements.txt >> "C:\log\python.txt"
    #uv pip install "jep==4.2.0" NumPy flare-capa 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    #uv pip install -r requirements.txt 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    #python "ghidrathon_configure.py" "${GHIDRA_INSTALL_DIR}" --debug 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    #if (! (Test-Path "${TOOLS}\ghidra_extensions")) {
    #    New-Item -ItemType Directory -Force -Path "${TOOLS}\ghidra_extensions" | Out-Null
    #}
    #Copy-Item ${WSDFIR_TEMP}\ghidrathon\*.zip "${TOOLS}\ghidra_extensions\" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\python.txt"
    #deactivate
    #Write-DateLog "Python venv jep done." >> "C:\log\python.txt"
}
# End venvs needing Visual Studio Build Tools

$TOOL_DEFINITIONS += @{
    Name = "speakeasy"
    Category = "Malware Analysis"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\speakeasy (Windows malware emulation framework).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command speakeasy -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "speakeasy.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".sys", ".bin")
    ContextMenu = @(
        foreach ($extension in @(".exe", ".dll", ".sys")) {
            @{
                Extension = $extension
                Group     = "Code and behavior"
                Name      = "speakeasy (emulate, report to readwrite)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\speakeasy.exe -t $args[0] -o speakeasy-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).json')
            }
        }
    )
    Tags = @("malware-analysis", "emulation", "reverse-engineering", "windows")
    Notes = "Windows malware emulation framework that executes binaries, drivers, and shellcode in a modeled Windows runtime without a full VM. Produces structured JSON reports."
    Tips = "Docs are available in C:\git\speakeasy\docs, and the source code is in C:\git\speakeasy."
    Usage = "speakeasy -t sample.exe -o report.json"
    SampleCommands = @(
        "speakeasy -t sample.exe -o report.json"
    )
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://github.com/mandiant/speakeasy"
    Vendor = "Mandiant"
    License = "MIT License"
    LicenseUrl = "https://github.com/etdub/speakeasy/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "PyrsistenceSniper"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\PyrsistenceSniper.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pyrsistencesniper -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\pyrsistencesniper.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("malware-analysis", "forensics", "ioc", "data-extraction", "enrichment")
    Notes = "Point it at a KAPE dump, a Velociraptor collection, or a mounted disk image and get offline Windows persistence detection in seconds. No live system access, no admin privileges, no PowerShell. Runs on Windows, Linux, and macOS because investigators don't always get to pick their workstation."
    Tips = "Point it at a KAPE or Velociraptor collection or a mounted image and review the persistence techniques it reports (run keys, services, scheduled tasks, WMI subscriptions and more). Output can be written as CSV or JSON for the timeline."
    Usage = "pyrsistencesniper -h"
    SampleCommands = @(
        "pyrsistencesniper --list-checks"
        "pyrsistencesniper E:\ --format csv --output persistence.csv"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/Hexastrike/PyrsistenceSniper"
    Vendor = "Hexastrike"
    License = "MIT License"
    LicenseUrl = "https://github.com/Hexastrike/PyrsistenceSniper/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "White-Phoenix (venv)"
    Category = "IR"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\IR\White-Phoenix.py (recovers content from files encrypted by Ransomware using intermittent encryption).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command venv.ps1 -whitephoenix ; White-Phoenix.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\white-phoenix\Scripts\python.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".encrypted", ".locked", ".enc")
    ContextMenu = @(
        # White-Phoenix empties the folder temp in the current folder, so start it in a new one.
        foreach ($extension in @(".encrypted", ".locked", ".enc")) {
            @{
                Extension = $extension
                Name      = "White-Phoenix (recover content to readwrite)"
                Command   = (New-ExplorerCommand 'Set-Location (New-Item -ItemType Directory -Path white-phoenix-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop) && C:\venv\white-phoenix\Scripts\python.exe C:\git\White-Phoenix\White-Phoenix.py -f $args[0] -o .')
            }
        }
    )
    Tags = @("ransomware", "encryption", "decryption", "forensics", "data-recovery")
    Notes = "White-Phoenix is a tool that recovers content from files encrypted by Ransomware using intermittent encryption. It is designed to help incident responders and forensic analysts to retrieve data from encrypted files when the decryption key is not available."
    Tips = "Works on files hit by intermittent encryption (BlackCat, Play, Qilin and similar). It deletes everything in a folder named temp in the current folder, so start it in an empty one. Supports PDF, Office and zip based formats; recovery is partial so triage the most valuable files first. Excluded from the Basic profile."
    Usage = "venv.ps1 -whitephoenix ; White-Phoenix.py -f <encrypted file> -o <output dir>"
    SampleCommands = @(
        "venv.ps1 -whitephoenix; White-Phoenix.py -f document.docx.encrypted -o output"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/cyberark/White-Phoenix"
    Vendor = "CyberArk"
    License = "Apache License 2.0"
    LicenseUrl = "https://github.com/cyberark/White-Phoenix/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "msidump"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\msidump.py (a tool that analyzes malicious MSI installation packages, extracts files, streams, binary data and incorporates YARA scanner).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command msidump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\msidump.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".msi")
    ContextMenu = @(
        @{
            Extension = ".msi"
            Name      = "msidump.py"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\msidump.py $args[0]')
        }
    )
    Tags = @("ioc", "data-extraction", "enrichment", "parsing", "forensics")
    Notes = "MSI Dump - a tool that analyzes malicious MSI installation packages, extracts files, streams, binary data and incorporates YARA scanner."
    Tips = "Lists tables, custom actions and embedded binaries of an MSI and flags suspicious ones; -y runs YARA on the extracted streams. lessmsi is the GUI alternative for benign packages."
    Usage = "msidump.py <file.msi> -e <extract dir>"
    SampleCommands = @(
        "msidump.py sample.msi"
        "msidump.py sample.msi -x all -O output"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/mgeeky/msidump"
    Vendor = "mgeeky"
    License = "No license stated"
    LicenseUrl = "https://github.com/mgeeky/msidump"
}

$TOOL_DEFINITIONS += @{
    Name = "machofile"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\machofile.py (parse Mach-O binaries).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command machofile.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\machofile.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".macho", ".dylib")
    ContextMenu = @(
        @{
            Extension = ".macho"
            Name      = "machofile.py -a"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\machofile.py -a -f $args[0]')
        }
        @{
            Extension = ".dylib"
            Name      = "machofile.py -a"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\machofile.py -a -f $args[0]')
        }
    )
    Tags = @("macos", "binary-analysis", "reverse-engineering")
    Notes = "machofile is a pure Python module to parse Mach-O binaries, with a CLI for headers, load commands, segments, dylibs, symbols, signatures and similarity hashes."
    Tips = "Use -a for everything or pick sections such as -d (dylibs), -i (imports) and -e (exports). -j gives JSON output for scripting."
    Usage = "machofile.py -a -f <file>"
    SampleCommands = @(
        "machofile.py -a -f sample.macho"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/pstirparo/machofile"
    Vendor = "pstirparo"
    License = "MIT"
    LicenseUrl = "https://github.com/pstirparo/machofile/blob/main/LICENSE"
}


$TOOL_DEFINITIONS += @{
    Name = "dfir_ntfs"
    Category = "Files and apps\Disk"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\ntfs_parser.py (Extract information from NTFS metadata files, volumes, and shadow copies).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ntfs_parser.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Disk\fat_parser.py (Extract information from FAT files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command fat_parser.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\ntfs_parser.py"
            Expect = "Python"
        }
        @{
            Type = "command"
            Name = "C:\venv\bin\fat_parser.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".mft", ".dd", ".raw", ".img")
    ContextMenu = @(
        @{
            Extension = ".mft"
            Name      = "dfir_ntfs (MFT to CSV)"
            Command   = (New-ExplorerCommand 'C:\venv\bin\ntfs_parser.py --mft $args[0] mft-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).csv')
        }
    )
    Tags = @("ntfs", "filesystem", "forensics", "disk-forensics")
    Notes = "An NTFS/FAT parser for digital forensics & incident response."
    Tips = "Parses NTFS (MFT, USN journal, LogFile) and FAT structures including deleted entries and can decrypt BitLocker volumes with a key. fat_parser.py handles FAT12/16/32 images."
    Usage = "ntfs_parser.py --mft <MFT file> out.csv"
    SampleCommands = @(
        "ntfs_parser.py --mft MFT mft.csv"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/msuhanov/dfir_ntfs"
    Vendor = "msuhanov"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/msuhanov/dfir_ntfs/blob/master/License"
}

$TOOL_DEFINITIONS += @{
    Name = "binary-refinery"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\binary-refinery.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command binref -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\binref.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".bin")
    ContextMenuSkipReason = "Collection of separate utilities requiring a choice of operation."
    Tags = @("malware-analysis", "deobfuscation", "data-extraction", "scripting")
    Notes = "The Binary Refinery is a collection of Python scripts that implement transformations of binary data such as compression and encryption. We will often refer to it simply by refinery, which is also the name of the corresponding package."
    Tips = "A pipeline of small units (binref -h lists them): carve, xor, aes, zl, pemeta, vstack, xtzip and hundreds more. Every unit has --help; chain them with pipes like CyberChef on the command line. Excluded from the Basic profile."
    Usage = "emit sample.bin | xor 0x41 | dump out.bin"
    SampleCommands = @(
        "emit sample.bin | xor 0x41 | dump out.bin"
        "emit sample.bin | xtp url"
        "binref -h"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/binref/refinery/"
    Vendor = "binref"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/binref/refinery/blob/master/LICENSE.md"
}

$TOOL_DEFINITIONS += @{
    Name = "regipy"
    Category = "OS\Windows\Registry"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Registry\regipy-diff.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command regipy-diff.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Windows\Registry\regipy-dump.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command regipy-dump.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\uv\regipy\Scripts\evtx_dump.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".reg", ".dat", ".hiv", ".hve")
    ContextMenu = @(
        foreach ($extension in @(".dat", ".hiv", ".hve")) {
            @{
                Extension = $extension
                Name      = "regipy (hive plugins to JSON)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\regipy-plugins-run.exe $args[0] -o hive-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).json')
            }
        }
    )
    Tags = @("registry", "windows", "forensics")
    Notes = "Regipy is a python library for parsing offline registry hives."
    Tips = "Parses offline registry hives. regipy-plugins-run executes all plugins (run keys, services, user assist, shellbags and more), regipy-dump exports a hive, regipy-diff compares two hives, and --transaction-logs applies dirty LOG files first."
    Usage = "regipy-plugins-run <hive> -o out.json"
    SampleCommands = @(
        "regipy-parse-header SYSTEM"
        "regipy-plugins-run SYSTEM -o system.json"
        "regipy-dump SYSTEM -o system.jsonl"
        "regipy-diff NTUSER-1.DAT NTUSER-2.DAT -o diff.csv"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/mkorman90/regipy/"
    Vendor = "mkorman90"
    License = "MIT"
    LicenseUrl = "https://github.com/mkorman90/regipy/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "peepdf-3"
    Category = "Files and apps\PDF"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PDF\peepdf-3 (peepdf - peepdf-3 is a Python 3 tool to explore PDF files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command peepdf -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\peepdf.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pdf")
    ContextMenu = @(
        @{
            Extension = ".pdf"
            Name      = "peepdf"
            Command   = (New-ExplorerCommand 'C:\venv\bin\peepdf.exe $args[0]')
        }
        @{
            Extension = ".pdf"
            Name      = "peepdf -i"
            Command   = (New-ExplorerCommand 'C:\venv\bin\peepdf.exe -i $args[0]')
        }
    )
    Tags = @("pdf", "malware-analysis", "javascript")
    Notes = "A Python 3 tool to explore, analyse, and disassemble PDF files"
    Tips = "Interactive PDF analysis of objects, streams, JavaScript and suspicious elements. Use -f to force parsing of broken files and -x for XML output; pdfalyzer and pdf-parser.py are the alternatives."
    Usage = "peepdf -i <file.pdf>"
    SampleCommands = @(
        "peepdf document.pdf"
        "peepdf -i document.pdf"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/digitalsleuth/peepdf-3"
    Vendor = "digitalsleuth"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/digitalsleuth/peepdf-3/blob/main/COPYING"
}

$TOOL_DEFINITIONS += @{
    Name = "zensical"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".md", ".toml")
    ContextMenuSkipReason = "Builds documentation from a configured project."
    Tags = @("documentation", "markdown")
    Notes = "Project documentation with Markdown."
    Tips = "Static site generator used for the dfirws documentation. Run it in a project folder containing zensical.toml."
    Usage = "zensical build"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/zensical/zensical"
    Vendor = "zensical"
    License = "MIT"
    LicenseUrl = "https://github.com/zensical/zensical/blob/master/LICENSE.md"
}

$TOOL_DEFINITIONS += @{
    Name = "apkid"
    Category = "OS\Android"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\OS\Android\apkid (Android Application Identifier for packers, protectors, obfuscators and oddities).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command apkid -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\apkid.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".apk", ".dex")
    ContextMenu = @(
        foreach ($extension in @(".apk", ".dex")) {
            @{
                Extension = $extension
                Name      = "APKiD (identify application)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\apkid.exe $args[0]')
            }
        }
    )
    Tags = @("android", "packer-detection", "malware-analysis")
    Notes = "APKiD identifies the compiler, packer, protector and obfuscator used to build an Android APK or DEX file - PEiD for Android."
    Tips = "Run apkid before decompiling with jadx or apktool to know which packer or obfuscator you are dealing with. Use -r to scan recursively and -j for JSON output."
    Usage = "apkid sample.apk"
    SampleCommands = @(
        "apkid sample.apk",
        "apkid -j sample.apk",
        "apkid -r C:\Users\WDAGUtilityAccount\Desktop\readwrite\apks"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/rednaga/APKiD"
    Vendor = "RedNaga"
    License = "GNU General Public License v3.0"
    LicenseUrl = "https://github.com/rednaga/APKiD/blob/master/LICENSE.COMMERCIAL"
}

$TOOL_DEFINITIONS += @{
    Name = "autoit-ripper"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\autoit-ripper.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command autoit-ripper -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\autoit-ripper.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe")
    ContextMenu = @(
        foreach ($extension in @(".exe")) {
            @{
                Extension = $extension
                Group     = "Extract"
                Name      = "autoit-ripper (AutoIt script to readwrite)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\autoit-ripper.exe $args[0] (New-Item -ItemType Directory -Path autoit-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName')
            }
        }
    )
    Tags = @("malware-analysis", "scripting", "deobfuscation")
    Notes = "Extract AutoIt scripts embedded in PE binaries."
    Tips = "Extracts the AutoIt script and bundled resources from compiled AutoIt executables. The script is written as a .au3 text file which can then be read or deobfuscated."
    Usage = "autoit-ripper <compiled.exe> <output dir>"
    SampleCommands = @(
        "autoit-ripper sample.exe output"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/nazywam/AutoIt-Ripper"
    Vendor = "nazywam"
    License = "MIT"
    LicenseUrl = "https://github.com/nazywam/AutoIt-Ripper/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "cart"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\cart.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".cart")
    ContextMenu = @(
        # CaRT saves a relative output name in the folder of the input file.
        foreach ($extension in @(".cart")) {
            @{
                Extension = $extension
                Name      = "CaRT (unpack to readwrite)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\cart.exe $args[0] -o $PWD\uncart-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).bin')
            }
        }
        foreach ($extension in @(".cart")) {
            @{
                Extension = $extension
                Name      = "CaRT (show metadata)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\cart.exe -s $args[0]')
            }
        }
    )
    Tags = @("malware-analysis", "cli")
    Notes = "Compressed and RC4 Transport (CaRT) Neutering format. This is a file format that is used to neuter malware files for distribution in the malware analyst community."
    Tips = "Neuters malware for safe transport by RC4 encrypting and compressing it with metadata. Decode with -d before analysis; -s shows the metadata header."
    Usage = "cart <file> (creates file.cart, or unpacks a .cart file)"
    SampleCommands = @(
        "cart sample.exe"
        "cart sample.exe.cart -o sample.exe"
        "cart -s sample.exe.cart"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/CybercentreCanada/cart"
    Vendor = "CybercentreCanada"
    License = "MIT"
    LicenseUrl = "https://github.com/CybercentreCanada/cart/blob/master/LICENSE.md"
}

$TOOL_DEFINITIONS += @{
    Name = "chepy"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\chepy.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command chepy -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\chepy.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".bin", ".txt", ".hex")
    ContextMenuSkipReason = "Needs a choice of operations."
    Tags = @("data-processing", "encoding", "decoding", "deobfuscation", "hashing")
    Notes = "Chepy is a python library with a handy cli that is aimed to mirror some of the capabilities of CyberChef. A reasonable amount of effort was put behind Chepy to make it compatible to the various functionalities that CyberChef offers, all in a pure Pythonic manner."
    Tips = "CyberChef operations from the command line and Python. Start 'chepy' without arguments for the interactive shell with tab completion; useful for scripting decode chains on many files."
    Usage = "chepy <file or text> (opens an interactive prompt)"
    SampleCommands = @(
        "chepy sample.txt"
        "chepy `"aGVsbG8=`""
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/securisec/chepy"
    Vendor = "securisec"
    License = "GPL"
    LicenseUrl = "https://github.com/securisec/chepy/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "csvkit"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\csvkit (tools for working with csv files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command csv --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\csvclean.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\venv\bin\csvcut.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".csv")
    ContextMenu = @(
        @{
            Extension = ".csv"
            Name      = "csvcut (list columns)"
            Command   = (New-ExplorerCommand 'C:\venv\bin\csvcut.exe -n $args[0]')
        }
        @{
            Extension = ".csv"
            Name      = "csvstat (column statistics)"
            Command   = (New-ExplorerCommand 'C:\venv\bin\csvstat.exe $args[0]')
        }
    )
    Tags = @("csv", "data-processing", "cli")
    Notes = "A suite of command-line tools for working with CSV, the king of tabular file formats."
    Tips = "csvcut, csvgrep, csvsort, csvstat, csvsql (SQL on CSV), in2csv (Excel and JSON to CSV) and csvjson. Use -e for encoding problems and -t for tab separated input."
    Usage = "csvcut -c 1,3 file.csv | csvlook"
    SampleCommands = @(
        "csvcut -n file.csv"
        "csvcut -c 1,3 file.csv | csvlook"
        "csvgrep -c 1 -m text file.csv"
        "csvstat file.csv"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/wireservice/csvkit"
    Vendor = "wireservice"
    License = "MIT"
    LicenseUrl = "https://github.com/wireservice/csvkit/blob/master/COPYING"
}

$TOOL_DEFINITIONS += @{
    Name = "deep_translator"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\deep-translator.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("data-processing", "library")
    Notes = "A flexible free and unlimited python tool to translate between different languages in a simple way using multiple translators"
    Tips = "Translates text via online services, so it needs the network sandbox. Useful for ransom notes and foreign language artifacts."
    Usage = "deep-translator -trans google -src auto -tgt en -txt '<text>'"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("online")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/nidhaloff/deep_translator"
    Vendor = "nidhaloff"
    License = "MIT"
    LicenseUrl = "https://github.com/nidhaloff/deep-translator/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "docx2txt"
    Category = "Files and apps\Office"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\docx2txt.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".docx")
    ContextMenuSkipReason = "Text extraction is already available through MarkItDown."
    Tags = @("office", "data-extraction")
    Notes = "A pure python-based utility to extract text and images from docx files."
    Tips = "Dumps the text of a DOCX without opening it in Word. Extract embedded images with -i <dir>."
    Usage = "docx2txt <file.docx> [output.txt]"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/ankushshah89/python-docx2txt"
    Vendor = "ankushshah89"
    License = "MIT"
    LicenseUrl = "https://github.com/ankushshah89/python-docx2txt/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "extract-msg"
    Category = "Files and apps\Email"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\extract_msg.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command extract_msg -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\extract_msg.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".msg")
    ContextMenu = @(
        @{
            Extension = ".msg"
            Name      = "extract_msg.exe (to readwrite)"
            Command   = (New-ExplorerCommand 'C:\venv\bin\extract_msg.exe $args[0]')
        }
        @{
            Extension = ".msg"
            Name      = "extract_msg.exe --dump-stdout"
            Command   = (New-ExplorerCommand 'C:\venv\bin\extract_msg.exe --dump-stdout $args[0]')
        }
    )
    Tags = @("email", "data-extraction")
    Notes = "Extracts emails and attachments saved in Microsoft Outlook's .msg files"
    Tips = "Extracts body, headers and attachments from Outlook MSG files into a folder. Use --json for machine readable output, --raw to keep original encodings and --out-name to set the folder."
    Usage = "extract_msg <file.msg>"
    SampleCommands = @(
        "extract_msg mail.msg"
        "extract_msg --json mail.msg"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/TeamMsgExtractor/msg-extractor"
    Vendor = "TeamMsgExtractor"
    License = "GPL"
    LicenseUrl = "https://github.com/TeamMsgExtractor/msg-extractor/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "filterforge"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\filterforge (ff - solve BPF filters and craft matching packets).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ff --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\ff.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenuSkipReason = "Requires a filter expression as input."
    Tags = @("network-analysis", "network", "pcap")
    Notes = "filterforge from Cloudflare solves BPF filters with the z3 SMT solver and crafts packets that match (or do not match) a given filter expression."
    Tips = "The command is ff. Useful for validating capture and firewall filters and generating test packets for them. Requires Python 3.13 and is skipped when python3.13 is excluded by the profile."
    Usage = "ff --help"
    SampleCommands = @(
        "ff --help"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = "3.13"
    Homepage = "https://github.com/cloudflare/filterforge"
    Vendor = "Cloudflare"
    License = "Apache License 2.0"
    LicenseUrl = "https://github.com/cloudflare/filterforge/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "flatten_json"
    Category = "Files and apps\Log"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\flatten_json.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".json")
    ContextMenuSkipReason = "Reads from standard input and is mostly used as a library."
    Tags = @("python", "json")
    Notes = "Flatten JSON objects"
    Tips = "Flattens nested JSON to a single level so it can be loaded into CSV tools or spreadsheets; also usable as a Python library."
    Usage = "flatten_json <file.json>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/amirziai/flatten"
    Vendor = "amirziai"
    License = "MIT"
    LicenseUrl = "https://github.com/amirziai/flatten/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "frida-tools"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\frida.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\venv\bin\frida-apk.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".apk", ".ipa")
    ContextMenuSkipReason = "Starts or attaches to a running program."
    Tags = @("reverse-engineering", "dynamic-analysis")
    Notes = "Frida CLI tools."
    Tips = "Dynamic instrumentation: frida-trace traces API calls, frida -p <pid> -l script.js injects a script and frida-ps lists processes. Only instrument samples inside the sandbox."
    Usage = "frida-trace -i 'CreateFile*' <exe>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://frida.re"
    Vendor = "frida"
    License = "LGPL-2.0-or-later WITH WxWindows-exception-3.1"
    LicenseUrl = "https://github.com/frida/frida-tools/blob/main/COPYING"
}

$TOOL_DEFINITIONS += @{
    Name = "ghidrecomp"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\ghidrecomp.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf")
    ContextMenuSkipReason = "Takes several minutes and needs options for symbols and output."
    Tags = @("reverse-engineering", "decompiler")
    Notes = "Python Command-Line Ghidra Decomplier."
    Tips = "Headless decompilation of every function with Ghidra into text files; requires Ghidra and Java. Use --filter to limit functions and -o for the output directory."
    Usage = "ghidrecomp <binary>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/clearbluejar/ghidrecomp"
    Vendor = "clearbluejar"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/clearbluejar/ghidrecomp/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "ghidriff"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\ghidriff.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".elf")
    ContextMenuSkipReason = "Compares multiple binaries."
    Tags = @("reverse-engineering", "binary-diffing")
    Notes = "Ghidra Binary Diffing Engine."
    Tips = "Binary diffing with Ghidra headless. Produces Markdown and JSON diffs of changed, added and removed functions; useful for patch analysis and variant comparison."
    Usage = "ghidriff old.exe new.exe"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/clearbluejar/ghidriff"
    Vendor = "clearbluejar"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/clearbluejar/ghidriff/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "grip"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\grip.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".md")
    ContextMenuSkipReason = "Uses the GitHub API, which needs the network sandbox."
    Tags = @("markdown", "viewer")
    Notes = "Render local readme files before sending off to GitHub."
    Tips = "Renders Markdown as GitHub would in a local browser. It uses the GitHub API, so run it in the network sandbox; for offline preview use Obsidian or VS Code."
    Usage = "grip README.md"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("online")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "http://github.com/joeyespo/grip"
    Vendor = "joeyespo"
    License = "MIT"
    LicenseUrl = "https://github.com/joeyespo/grip/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "hachoir"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\hachoir-tools.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dir C:\venv\bin\hachoir-*"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\hachoir-wx.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".png", ".jpg", ".zip", ".tar", ".gz", ".mp4", ".avi", ".mkv", ".mov", ".mp3", ".wav", ".flac", ".jpeg", ".m4a", ".m4v", ".webm", ".wma", ".wmv")
    ContextMenu = @(
        foreach ($extension in @(".mp4", ".avi", ".mkv", ".mov", ".mp3", ".wav", ".flac", ".png", ".jpg", ".jpeg", ".m4a", ".m4v", ".webm", ".wma", ".wmv")) {
            @{
                Extension = $extension
                Name      = "Hachoir (media metadata)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\hachoir-metadata.exe $args[0]')
            }
        }
    )
    Tags = @("binary-analysis", "metadata", "file-analysis")
    Notes = "Hachoir is a Python library to view and edit a binary stream field by field. In other words, Hachoir allows you to `"browse`" any binary stream just like you browse directories and files."
    Tips = "hachoir-metadata extracts metadata from many formats, hachoir-urwid browses a file field by field, hachoir-subfile carves embedded files and hachoir-strip removes metadata."
    Usage = "hachoir-metadata <file>"
    SampleCommands = @(
        "hachoir-metadata photo.jpg"
        "hachoir-metadata --raw video.mp4"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "http://hachoir.readthedocs.io/"
    Vendor = "vstinner"
    License = "GPL-2.0"
    LicenseUrl = "https://github.com/vstinner/hachoir/blob/main/COPYING"
}

$TOOL_DEFINITIONS += @{
    Name = "jpterm"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\jpterm (Jupyter in the terminal).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command jpterm --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\jpterm.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".json")
    ContextMenuSkipReason = "Interactive session with no default evidence-processing operation."
    Tags = @("python", "data-processing", "tui")
    Notes = "Jupyter in the terminal."
    Tips = "Jupyter notebooks in the terminal. Open or create .ipynb files and run cells without a browser. Excluded from the Basic profile."
    Usage = "jpterm"
    SampleCommands = @(
        "jpterm"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/davidbrochart/jpterm"
    Vendor = "davidbrochart"
    License = "MIT"
    LicenseUrl = "https://github.com/davidbrochart/jpterm/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "jsbeautifier"
    Category = "Files and apps\JavaScript"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\JavaScript\js-beautify (Javascript beautifier).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command js-beautify --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\js-beautify.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".js")
    ContextMenu = @(
        @{
            Extension = ".js"
            Name      = "js-beautify"
            Command   = (New-ExplorerCommand 'C:\venv\bin\js-beautify.exe $args[0]')
        }
    )
    Tags = @("javascript", "deobfuscation")
    Notes = "JavaScript unobfuscator and beautifier."
    Tips = "Formats minified or obfuscated JavaScript for reading. Combine with synchrony (deobfuscator) and box-js for behaviour analysis."
    Usage = "js-beautify obfuscated.js > pretty.js"
    SampleCommands = @(
        "js-beautify obfuscated.js > pretty.js"
        "js-beautify -o pretty.js obfuscated.js"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://beautifier.io"
    Vendor = "Liam Newman, Einar Lielmanis, et al."
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/jsbeautifier/"
}

$TOOL_DEFINITIONS += @{
    Name = "jupyterlab"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\jupyter notebook.lnk"
            Target   = "`${HOME}\Documents\tools\utils\jupyter.bat"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\uv\jupyterlab\Scripts\jupyter.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".ipynb")
    ContextMenu = @(
        foreach ($extension in @(".ipynb")) {
            @{
                Extension = $extension
                Name      = "JupyterLab (open notebook)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\jupyter-lab.exe $args[0]')
            }
        }
    )
    Tags = @("python", "data-processing")
    Notes = "JupyterLab computational environment"
    Tips = "Start from the desktop shortcut. Notebooks from jupyter-collection and the dfirws setup are available, and the default venv kernel has the installed DFIR libraries (dissect, pefile, yara, msticpy)."
    Usage = "jupyter lab --notebook-dir <folder>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://jupyter.org"
    Vendor = "jupyterlab"
    License = "BSD"
    LicenseUrl = "https://github.com/jupyterlab/jupyterlab/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "litecli"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\litecli (SQLite CLI with autocompletion and syntax highlighting).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command litecli --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\litecli.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db", ".sqlite")
    ContextMenuSkipReason = "Opens the database for writing. The SQLite menu entries are read-only."
    Tags = @("database", "sqlite", "cli")
    Notes = "CLI for SQLite Databases with auto-completion and syntax highlighting."
    Tips = "SQLite shell with auto completion and syntax highlighting. Use .tables to list tables and .schema <table> to describe one."
    Usage = "litecli <database.sqlite>"
    SampleCommands = @(
        "litecli database.sqlite"
        "litecli database.sqlite -e `".tables`""
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/dbcli/litecli"
    Vendor = "dbcli"
    License = "BSD"
    LicenseUrl = "https://github.com/dbcli/litecli/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "LnkParse3"
    Category = "OS\Windows"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\lnkparse.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".lnk")
    ContextMenu = @(
        @{
            Extension = ".lnk"
            Name      = "lnkparse"
            Command   = (New-ExplorerCommand 'C:\venv\bin\lnkparse.exe $args[0]')
        }
    )
    Tags = @("windows", "forensics", "file-analysis")
    Notes = "Windows Shortcut file (LNK) parser"
    Tips = "Prints target path, arguments, timestamps, machine ID and MAC address from LNK files; --json for structured output. Jumplist Browser covers Jump Lists."
    Usage = "lnkparse <file.lnk>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/Matmaus/LnkParse"
    Vendor = "Matmaus"
    License = "MIT"
    LicenseUrl = "https://github.com/Matmaus/LnkParse3/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "magika"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\magika (A tool like file and file-magic based on AI).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command magika -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\magika.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "Identify"
            Name      = "Magika"
            Command   = (New-ExplorerCommand 'C:\venv\bin\magika.exe $args[0]')
        }
    )
    Tags = @("file-analysis", "ai")
    Notes = "A tool to determine the content type of a file with deep learning."
    Tips = "Deep learning file type identification that works on renamed or partial files. Use -r for recursive scanning and --json for output; compare with file-magic.py for edge cases."
    Usage = "magika <file or dir>"
    SampleCommands = @(
        "magika sample.bin"
        "magika -r folder"
        "magika --json sample.bin"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/google/magika"
    Vendor = "google"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/google/magika/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "maldump"
    Category = "Malware Analysis"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\maldump.exe (Multi-quarantine extractor).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command maldump.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\maldump.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("malware-analysis", "malware-detection")
    Notes = "Maldump makes it easy to extract quarantined files of multiple AVs from a live system or a mounted disk image."
    Tips = "Extracts quarantined files from Windows Defender, Avast, AVG, Kaspersky, ESET, Malwarebytes and more. Use -l to list entries and -q to extract them to a folder."
    Usage = "maldump.exe <root of mounted image or drive>"
    SampleCommands = @(
        "maldump.exe -l E:\"
        "maldump.exe -q E:\"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/NUKIB/maldump"
    Vendor = "NUKIB"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/NUKIB/maldump/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "malwarebazaar"
    Category = "Signatures and information\Online tools"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\Online tools\bazaar.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command bazaar --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\bazaar.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\venv\bin\yaraify.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("malware-analysis", "threat-intelligence", "ioc-scanner")
    Notes = "CLI wrapper for malware bazaar API (bazaar.abuse.ch) and YARAify API (yaraify.abuse.ch)"
    Tips = "Query and download samples from MalwareBazaar and scan with YARAify. Needs an abuse.ch auth key and the network sandbox; downloads are password protected zips (infected)."
    Usage = "bazaar -h ; yaraify -h"
    SampleCommands = @(
        "bazaar --help"
        "bazaar query hash <sha256>"
        "yaraify --help"
    )
    SampleFiles = @()
    Dependencies = @("online")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/3c7/bazaar"
    Vendor = "3c7"
    License = "MIT"
    LicenseUrl = "https://github.com/3c7/bazaar/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "markitdown"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\markitdown (Python tool for converting files and office documents to Markdown).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command markitdown --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "markitdown.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".docx", ".xlsx", ".pptx", ".pdf", ".html")
    ContextMenu = @(
        foreach ($extension in @(".docx", ".xlsx", ".pptx", ".pdf")) {
            @{
                Extension = $extension
                Name      = "MarkItDown (Markdown to readwrite)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\markitdown.exe $args[0] -o document-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).md')
            }
        }
    )
    Tags = @("conversion", "markdown", "data-extraction", "office")
    Notes = "Utility tool for converting various files to Markdown."
    Tips = "Converts PDF, Office, HTML, images and audio to Markdown for reading and for feeding LLMs. Use it to turn documents into notes for Obsidian."
    Usage = "markitdown <file> -o out.md"
    SampleCommands = @(
        "markitdown report.docx -o report.md"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/microsoft/markitdown"
    Vendor = "microsoft"
    License = "MIT"
    LicenseUrl = "https://github.com/microsoft/markitdown/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "marimo"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\marimo (reactive Python notebook).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command marimo --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\marimo.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("python", "data-processing", "visualization")
    Notes = "Reactive Python notebook stored as plain .py files."
    Tips = "Runs in its own environment, not the default venv kernel that JupyterLab uses. Besides marimo[recommended] it has pandas, matplotlib, networkx, pefile, lief, yara-python, dissect, evtx, python-registry and olefile. Do not use --sandbox, it needs the network. Save notebooks in the readwrite folder."
    Usage = "marimo edit <notebook.py>"
    SampleCommands = @("marimo edit analysis.py")
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://marimo.io"
    Vendor = "marimo-team"
    License = "Apache License 2.0"
    LicenseUrl = "https://github.com/marimo-team/marimo/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "minidump"
    Category = "Memory"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\minidump.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dmp", ".mdmp", ".hdmp")
    ContextMenu = @(
        foreach ($extension in @(".dmp", ".mdmp", ".hdmp")) {
            @{
                Extension = $extension
                Name      = "minidump (system, modules and threads)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\minidump.exe --sysinfo --modules --threads $args[0]')
            }
        }
    )
    Tags = @("memory-forensics", "windows")
    Notes = "Python library to parse Windows minidump file format."
    Tips = "Parses Windows minidump files and lists modules, threads and memory regions. Used by pypykatz for LSASS dumps."
    Usage = "minidump <file.dmp>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/skelsec/minidump"
    Vendor = "skelsec"
    License = "MIT"
    LicenseUrl = "https://github.com/skelsec/minidump/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "mkyara"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\mkyara.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mkyara -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\mkyara.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".bin")
    ContextMenuSkipReason = "Needs the offset and size of the code."
    Tags = @("yara", "detection-rules", "malware-analysis")
    Notes = "mkYARA generates YARA rules from a region of binary code by masking operands, so the rule matches the same function in related samples."
    Tips = "Generates YARA rules from a code region by masking operands. Use it to write a signature for a unique function in a sample."
    Usage = "mkyara -i x86 -a <x86|x64> -f <file> -o <start offset> -s <size>"
    SampleCommands = @(
        "mkyara -i x86 -a x64 -f sample.exe -o 0x1000 -s 128"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://pypi.org/project/mkYARA/"
    Vendor = "Jelle Vergeer / Fox-IT"
    License = "GPL-3.0"
    LicenseUrl = "https://pypi.org/project/mkyara/"
}

$TOOL_DEFINITIONS += @{
    Name = "msoffcrypto-tool"
    Category = "Files and apps\Office"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\msoffcrypto-tool.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command msoffcrypto-tool -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\msoffcrypto-tool.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx", ".docm", ".xlsm", ".pptm", ".ppsx", ".ppsm", ".pps")
    ContextMenu = @(
        foreach ($extension in @(".doc", ".docx", ".docm", ".xls", ".xlsx", ".xlsm", ".ppt", ".pptx", ".pptm", ".ppsx", ".ppsm", ".pps")) {
            @{
                Extension = $extension
                Name      = "msoffcrypto (check encryption)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\msoffcrypto-tool.exe -v -t $args[0]')
            }
        }
    )
    Tags = @("office", "encryption", "decryption")
    Notes = "Python tool and library for decrypting and encrypting MS Office files using a password or other keys"
    Tips = "Decrypts password protected Office files (including the default VelvetSweatshop password) so olevba and oledump can analyse them. Use -t to test whether a file is encrypted."
    Usage = "msoffcrypto-tool -p <password> encrypted.docx decrypted.docx"
    SampleCommands = @(
        "msoffcrypto-tool --test document.docx"
        "msoffcrypto-tool -p password encrypted.docx decrypted.docx"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/nolze/msoffcrypto-tool"
    Vendor = "nolze"
    License = "MIT"
    LicenseUrl = "https://github.com/nolze/msoffcrypto-tool/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "mwcp"
    Category = "Malware Analysis"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\mwcp.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe", ".dll", ".bin")
    ContextMenuSkipReason = "Needs the name of a parser."
    Tags = @("malware-analysis", "data-extraction")
    Notes = "A framework for malware configuration parsers."
    Tips = "Framework for malware configuration parsers; 'mwcp list' shows the available parsers. Write your own parser for a family and run it on samples to extract C2 addresses and keys."
    Usage = "mwcp parse <parser> <file>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/dod-cyber-crime-center/DC3-MWCP"
    Vendor = "dod-cyber-crime-center"
    License = "MIT"
    LicenseUrl = "https://github.com/dod-cyber-crime-center/DC3-MWCP/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "name-that-hash"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\name-that-hash (also available as nth).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command name-that-hash --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\name-that-hash.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("hashing", "file-analysis")
    Notes = "The Modern Hash Identification System."
    Tips = "Identifies hash types and suggests hashcat and John modes. Use -f for a file of hashes."
    Usage = "nth -t '<hash>'"
    SampleCommands = @(
        "nth -t 5f4dcc3b5aa765d61d8327deb882cf99"
        "nth -f hashes.txt"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://pypi.org/project/name-that-hash/"
    Vendor = "autumn"
    License = "GPL-3.0-or-later"
    LicenseUrl = "https://pypi.org/project/name-that-hash/"
}

$TOOL_DEFINITIONS += @{
    Name = "netaddr"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\netaddr.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("network", "library")
    Notes = "A network address manipulation library for Python."
    Tips = "Python library for IP and MAC address maths. The netaddr command opens an interactive shell for subnet calculations and OUI lookups."
    Usage = "netaddr"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/netaddr/netaddr/"
    Vendor = "netaddr"
    License = "BSD"
    LicenseUrl = "https://github.com/netaddr/netaddr/blob/master/LICENSE.rst"
}

$TOOL_DEFINITIONS += @{
    Name = "numpy"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("data-processing", "library")
    Notes = "Fundamental package for array computing in Python."
    Tips = "Numerical library used by other tools and notebooks; nothing to run directly."
    Usage = "import numpy as np"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://numpy.org"
    Vendor = "numpy"
    License = "BSD-3-Clause AND 0BSD AND MIT AND Zlib AND CC0-1.0"
    LicenseUrl = "https://github.com/numpy/numpy/blob/main/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "oletools"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\ezhexviewer (A simple hexadecimal viewer).lnk"
            Target   = "C:\venv\bin\ezhexviewer.exe"
            Args     = ""
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\oleid.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command oleid -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\olevba.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command olevba -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\mraptor.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mraptor -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\msodde.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command msodde -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\rtfobj.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rtfobj -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\oleid.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\venv\bin\olevba.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\venv\bin\mraptor.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx", ".rtf", ".docm", ".dot", ".dotm", ".dotx", ".xlsm", ".xlt", ".xltm", ".xltx", ".pptm", ".pot", ".potm", ".potx", ".ppsx", ".ppsm", ".pps", ".vbs")
    ContextMenu = @(
        # olevba also reads VBA and VBScript source.
        @{
            Extension = ".vbs"
            Name      = "olevba"
            Command   = (New-ExplorerCommand 'C:\venv\bin\olevba.exe $args[0]')
        }
        @{
            Extension = "*"
            Group     = "View"
            Name      = "ezhexviewer"
            Command   = '"C:\venv\bin\ezhexviewer.exe" "%1"'
        }
        @{
            Extension = ".rtf"
            Name      = "rtfobj"
            Command   = (New-ExplorerCommand 'C:\venv\bin\rtfobj.exe $args[0]')
        }
        # mraptor, oleid and olevba for all Office extensions (previously a
        # separate "dfirws office" menu built in start_sandbox.ps1).
        foreach ($officeExtension in @(".doc", ".docm", ".docx", ".dot", ".dotm", ".dotx", ".xls", ".xlsm", ".xlsx", ".xlt", ".xltm", ".xltx", ".ppt", ".pptm", ".pptx", ".pot", ".potm", ".potx", ".ppsx", ".ppsm", ".pps")) {
            foreach ($oleTool in @("mraptor", "oleid", "olevba")) {
                @{
                    Extension = $officeExtension
                    Name      = $oleTool
                    Command   = (New-ExplorerCommand ('C:\venv\bin\{0}.exe $args[0]' -f $oleTool))
                }
            }
        }
    )
    Tags = @("office", "malware-analysis", "vba")
    Notes = "Python tools to analyze security characteristics of MS Office and OLE files (also called Structured Storage, Compound File Binary Format or Compound Document File Format), for Malware Analysis and Incident Response #DFIR."
    Tips = "oleid triages, olevba extracts and deobfuscates VBA (--deobf for obfuscated macros), mraptor flags auto exec macros, msodde finds DDE links, rtfobj extracts objects from RTF and oleobj extracts embedded objects."
    Usage = "olevba <file> ; oleid <file> ; mraptor <file>"
    SampleCommands = @(
        "oleid document.doc"
        "olevba document.docm"
        "olevba --deobf --reveal document.docm"
        "mraptor document.docm"
        "rtfobj document.rtf"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/decalage2/oletools"
    Vendor = "decalage2"
    License = "BSD"
    LicenseUrl = "https://github.com/decalage2/oletools/blob/master/LICENSE.md"
}

$TOOL_DEFINITIONS += @{
    Name = "pcode2code"
    Category = "Files and apps\Office"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\pcode2code.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pcode2code -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\pcode2code.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".doc", ".xls", ".ppt")
    ContextMenu = @(
        foreach ($extension in @(".doc", ".xls", ".ppt")) {
            @{
                Extension = $extension
                Name      = "pcode2code (inspect VBA p-code)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\pcode2code.exe $args[0]')
            }
        }
    )
    Tags = @("office", "vba", "decompiler")
    Notes = "A vba p-code decompiler based on pcodedmp"
    Tips = "Decompiles VBA p-code, recovering macros whose source was stomped (VBA stomping). Compare with olevba output to detect stomping."
    Usage = "pcode2code <file.doc>"
    SampleCommands = @(
        "pcode2code document.doc"
        "pcode2code document.doc -o macro.vba"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/Big5-sec/pcode2code"
    Vendor = "Nicolas Zilio"
    License = "GPL-3.0"
    LicenseUrl = "https://pypi.org/project/pcode2code/"
}

$TOOL_DEFINITIONS += @{
    Name = "pdfalyzer"
    Category = "Files and apps\PDF"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PDF\pdfalyze.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pdfalyze -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "pdfalyze.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pdf")
    ContextMenu = @(
        @{
            Extension = ".pdf"
            Name      = "pdfalyze"
            Command   = (New-ExplorerCommand 'C:\venv\bin\pdfalyze.exe $args[0]')
        }
    )
    Tags = @("pdf", "malware-analysis", "visualization")
    Notes = "Analyze PDFs with colors (and YARA). Visualize a PDF's inner tree-like data structure, check it against a library of YARA rules, force decodes of suspicious font binaries, and more."
    Tips = "Visualises the PDF object tree, runs YARA rules and decodes suspicious streams and fonts. Use --streams to dump stream contents and --extract-binary for embedded data."
    Usage = "pdfalyze <file.pdf>"
    SampleCommands = @(
        "pdfalyze document.pdf"
        "pdfalyze --docinfo --tree document.pdf"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/michelcrypt4d4mus/pdfalyzer"
    Vendor = "michelcrypt4d4mus"
    License = "GPL-3.0-or-later"
    LicenseUrl = "https://github.com/michelcrypt4d4mus/pdfalyzer/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "protodeep"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\protodeep.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".bin")
    ContextMenuSkipReason = "Protobuf data has no file extension of its own."
    Tags = @("parsing", "reverse-engineering")
    Notes = "A tool to help reversing protobuf."
    Tips = "Decodes protobuf data without the schema, guessing field types. Useful for app databases and C2 traffic that use protobuf."
    Usage = "protodeep <file or hex string>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://pypi.org/project/protodeep/"
    Vendor = "mxrch"
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/protodeep/"
}

$TOOL_DEFINITIONS += @{
    Name = "ptpython"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\ptpython.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".py")
    ContextMenuSkipReason = "Interactive session with no default evidence-processing operation."
    Tags = @("python", "scripting")
    Notes = "Python REPL build on top of prompt_toolkit."
    Tips = "Better Python REPL with completion and history. Use it for quick experiments with the installed libraries such as pefile, lief and dissect."
    Usage = "ptpython"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/prompt-toolkit/ptpython"
    Vendor = "prompt-toolkit"
    License = "BSD"
    LicenseUrl = "https://github.com/prompt-toolkit/ptpython/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pwncat"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\pwncat.py (Fancy reverse and bind shell handler).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pwncat.py --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\pwncat.py"
            Expect = "Python"
        }
    )
    FileExtensions = @()
    Tags = @("exploitation", "security-testing")
    Notes = "Netcat on steroids with Firewall, IDS/IPS evasion, bind and reverse shell and port forwarding magic - and its fully scriptable with Python (PSE)."
    Tips = "Netcat replacement with port forwarding, bind and reverse shells and Python scripting. Use it in the network sandbox to catch callbacks from a detonated sample."
    Usage = "pwncat.py -l 4444"
    SampleCommands = @(
        "pwncat.py -l 4444"
        "pwncat.py 192.0.2.10 80"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://pwncat.org/"
    Vendor = "cytopia"
    License = "MIT"
    LicenseUrl = "https://github.com/cytopia/pwncat/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "pyghidra"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".dll", ".elf")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("reverse-engineering", "decompiler", "scripting", "library")
    Notes = "The PyGhidra Python library, originally developed by the Department of Defense Cyber Crime Center (DC3) under the name `"Pyhidra`", is a Python library that provides direct access to the Ghidra API within a native CPython 3 interpreter using JPype. PyGhidra contains some conveniences for setting up analysis on a given sample and running a Ghidra script locally. It also contains a Ghidra plugin to allow the use of CPython 3 from the Ghidra GUI."
    Tips = "Runs Ghidra headless from CPython. Set GHIDRA_INSTALL_DIR to the Ghidra folder first. Used by ghidrecomp and ghidriff. Excluded from the Basic profile."
    Usage = "python -c 'import pyghidra; pyghidra.start()'"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("Ghidra")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/NationalSecurityAgency/ghidra"
    Vendor = "NationalSecurityAgency"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/NationalSecurityAgency/ghidra/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pyinstxtractor-ng"
    Category = "Files and apps"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\pyinstxtractor-ng (extract the contents of PyInstaller generated executables).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pyinstxtractor-ng -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\pyinstxtractor-ng.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".exe")
    ContextMenu = @(
        @{
            Extension = ".exe"
            Group     = "Extract"
            Name      = "pyinstxtractor-ng (extract to readwrite)"
            Command   = (New-ExplorerCommand 'C:\venv\bin\pyinstxtractor-ng.exe $args[0]')
        }
    )
    Tags = @("reverse-engineering", "python", "data-extraction")
    Notes = "PyInstaller Extractor Next Generation extracts the Python scripts, modules and PYZ archives from PyInstaller generated Windows and Linux executables, including encrypted ones."
    Tips = "The extracted .pyc files are written to <file>_extracted. Decompile or disassemble them with pycdc / pycdas (built in the MSYS2 sandbox) - the entry point script is usually named after the original executable."
    Usage = "pyinstxtractor-ng sample.exe"
    SampleCommands = @(
        "pyinstxtractor-ng sample.exe",
        "pycdc sample.exe_extracted\sample.pyc"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/pyinstxtractor/pyinstxtractor-ng"
    Vendor = "pyinstxtractor"
    License = "GNU General Public License v3.0"
    LicenseUrl = "https://github.com/pyinstxtractor/pyinstxtractor-ng/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pyOneNote"
    Category = "Files and apps\Office"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\pyonenote.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".one")
    ContextMenu = @(
        @{
            Extension = ".one"
            Name      = "pyOneNote (extract embedded files)"
            Command   = (New-ExplorerCommand 'C:\venv\bin\pyonenote.exe -f $args[0] -o (New-Item -ItemType Directory -Path onenote-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName')
        }
    )
    Tags = @("office", "data-extraction")
    Notes = "pyOneNote parses OneNote files and extracts embedded files and metadata, which helps when analysing malicious OneNote attachments."
    Tips = "Parses OneNote files and extracts embedded files and images. Compare with onedump.py and one-extract when a file is malformed."
    Usage = "pyonenote -f <file.one>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/DissectMalware/pyOneNote"
    Vendor = "DissectMalware"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/DissectMalware/pyOneNote/blob/main/license"
}

$TOOL_DEFINITIONS += @{
    Name = "pypng"
    Category = "Utilities\CTF"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\priweavepng.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".png")
    ContextMenuSkipReason = "Library used from scripts or other applications."
    Tags = @("steganography", "library")
    Notes = "Pure Python library for reading and writing PNG images."
    Tips = "Pure Python PNG library. The bundled scripts inspect and rewrite chunks, which helps with steganography and corrupt PNG files."
    Usage = "priweavepng.py <image.png>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://gitlab.com/drj11/pypng"
    Vendor = "David Jones"
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/pypng/"
}

$TOOL_DEFINITIONS += @{
    Name = "rexi"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\rexi.exe (Terminal UI for Regex Testing).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rexi.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\rexi.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("search", "data-processing", "tui")
    Notes = "rexi is an interactive regular expression tester for the terminal that highlights matches live while you edit the pattern."
    Tips = "Interactive regular expression tester in the terminal. Paste sample text and edit the pattern live before using it in rg or a script."
    Usage = "rexi"
    SampleCommands = @(
        "rexi -i sample.txt"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/royreznik/rexi"
    Vendor = "royreznik"
    License = "MIT"
    LicenseUrl = "https://github.com/royreznik/rexi/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "scapy"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\scapy.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command scapy -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\scapy.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenuSkipReason = "An interactive shell where the capture is read with Python code."
    Tags = @("network-analysis", "pcap", "security-testing")
    Notes = "Scapy is an interactive packet manipulation tool and library for reading, dissecting, crafting and writing network packets and pcap files."
    Tips = "Craft, send and dissect packets in Python. rdpcap('file.pcap') loads a capture for analysis; sniffing and sending need the network sandbox and administrator rights."
    Usage = "scapy"
    SampleCommands = @(
        "scapy"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://scapy.net"
    Vendor = "secdev"
    License = "GPL-2.0-only"
    LicenseUrl = "https://github.com/secdev/scapy/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "shodan"
    Category = "Signatures and information\Online tools"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\Online tools\shodan.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command shodan"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\shodan.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("osint", "network")
    Notes = "Python library and command line client for the Shodan search engine for Internet-connected devices. It needs an API key and the network sandbox."
    Tips = "Needs an API key and the network sandbox. shodan host, search and download for IP and service lookups."
    Usage = "shodan init <api key> ; shodan host 8.8.8.8"
    SampleCommands = @(
        "shodan init <api key>"
        "shodan host 8.8.8.8"
    )
    SampleFiles = @()
    Dependencies = @("online")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/achillean/shodan-python"
    Vendor = "achillean"
    License = "MIT"
    LicenseUrl = "https://github.com/achillean/shodan-python/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "stego-lsb"
    Category = "Utilities\CTF"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\CTF\stegolsb.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command stegolsb --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "stegolsb.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".png", ".bmp", ".wav")
    ContextMenuSkipReason = "Needs the number of bits and the size of the hidden data."
    Tags = @("steganography", "audio")
    Notes = "stego-lsb hides and extracts data in the least significant bits of BMP and PNG images, WAV files and byte sequences, and can extract LSB data for steganalysis."
    Tips = "Hides and recovers data in the least significant bits of PNG and WAV files. Try -n 1 to 4 bits when recovering unknown payloads."
    Usage = "stegolsb steglsb -r -i stego.png -o out.bin -n 1"
    SampleCommands = @(
        "stegolsb steglsb -r -i stego.png -o out.bin -n 1"
        "stegolsb wavsteg -r -i stego.wav -o out.txt -n 1 -b 1000"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/ragibson/Steganography"
    Vendor = "ragibson"
    License = "MIT"
    LicenseUrl = "https://github.com/ragibson/Steganography/blob/master/LICENSE.md"
}

$TOOL_DEFINITIONS += @{
    Name = "sqlit-tui"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\sqlit (TUI for SQL databases).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sqlit.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "sqlit.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".db", ".sqlite", ".sqlite3")
    ContextMenuSkipReason = "Opens the database for writing. The SQLite menu entries are read-only."
    Tags = @("database", "sqlite", "tui")
    Notes = "sqlit is a terminal user interface for browsing and querying SQLite and other SQL databases."
    Tips = "Terminal UI for browsing SQLite tables and running queries. A lightweight alternative to DB Browser for SQLite."
    Usage = "sqlit sqlite:///<path to database>"
    SampleCommands = @(
        "sqlit sqlite:///C:/case/database.sqlite"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/Maxteabag/sqlit"
    Vendor = "Maxteabag"
    License = "MIT"
    LicenseUrl = "https://github.com/Maxteabag/sqlit/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "time-decode"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\time-decode.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command time-decode --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\time-decode.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("metadata", "forensics", "decoding")
    Notes = "time-decode decodes and encodes timestamps in many formats found in forensic artifacts, such as FILETIME, Unix epoch, Mac absolute time and Chrome time."
    Tips = "Converts timestamps between formats (Unix, Windows FILETIME, WebKit, Cocoa, OLE, GPS and dozens more). --guess tries every format on a raw value."
    Usage = "time-decode --guess <value>"
    SampleCommands = @(
        "time-decode --guess 133801632000000000"
        "time-decode --guess 1735689600"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/digitalsleuth/time_decode"
    Vendor = "digitalsleuth"
    License = "MIT"
    LicenseUrl = "https://github.com/digitalsleuth/time_decode/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "toolong"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\toolong (tl - A terminal application to view, tail, merge, and search log files (plus JSONL)).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command tl.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\tl.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".log", ".txt")
    ContextMenu = @(
        foreach ($extension in @(".log", ".txt")) {
            @{
                Extension = $extension
                Name      = "Toolong (browse log)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\tl.exe $args[0]')
            }
        }
    )
    Tags = @("log-analysis", "tui")
    Notes = "Toolong is a terminal viewer, tailer and analyzer for log files, including large and JSON lines logs."
    Tips = "Terminal log viewer with tailing, merging of multiple files and JSON pretty printing. Opens large logs that editors choke on."
    Usage = "tl <logfile>"
    SampleCommands = @(
        "tl access.log"
        "tl --merge access.log error.log"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/textualize/toolong"
    Vendor = "Textualize"
    License = "MIT"
    LicenseUrl = "https://github.com/Textualize/toolong/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "unpy2exe"
    Category = "Files and apps"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\unpy2exe.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".exe")
    ContextMenu = @(
        foreach ($extension in @(".exe")) {
            @{
                Extension = $extension
                Group     = "Extract"
                Name      = "unpy2exe (Python files to readwrite)"
                Command   = (New-ExplorerCommand 'C:\venv\uv\unpy2exe\Scripts\python.exe -P C:\venv\bin\unpy2exe.py -o (New-Item -ItemType Directory -Path unpy2exe-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop).FullName $args[0]')
            }
        }
    )
    Tags = @("reverse-engineering", "python", "decompiler")
    Notes = "unpy2exe extracts the compiled Python files (.pyc) from executables built with py2exe."
    Tips = "Extracts the compiled Python code from py2exe executables. For PyInstaller use pyinstxtractor-ng, then decompile the .pyc files with pycdc."
    Usage = "C:\venv\uv\unpy2exe\Scripts\python.exe -P C:\venv\bin\unpy2exe.py -o <output folder> <file.exe>"
    SampleCommands = @(
        "C:\venv\uv\unpy2exe\Scripts\python.exe -P C:\venv\bin\unpy2exe.py -o output sample.exe"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "http://github.com/matiasb/unpy2exe"
    Vendor = "matiasb"
    License = "MIT"
    LicenseUrl = "https://github.com/matiasb/unpy2exe/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "visidata"
    Category = "Utilities"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\visidata (VisiData or vd is an interactive multitool for tabular data).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command visidata --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\visidata.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".csv", ".tsv", ".json", ".sqlite", ".xlsx", ".xls")
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "View"
            Name      = "VisiData (tabular viewer)"
            Command   = (New-ExplorerCommand 'C:\venv\bin\visidata.exe $args[0]')
        }
    )
    Tags = @("data-processing", "tui", "csv")
    Notes = "VisiData is a terminal interface for exploring and arranging tabular data such as CSV, JSON, SQLite and Excel files."
    Tips = "Terminal spreadsheet for CSV, JSON, SQLite, Excel and more. Press F for frequency tables, Shift+F to plot and Ctrl+S to save; excellent for large timelines."
    Usage = "vd file.csv"
    SampleCommands = @(
        "vd file.csv"
        "vd -f jsonl events.log"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://visidata.org"
    Vendor = "saulpw"
    License = "GPL-3.0-only"
    LicenseUrl = "https://github.com/saulpw/visidata/blob/develop/LICENSE.gpl3"
}

$TOOL_DEFINITIONS += @{
    Name = "xlrd"
    Category = "Files and apps\Office"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\runxlrd.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".xls")
    ContextMenuSkipReason = "Library used from scripts or other applications."
    Tags = @("office", "data-extraction")
    Notes = "Python library for reading data from legacy Excel .xls spreadsheets."
    Tips = "Reads legacy .xls files. runxlrd.py dumps sheets and cells from the command line without Excel."
    Usage = "runxlrd.py show <file.xls>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "http://www.python-excel.org/"
    Vendor = "Chris Withers"
    License = "BSD"
    LicenseUrl = "https://pypi.org/project/xlrd/"
}

$TOOL_DEFINITIONS += @{
    Name = "XLMMacroDeobfuscator"
    Category = "Files and apps\Office"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\xlmdeobfuscator (XLMMacroDeobfuscator can be used to decode obfuscated XLM macros).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command xlmdeobfuscator -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\xlmdeobfuscator.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".xls", ".xlsm", ".xlsb")
    ContextMenu = @(
        foreach ($extension in @(".xls", ".xlsm", ".xlsb")) {
            @{
                Extension = $extension
                Name      = "XLM (inspect Excel 4 macros)"
                Command   = (New-ExplorerCommand 'C:\venv\bin\xlmdeobfuscator.exe --no-ms-excel -n -f $args[0]')
            }
        }
    )
    Tags = @("office", "vba", "deobfuscation", "malware-analysis")
    Notes = "XLMMacroDeobfuscator emulates and deobfuscates malicious Excel 4.0 (XLM) macros in XLS, XLSM and XLSB files."
    Tips = "Emulates Excel 4.0 (XLM) macros to reveal the hidden commands. --no-ms-excel forces the internal emulator and -x extracts the macros only."
    Usage = "xlmdeobfuscator -f <file.xls>"
    SampleCommands = @(
        "xlmdeobfuscator -f document.xls"
        "xlmdeobfuscator -f document.xls --export-json macros.json"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/DissectMalware/XLMMacroDeobfuscator"
    Vendor = "DissectMalware"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/DissectMalware/XLMMacroDeobfuscator/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "XlsxWriter"
    Category = "Files and apps\Office"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".xlsx")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("office", "library")
    Notes = "Python library for creating Excel .xlsx files."
    Tips = "Python library for writing Excel files. Used by other tools such as srum_dump; nothing to run directly."
    Usage = "import xlsxwriter"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/jmcnamara/XlsxWriter"
    Vendor = "jmcnamara"
    License = "BSD-2-Clause"
    LicenseUrl = "https://github.com/jmcnamara/XlsxWriter/blob/main/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "acquire"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\acquire.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command acquire.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\acquire-decrypt.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command acquire-decrypt.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\default\Scripts\acquire.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\venv\default\Scripts\acquire-decrypt.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".tar")
    ContextMenuSkipReason = "Creates collections. Use the Dissect menu entries to open one."
    Tags = @("forensics", "incident-response", "acquisition", "disk-forensics")
    Notes = "acquire from Fox-IT collects forensic artifacts from disk images or a live system into a lightweight container for later analysis with dissect."
    Tips = "Dissect's collector: 'acquire -p full' collects artifacts from a live host or 'acquire <image>' from an image into a tar file. acquire-decrypt opens encrypted collections."
    Usage = "acquire --help"
    SampleCommands = @(
        "acquire --help"
        "acquire E:\image.E01 -p full -o C:\Users\WDAGUtilityAccount\Desktop\readwrite"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://dissect.tools"
    Vendor = "fox-it"
    License = "AGPL-3.0-or-later"
    LicenseUrl = "https://github.com/fox-it/acquire/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "aiodns"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network", "dns", "library")
    Notes = "Asynchronous DNS resolver for Python asyncio, used as a library by other tools."
    Tips = "Async DNS resolver library used by other tools; nothing to run directly."
    Usage = "import aiodns"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/aio-libs/aiodns.git"
    Vendor = "aio-libs"
    License = "MIT"
    LicenseUrl = "https://github.com/aio-libs/aiodns/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "aiohttp"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network", "http", "library")
    Notes = "Asynchronous HTTP client and server framework for Python asyncio, used as a library by other tools."
    Tips = "Async HTTP client and server library used by other tools; nothing to run directly."
    Usage = "import aiohttp"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/aio-libs/aiohttp"
    Vendor = "aio-libs"
    License = "Apache-2.0 AND MIT"
    LicenseUrl = "https://github.com/aio-libs/aiohttp/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "Aspose.Email-for-Python-via-Net"
    Category = "Files and apps\Email"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\pst-extract.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pst-extract.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "pst-extract.py"
            Expect = "text"
        }
    )
    FileExtensions = @(".msg", ".eml", ".pst", ".ost", ".mbox")
    ContextMenu = @(
        @{
            Extension = ".pst"
            Name      = "pst-extract.py (to readwrite)"
            Command   = (New-ExplorerCommand 'Set-Location (New-Item -ItemType Directory -Path pst-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff) -ErrorAction Stop) && C:\Users\WDAGUtilityAccount\Documents\tools\utils\pst-extract.py $args[0]')
        }
    )
    Tags = @("email", "forensics", "data-extraction", "library")
    Notes = "Aspose.Email for Python reads and converts Outlook PST, MSG, EML and MHT files. It is used by pst-extract.py in dfirws and runs in evaluation mode without a license."
    Tips = "Library for reading and converting PST, OST, MSG and EML mail files from Python. The free mode has limits; extract-msg and pst tools cover most cases."
    Usage = "import aspose.email"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://products.aspose.com/email/python-net"
    Vendor = "Aspose"
    License = "Proprietary (runs in evaluation mode without a license)"
    LicenseUrl = "https://about.aspose.com/legal/eula"
}

$TOOL_DEFINITIONS += @{
    Name = "BeautifulSoup4"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".html", ".htm", ".xml")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("web", "parsing", "data-extraction", "library")
    Notes = "Beautiful Soup parses HTML and XML documents and makes it easy to extract data from them."
    Tips = "HTML and XML parsing library for scripts, for example to pull links from phishing pages; nothing to run directly."
    Usage = "from bs4 import BeautifulSoup"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://www.crummy.com/software/BeautifulSoup/bs4/"
    Vendor = "Leonard Richardson"
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/BeautifulSoup4/"
}

$TOOL_DEFINITIONS += @{
    Name = "bitstruct"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("binary-analysis", "data-processing", "library")
    Notes = "Python library for converting between Python values and C style bit field structures."
    Tips = "Packs and unpacks bit level structures in Python; useful for custom binary formats."
    Usage = "import bitstruct"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/eerimoq/bitstruct"
    Vendor = "eerimoq"
    License = "MIT"
    LicenseUrl = "https://github.com/eerimoq/bitstruct/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "compressed_rtf"
    Category = "Files and apps\Office"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".rtf")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("office", "rtf", "data-extraction", "library")
    Notes = "Python library for compressing and decompressing Compressed RTF (LZFu), the format used for RTF message bodies in Outlook MSG and PST files."
    Tips = "Decompresses RTF stored in Outlook MSG files. Used by extract-msg; nothing to run directly."
    Usage = "import compressed_rtf"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/delimitry/compressed_rtf"
    Vendor = "delimitry"
    License = "MIT"
    LicenseUrl = "https://github.com/delimitry/compressed_rtf/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "dissect"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\rdump.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rdump.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\asdf-dd.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command asdf-dd.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\asdf-meta.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command asdf-meta.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\asdf-repair.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command asdf-repair.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\asdf-verify.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command asdf-verify.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\dump-nskeyedarchiver.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dump-nskeyedarchiver.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\envelope-decrypt.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command envelope-decrypt.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\parse-lnk.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command parse-lnk.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-build-pluginlist.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-build-pluginlist.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-dd.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-dd.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-dump.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-dump.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-fs.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-fs.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-info.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-info.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-mount.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-mount.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-reg.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-reg.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\thumbcache-extract-indexed.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command thumbcache-extract-indexed.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\thumbcache-extract.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command thumbcache-extract.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\vma-extract.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command vma-extract.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\rgeoip.exe (use rgeoip.ps1 if you have maxmind in enrichment- dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rgeoip.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\default\Scripts\rdump.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dd", ".raw", ".tar")
    ContextMenuSkipReason = "Direct image and folder actions are provided by dissect.target."
    Tags = @("forensics", "incident-response", "data-extraction")
    Notes = "Dissect is Fox-IT's digital forensics and incident response framework for accessing and analysing artifacts from many disk, file system and file formats."
    Tips = "The Dissect framework: target-query runs plugins against images (E01, VMDK, VHDX, tar, acquire collections) without mounting, target-shell browses the file system and target-dump exports records. Pipe records into rdump for CSV or JSON."
    Usage = "target-query -f users <image>"
    SampleCommands = @(
        "target-info image.E01"
        "target-fs image.E01 ls /"
        "target-dump -f mft image.E01 -o output"
        "rdump records.rec --csv"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://dissect.tools"
    Vendor = "fox-it"
    License = "AGPL-3.0-or-later"
    LicenseUrl = "https://github.com/fox-it/dissect/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "dissect.target"
    Category = "Forensics"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-query.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-query.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Forensics\target-shell.exe (dissect).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command target-shell.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\default\Scripts\target-shell.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".dd", ".raw", ".tar", ".vmdk", ".E01")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Disk and filesystem"
            Name      = "Dissect (open collected filesystem)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\target-shell.exe $args[0]')
        }
        foreach ($extension in @(".dd", ".raw", ".tar", ".vmdk", ".E01")) {
            @{
                Extension = $extension
                Name      = "Dissect (open target shell)"
                Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\target-shell.exe $args[0]')
            }
        }
    )
    Tags = @("forensics", "incident-response", "artifact-extraction")
    Notes = "dissect.target ties the Dissect modules together and provides the target-query, target-shell and other command line tools for disk images and file collections."
    Tips = "Interactive shell over a disk image or collection, and target-query -l lists the plugins (evtx, registry, prefetch, mft, browser history and more). Records pipe into rdump."
    Usage = "target-shell <image>"
    SampleCommands = @(
        "target-query -f hostname,version,users image.E01"
        "target-query -f evtx image.E01 --json"
        "target-shell image.E01"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://dissect.tools"
    Vendor = "fox-it"
    License = "AGPL-3.0-or-later"
    LicenseUrl = "https://github.com/fox-it/dissect.target/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "dnslib"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network", "dns", "library")
    Notes = "Python library for encoding and decoding DNS wire-format packets."
    Tips = "DNS packet parsing and building library for scripts; nothing to run directly."
    Usage = "import dnslib"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/paulc/dnslib"
    Vendor = "paulc"
    License = "BSD"
    LicenseUrl = "https://github.com/paulc/dnslib/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "flow.record"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".rec")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("forensics", "data-processing", "library")
    Notes = "flow.record defines structured records that can be streamed to disk or piped between tools. It is the output format of dissect.target."
    Tips = "Reads and writes dissect record streams. Use rdump with -F to select fields, -s for filter expressions and -w to write CSV, JSON or JSONL."
    Usage = "rdump records.rec -w out.csv"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://dissect.tools"
    Vendor = "fox-it"
    License = "AGPL-3.0-or-later"
    LicenseUrl = "https://github.com/fox-it/flow.record/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "geoip2"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".mmdb")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("geolocation", "network", "maxmind", "library")
    Notes = "Python client for MaxMind GeoIP2 and GeoLite2 databases, used with the local MaxMind databases in the enrichment folder."
    Tips = "Reader for the MaxMind databases in the enrichment folder. Use mmdbinspect for command line lookups."
    Usage = "import geoip2.database"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("enrichment")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://www.maxmind.com/en/home"
    Vendor = "maxmind"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/maxmind/GeoIP2-python/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "cabarchive"
    Category = "Files and apps"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".cab")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("compression", "data-extraction", "library")
    Notes = "Pure Python library for creating and extracting Microsoft Cabinet (.cab) files."
    Tips = "Reads and extracts Microsoft cabinet files from Python. 7-Zip handles the same from the shell."
    Usage = "import cabarchive"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/hughsie/python-cabarchive"
    Vendor = "hughsie"
    License = "LGPL-2.1-or-later"
    LicenseUrl = "https://github.com/hughsie/python-cabarchive/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "dotnetfile (Python package)"
    Category = "Programming\dotNET"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".dll")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("pe-analysis", "dotnet", "library")
    Notes = "dotnetfile from Palo Alto Networks Unit 42 parses the CLR header and metadata of .NET assemblies."
    Tips = "Library for CLR header parsing of .NET assemblies. The git checkout has C:\git\dotnetfile\tools\dotnetfile_dump.py for command line use."
    Usage = "import dotnetfile"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://pypi.org/project/dotnetfile/"
    Vendor = "Bob Jung, Yaron Samuel, Dominik Reichel"
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/dotnetfile/"
}

$TOOL_DEFINITIONS += @{
    Name = "dpkt"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("network-analysis", "pcap", "protocol-analysis", "library")
    Notes = "Fast and simple Python library for creating and parsing network packets and pcap files."
    Tips = "Fast PCAP parsing library for scripts. pyshark and scapy are easier for interactive work."
    Usage = "import dpkt"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/kbandla/dpkt"
    Vendor = "kbandla"
    License = "BSD"
    LicenseUrl = "https://github.com/kbandla/dpkt/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "elasticsearch"
    Category = "Files and apps\Database"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("database", "log-analysis", "search", "siem", "library")
    Notes = "Official Python client for Elasticsearch."
    Tips = "Python client for the Elastic Stack installed on demand; needs the cluster running."
    Usage = "from elasticsearch import Elasticsearch"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/elastic/elasticsearch-py"
    Vendor = "elastic"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/elastic/elasticsearch-py/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "evtx"
    Category = "Files and apps\Log"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".evtx")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("log-analysis", "event-log", "windows", "library")
    Notes = "python-evtx parses Windows event log (EVTX) files and includes scripts such as evtx_dump.py for dumping records as XML."
    Tips = "python-evtx scripts: evtx_dump.py, evtx_info.py, evtx_templates.py and evtx_dump_json.py. The Rust evtx_dump tool is much faster for bulk work."
    Usage = "evtx_dump.py <file.evtx>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://pypi.org/project/evtx/"
    Vendor = "omerbenamram"
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/evtx/"
}

$TOOL_DEFINITIONS += @{
    Name = "graphviz (Python package)"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".dot", ".gv")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("visualization", "graph", "library")
    Notes = "Python interface for creating Graphviz graphs and rendering them with the Graphviz tools."
    Tips = "Python bindings plus the dot layout engine used for rendering call graphs, process trees and attack paths."
    Usage = "dot -Tpng graph.dot -o graph.png"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/xflr6/graphviz"
    Vendor = "xflr6"
    License = "MIT"
    LicenseUrl = "https://github.com/xflr6/graphviz/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "javaobj-py3"
    Category = "Programming\Java"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("java", "parsing", "library")
    Notes = "Python library for reading and writing serialized Java objects, useful when analysing Java deserialization payloads."
    Tips = "Deserialises Java serialized objects from Python for inspecting Java application data."
    Usage = "import javaobj"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/tcalmant/python-javaobj"
    Vendor = "tcalmant"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/tcalmant/python-javaobj/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "keystone-engine"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("reverse-engineering", "library")
    Notes = "Python bindings for the Keystone assembler engine, which assembles code for x86, ARM, MIPS and other architectures."
    Tips = "Assembler library for x86, ARM, MIPS and more. Use it with unicorn and capstone in notebooks; scare wraps them in a REPL."
    Usage = "import keystone"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://www.keystone-engine.org"
    Vendor = "Nguyen Anh Quynh"
    License = "BSD"
    LicenseUrl = "https://pypi.org/project/keystone-engine/"
}

$TOOL_DEFINITIONS += @{
    Name = "lief"
    Category = "Files and apps\PE"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".dll", ".elf", ".mach-o")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("pe-analysis", "elf-analysis", "binary-analysis", "library")
    Notes = "LIEF parses, modifies and rebuilds PE, ELF and Mach-O executables from Python."
    Tips = "Parse and modify PE, ELF, Mach-O and DEX files. Good for scripted extraction of imports, resources, signatures and for patching headers."
    Usage = "import lief; b = lief.parse('file.exe')"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://lief-project.github.io/"
    Vendor = "lief-project"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/lief-project/LIEF/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "matplotlib"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("visualization", "library")
    Notes = "Python plotting library, used by notebooks and other tools in dfirws."
    Tips = "Plotting library for notebooks and scripts; nothing to run directly."
    Usage = "import matplotlib.pyplot as plt"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://matplotlib.org"
    Vendor = "matplotlib"
    License = "PSF-2.0"
    LicenseUrl = "https://github.com/matplotlib/matplotlib"
}

$TOOL_DEFINITIONS += @{
    Name = "msticpy"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".json", ".csv")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("threat-intelligence", "incident-response", "python", "library")
    Notes = "MSTICPy is Microsoft's Python toolkit for security investigations and threat hunting in notebooks, with data queries, enrichment and visualisation."
    Tips = "Microsoft's security notebooks toolkit for enrichment, visualisation and querying (Sentinel, Splunk, Elastic). Threat intel providers need API keys and the network sandbox."
    Usage = "import msticpy"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/microsoft/msticpy"
    Vendor = "microsoft"
    License = "MIT"
    LicenseUrl = "https://github.com/microsoft/msticpy/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "neo4j (Python driver)"
    Category = "Files and apps\Database"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("database", "graph", "library")
    Notes = "Official Python driver for the Neo4j graph database."
    Tips = "Python driver for the Neo4j database installed on demand. Used for graph analysis such as BloodHound style data."
    Usage = "from neo4j import GraphDatabase"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://neo4j.com/"
    Vendor = "neo4j"
    License = "Apache-2.0 AND Python-2.0"
    LicenseUrl = "https://github.com/neo4j/neo4j-python-driver/blob/6.x/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "networkx"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("visualization", "graph", "library")
    Notes = "Python library for creating, analysing and manipulating graphs and networks."
    Tips = "Graph analysis in Python. Build process trees or infrastructure graphs and export them to pyvis for interactive visualisation."
    Usage = "import networkx as nx"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://networkx.org/"
    Vendor = "networkx"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/networkx/networkx/blob/main/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "olefile"
    Category = "Files and apps\Office"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\olefile.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".doc", ".xls", ".ppt", ".msg")
    ContextMenuSkipReason = "Use the existing oletools and oledump actions for structured storage."
    Tags = @("office", "ole", "data-extraction")
    Notes = "Python library for parsing and reading Microsoft OLE2 files (Compound File Binary Format), such as legacy Office documents and MSI files."
    Tips = "Lists OLE streams and storages and is the underlying library for oletools. oledump.py gives more detail and can dump streams."
    Usage = "olefile <file>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://www.decalage.info/python/olefileio"
    Vendor = "decalage2"
    License = "BSD"
    LicenseUrl = "https://github.com/decalage2/olefile/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "openpyxl"
    Category = "Files and apps\Office"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".xlsx")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("office", "data-extraction", "library")
    Notes = "Python library for reading and writing Excel .xlsx and .xlsm files."
    Tips = "Read and write xlsx files from Python; nothing to run directly."
    Usage = "import openpyxl"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://openpyxl.readthedocs.io"
    Vendor = "See AUTHORS"
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/openpyxl/"
}

$TOOL_DEFINITIONS += @{
    Name = "orjson"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".json")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("json", "data-processing", "library")
    Notes = "Fast Python JSON library, used as a library by other tools."
    Tips = "Fast JSON library used by other tools; nothing to run directly."
    Usage = "import orjson"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/ijl/orjson"
    Vendor = "ijl"
    License = "MPL-2.0 AND (Apache-2.0 OR MIT)"
    LicenseUrl = "https://github.com/ijl/orjson/blob/master/LICENSE-APACHE"
}

$TOOL_DEFINITIONS += @{
    Name = "paramiko"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network", "scripting", "library")
    Notes = "Python implementation of the SSH2 protocol for SSH and SFTP clients and servers."
    Tips = "SSH client library for scripts; needs the network sandbox to reach hosts."
    Usage = "import paramiko"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/paramiko/paramiko"
    Vendor = "paramiko"
    License = "LGPL-2.1"
    LicenseUrl = "https://github.com/paramiko/paramiko/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pathlab"
    Category = "Forensics"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("forensics", "filesystem", "library")
    Notes = "pathlab provides an object-oriented path interface to archives, disk images and other file systems. It is a dependency of dissect."
    Tips = "Path abstraction library used by dissect; nothing to run directly."
    Usage = "import pathlab"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/barneygale/pathlab"
    Vendor = "barneygale"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/barneygale/pathlab/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pefile"
    Category = "Files and apps\PE"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".dll", ".sys")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("pe-analysis", "reverse-engineering", "library")
    Notes = "pefile parses and edits Portable Executable (PE) files from Python and is used by many malware analysis tools."
    Tips = "Parse PE headers, imports, exports and resources in Python. pe.dump_info() prints everything; pe.get_imphash() gives the import hash. The peutils module that comes with pefile matches PEiD style packer signatures (peutils.SignatureDatabase)."
    Usage = "import pefile; pe = pefile.PE('file.exe')"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/erocarrera/pefile"
    Vendor = "erocarrera"
    License = "MIT"
    LicenseUrl = "https://github.com/erocarrera/pefile/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pfp"
    Category = "Files and apps\PE"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".bin")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("binary-analysis", "file-analysis", "library")
    Notes = "pfp is a Python interpreter for 010 Editor binary templates, so templates can be used to parse files from Python."
    Tips = "Python interpreter for 010 Editor templates. Parse binary formats with existing .bt templates from scripts."
    Usage = "import pfp"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/d0c-s4vage/pfp"
    Vendor = "d0c-s4vage"
    License = "MIT"
    LicenseUrl = "https://github.com/d0c-s4vage/pfp/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "ppdeep"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("hashing", "fuzzy-hashing", "binary-diffing", "library")
    Notes = "Pure Python implementation of ssdeep fuzzy hashing."
    Tips = "Pure Python ssdeep fuzzy hashing. ssdeep.py from the Didier Stevens suite wraps it for the command line."
    Usage = "import ppdeep"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/elceef/ppdeep"
    Vendor = "elceef"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/elceef/ppdeep"
}

$TOOL_DEFINITIONS += @{
    Name = "prettytable"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("data-processing", "library")
    Notes = "Python library for printing data as ASCII tables."
    Tips = "ASCII table output for scripts; nothing to run directly."
    Usage = "import prettytable"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/prettytable/prettytable"
    Vendor = "prettytable"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/prettytable/prettytable/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pyasn1"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("parsing", "cryptography", "library")
    Notes = "Pure Python implementation of ASN.1 types and DER/BER/CER codecs, useful for parsing certificates and other ASN.1 data."
    Tips = "Decode ASN.1 structures such as certificates and Kerberos tickets in scripts."
    Usage = "import pyasn1"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/pyasn1/pyasn1"
    Vendor = "pyasn1"
    License = "BSD-2-Clause"
    LicenseUrl = "https://github.com/pyasn1/pyasn1/blob/main/LICENSE.rst"
}

$TOOL_DEFINITIONS += @{
    Name = "pycares"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network", "dns", "library")
    Notes = "Python interface for the c-ares asynchronous DNS library, used as a library by other tools."
    Tips = "c-ares DNS bindings used by aiodns; nothing to run directly."
    Usage = "import pycares"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "http://github.com/saghul/pycares"
    Vendor = "saghul"
    License = "MIT"
    LicenseUrl = "https://github.com/saghul/pycares/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pycryptodome"
    Category = "Utilities\Cryptography"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("encryption", "cryptography", "library")
    Notes = "Self-contained Python cryptography library with ciphers, hashes and public key algorithms, often used to decrypt malware configurations."
    Tips = "Crypto primitives (AES, RC4, RSA, ChaCha20, hashes) for decrypting configs and payloads in scripts."
    Usage = "from Crypto.Cipher import AES"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://www.pycryptodome.org"
    Vendor = "Legrandin"
    License = "BSD-2-Clause AND Unlicense AND MIT"
    LicenseUrl = "https://github.com/Legrandin/pycryptodome/blob/master/LICENSE.rst"
}

$TOOL_DEFINITIONS += @{
    Name = "pydivert"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".pcap")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("network", "pcap", "library")
    Notes = "Python bindings for WinDivert for capturing, filtering, modifying and injecting network packets on Windows."
    Tips = "WinDivert bindings for capturing and modifying packets on the sandbox. Needs the driver and administrator rights."
    Usage = "import pydivert"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/ffalcinelli/pydivert"
    Vendor = "ffalcinelli"
    License = "LGPL-3.0-or-later OR GPL-2.0-or-later"
    LicenseUrl = "https://github.com/ffalcinelli/pydivert/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pypdf"
    Category = "Files and apps\PDF"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".pdf")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("pdf", "data-extraction", "library")
    Notes = "Pure Python library for reading, splitting, merging and transforming PDF files."
    Tips = "Read, split and extract text from PDFs in scripts. Use pdf-parser, peepdf or pdfalyzer for malicious PDFs."
    Usage = "import pypdf"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/py-pdf/pypdf"
    Vendor = "py-pdf"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/py-pdf/pypdf/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pyshark"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".pcap", ".pcapng")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("network-analysis", "pcap", "protocol-analysis", "library")
    Notes = "Python wrapper for tshark that parses packets with the Wireshark dissectors. It needs Wireshark, installed with dfirws-install.ps1 -Wireshark."
    Tips = "Wireshark dissectors from Python. Requires tshark, so install Wireshark on demand first."
    Usage = "import pyshark; cap = pyshark.FileCapture('file.pcap')"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/KimiNewt/pyshark"
    Vendor = "KimiNewt"
    License = "MIT"
    LicenseUrl = "https://github.com/KimiNewt/pyshark/blob/master/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "PySocks"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network", "library")
    Notes = "Python SOCKS proxy client library, used as a library by other tools."
    Tips = "SOCKS proxy support for Python sockets and requests; nothing to run directly."
    Usage = "import socks"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/Anorov/PySocks"
    Vendor = "Anorov"
    License = "BSD"
    LicenseUrl = "https://github.com/Anorov/PySocks/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "python-docx"
    Category = "Files and apps\Office"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".docx")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("office", "data-extraction", "library")
    Notes = "Python library for creating, reading and updating Word .docx files."
    Tips = "Read and write DOCX files from Python; docx2txt is the quick text dumper."
    Usage = "import docx"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/python-openxml/python-docx"
    Vendor = "python-openxml"
    License = "MIT"
    LicenseUrl = "https://github.com/python-openxml/python-docx/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "python-dotenv"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("python", "library")
    Notes = "Python library that reads key-value pairs from a .env file into environment variables."
    Tips = "Loads .env files into the environment for scripts; nothing to run directly."
    Usage = "from dotenv import load_dotenv"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/theskumar/python-dotenv"
    Vendor = "theskumar"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/theskumar/python-dotenv/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "python-magic"
    Category = "Files and apps"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("file-analysis", "python", "library")
    Notes = "Python interface to libmagic for identifying file types from their content. Installed as python-magic-bin, which provides the same magic module together with libmagic.dll and its magic.mgc database for Windows."
    Tips = "libmagic bindings giving the same identification as the file command. magika is the machine learning alternative. Do not install python-magic in the same venv: it replaces the magic module with one that looks for libmagic on PATH and finds a copy without a database."
    Usage = "import magic; magic.from_file('file')"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/julian-r/python-magic"
    Vendor = "julian-r"
    License = "MIT"
    LicenseUrl = "https://github.com/julian-r/python-magic/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "python-registry"
    Category = "OS\Windows\Registry"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".reg", ".dat")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("registry", "windows", "forensics", "library")
    Notes = "python-registry gives read access to Windows registry hive files from Python."
    Tips = "Library for offline registry hives. regipy is more actively maintained, but python-registry is still used by several older scripts."
    Usage = "import Registry"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/williballenthin/python-registry"
    Vendor = "Willi Ballenthin"
    License = "Apache-2.0"
    LicenseUrl = "https://pypi.org/project/python-registry/"
}

$TOOL_DEFINITIONS += @{
    Name = "pyvis"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("visualization", "graph", "library")
    Notes = "Python library for creating interactive network graph visualisations as HTML."
    Tips = "Interactive network graphs in HTML from networkx graphs; open the result in a browser."
    Usage = "from pyvis.network import Network"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/WestHealth/pyvis"
    Vendor = "WestHealth"
    License = "BSD"
    LicenseUrl = "https://github.com/WestHealth/pyvis/blob/master/LICENSE_BSD.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "pyzipper"
    Category = "Files and apps"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".zip")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("compression", "encryption", "library")
    Notes = "Drop-in replacement for the Python zipfile module with support for AES encrypted zip files."
    Tips = "AES encrypted zip support (read and write) in Python, for example for password protected malware archives."
    Usage = "import pyzipper"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/danifus/pyzipper"
    Vendor = "danifus"
    License = "MIT"
    LicenseUrl = "https://github.com/danifus/pyzipper/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "requests"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network", "http", "library")
    Notes = "Python HTTP client library, used as a library by many tools."
    Tips = "HTTP client library for scripts; needs the network sandbox to reach the internet."
    Usage = "import requests"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/psf/requests"
    Vendor = "psf"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/psf/requests/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "rzpipe"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".exe", ".dll", ".elf", ".bin")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("reverse-engineering", "scripting", "library")
    Notes = "rzpipe scripts the rizin reverse engineering framework from Python."
    Tips = "Script Rizin (the engine behind Cutter) from Python with r.cmd('aaa'). r2pipe works the same for radare2."
    Usage = "import rzpipe; r = rzpipe.open('file.exe')"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://rizin.re"
    Vendor = "rizinorg"
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/rzpipe/"
}

$TOOL_DEFINITIONS += @{
    Name = "sigma-cli"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\sigma-cli (This is the Sigma command line interface using the pySigma library to manage, list and convert Sigma rules into query languages).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sigma.exe --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\default\Scripts\sigma.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".yml", ".yaml")
    ContextMenu = @(
        foreach ($extension in @(".yml", ".yaml")) {
            @{
                Extension = $extension
                Name      = "Sigma (validate rule)"
                Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\sigma.exe check $args[0]')
            }
        }
    )
    Tags = @("sigma", "detection", "log-analysis")
    Notes = "sigma-cli converts Sigma detection rules to queries for SIEMs and other backends and checks rules for errors. It uses pySigma and the installed backends."
    Tips = "Converts Sigma rules using the installed backends (elasticsearch, loki, splunk, sqlite) and pipelines (sysmon, windows). 'sigma list targets' shows what is available and 'sigma check' validates rules."
    Usage = "sigma convert -t <target> -p <pipeline> <rules dir>"
    SampleCommands = @(
        "sigma list targets"
        "sigma check rule.yml"
        "sigma convert -t splunk -p sysmon rule.yml"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/SigmaHQ/sigma-cli"
    Vendor = "SigmaHQ"
    License = "LGPL-2.1-or-later"
    LicenseUrl = "https://github.com/SigmaHQ/sigma-cli/blob/main/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "pysigma-backend-elasticsearch"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yml", ".yaml")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("sigma", "detection", "log-analysis", "search", "library")
    Notes = "pySigma backend that converts Sigma rules to Elasticsearch Lucene, ES|QL and EQL queries."
    Tips = "Elasticsearch backend for sigma-cli producing Lucene, EQL or ES|QL queries."
    Usage = "sigma convert -t lucene <rules dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://pypi.org/project/pySigma-backend-elasticsearch/"
    Vendor = "Thomas Patzke"
    License = "LGPL-3.0-only"
    LicenseUrl = "https://pypi.org/project/pysigma-backend-elasticsearch/"
}

$TOOL_DEFINITIONS += @{
    Name = "pySigma-backend-loki"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yml", ".yaml")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("sigma", "detection", "library")
    Notes = "pySigma backend that converts Sigma rules to Grafana Loki LogQL queries."
    Tips = "Loki backend for sigma-cli producing LogQL queries for Grafana Loki."
    Usage = "sigma convert -t loki <rules dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/grafana/pySigma-backend-loki"
    Vendor = "grafana"
    License = "AGPL-3.0-only"
    LicenseUrl = "https://github.com/grafana/pySigma-backend-loki/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pysigma-backend-splunk"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yml", ".yaml")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("sigma", "detection", "siem", "library")
    Notes = "pySigma backend that converts Sigma rules to Splunk SPL queries."
    Tips = "Splunk backend for sigma-cli producing SPL searches and saved search configuration."
    Usage = "sigma convert -t splunk <rules dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/SigmaHQ/pySigma-backend-splunk"
    Vendor = "SigmaHQ"
    License = "LGPL-2.1-only"
    LicenseUrl = "https://github.com/SigmaHQ/pySigma-backend-splunk/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pysigma-backend-sqlite"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yml", ".yaml")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("sigma", "detection", "sqlite", "library")
    Notes = "pySigma backend that converts Sigma rules to SQLite queries."
    Tips = "SQLite backend for sigma-cli, useful for running Sigma rules against log data loaded into an SQLite database."
    Usage = "sigma convert -t sqlite <rules dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/SigmaHQ/pySigma-backend-sqlite"
    Vendor = "SigmaHQ"
    License = "LGPL-3.0-only"
    LicenseUrl = "https://github.com/SigmaHQ/pySigma-backend-sqlite/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pysigma-pipeline-sysmon"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yml", ".yaml")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("sigma", "detection", "event-log", "windows", "library")
    Notes = "pySigma processing pipeline that maps generic Sigma rules to Sysmon event IDs and fields."
    Tips = "Pipeline that maps generic Sigma log sources to Sysmon event IDs; use it together with the windows pipeline."
    Usage = "sigma convert -t <target> -p sysmon <rules dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/SigmaHQ/pySigma-pipeline-sysmon/"
    Vendor = "SigmaHQ"
    License = "LGPL-2.1-only"
    LicenseUrl = "https://github.com/SigmaHQ/pySigma-pipeline-sysmon/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pysigma-pipeline-windows"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yml", ".yaml")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("sigma", "detection", "windows", "library")
    Notes = "pySigma processing pipeline that maps generic Sigma rules to Windows event log channels and fields."
    Tips = "Pipelines that map generic Sigma log sources to Windows event log channels and audit event IDs."
    Usage = "sigma convert -t <target> -p windows-logsources <rules dir>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/SigmaHQ/pySigma-pipeline-windows"
    Vendor = "SigmaHQ"
    License = "LGPL-2.1-only"
    LicenseUrl = "https://github.com/SigmaHQ/pySigma-pipeline-windows/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "simplejson"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".json")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("json", "data-processing", "library")
    Notes = "Simple and fast JSON encoder and decoder for Python, used as a library by other tools."
    Tips = "JSON library used by other tools; nothing to run directly."
    Usage = "import simplejson"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/simplejson/simplejson"
    Vendor = "simplejson"
    License = "MIT OR AFL-2.1"
    LicenseUrl = "https://github.com/simplejson/simplejson/blob/main/LICENSE.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "termcolor"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("terminal", "library")
    Notes = "Python library for ANSI colour formatting of terminal output."
    Tips = "Coloured terminal output for scripts; nothing to run directly."
    Usage = "import termcolor"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/termcolor/termcolor"
    Vendor = "termcolor"
    License = "MIT"
    LicenseUrl = "https://github.com/termcolor/termcolor/blob/main/COPYING.txt"
}

$TOOL_DEFINITIONS += @{
    Name = "textsearch"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("data-processing", "search", "library")
    Notes = "Python library for fast multi-keyword search in text, used as a library by other tools."
    Tips = "Fast multi keyword search library used by other tools; nothing to run directly."
    Usage = "import textsearch"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/kootenpv/textsearch"
    Vendor = "kootenpv"
    License = "MIT"
    LicenseUrl = "https://github.com/kootenpv/textsearch"
}

$TOOL_DEFINITIONS += @{
    Name = "tomlkit"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".toml")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("parsing", "data-processing", "library")
    Notes = "Python library for reading and writing TOML files while keeping their formatting."
    Tips = "TOML parsing library used by other tools; nothing to run directly."
    Usage = "import tomlkit"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/python-poetry/tomlkit"
    Vendor = "python-poetry"
    License = "MIT"
    LicenseUrl = "https://github.com/python-poetry/tomlkit/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "treelib"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("data-processing", "filesystem", "library")
    Notes = "Python library for creating and printing tree structures."
    Tips = "Tree data structure library, handy for printing process or directory trees in scripts."
    Usage = "import treelib"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/caesar0301/treelib"
    Vendor = "caesar0301"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/caesar0301/treelib/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "unicorn"
    Category = "Reverse Engineering"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("reverse-engineering", "emulation", "library")
    Notes = "Python bindings for the Unicorn CPU emulator, used to emulate shellcode and code snippets for many architectures."
    Tips = "CPU emulator library. Emulate shellcode or decryption routines in scripts; speakeasy and scare are the higher level tools built on it."
    Usage = "import unicorn"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "http://www.unicorn-engine.org"
    Vendor = "unicorn-engine"
    License = "BSD"
    LicenseUrl = "https://github.com/unicorn-engine/unicorn/blob/master/COPYING"
}

$TOOL_DEFINITIONS += @{
    Name = "xxhash"
    Category = "Programming\Python"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("hashing", "library")
    Notes = "Python bindings for the fast xxHash non-cryptographic hash algorithm."
    Tips = "Fast non cryptographic hashing used by other tools; nothing to run directly."
    Usage = "import xxhash"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/ifduyue/python-xxhash"
    Vendor = "ifduyue"
    License = "BSD-2-Clause"
    LicenseUrl = "https://github.com/ifduyue/python-xxhash/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "yara-python"
    Category = "Signatures and information"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".yar", ".yara")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("yara", "malware-analysis", "detection", "library")
    Notes = "Python interface for YARA, for compiling rules and scanning files and memory from scripts."
    Tips = "YARA from Python for scripted scanning. The yara and yr command line tools are usually more convenient for one off scans."
    Usage = "import yara; rules = yara.compile('rules.yar')"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/VirusTotal/yara-python"
    Vendor = "VirusTotal"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/VirusTotal/yara-python/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "dfir-unfurl"
    Category = "Files and apps\Browser"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\unfurl_app.exe (unfurl takes a URL and expands it into a directed graph - dfir-unfurl).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command C:\venv\dfir-unfurl\Scripts\unfurl_app.exe"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Browser\unfurl.exe (unfurl takes a URL and expands it into a directed graph - dfir-unfurl).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command C:\venv\dfir-unfurl\Scripts\unfurl.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\dfir-unfurl\Scripts\unfurl.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("osint", "network", "forensics", "visualization")
    Notes = "unfurl expands URLs into a graph of their components and decodes the data in them, such as timestamps, IDs and encoded parameters."
    Tips = "Breaks URLs into their parts and decodes embedded timestamps, IDs and tracking data (Google, Twitter, Discord, Snowflake IDs). Start the web UI with unfurl_app for a graph view. Runs in its own venv (venv.ps1 -unfurl)."
    Usage = "unfurl '<url>'"
    SampleCommands = @(
        "unfurl.exe `"https://www.google.com/search?q=test&ei=yTLGXeyKN_2y0PEP2smVuAg`""
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/RyanDFIR/unfurl"
    Vendor = "RyanDFIR"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/RyanDFIR/unfurl/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "hexdump"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".bin")
    ContextMenuSkipReason = "Library used from Python or by other tools."
    Tags = @("hex-editor", "binary-analysis", "library")
    Notes = "Python library and command line tool for dumping binary data as hex and restoring it."
    Tips = "Simple hex dump from Python. ImHex or xxd from MSYS2 give more options."
    Usage = "hexdump <file>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://pypi.org/project/hexdump/"
    Vendor = "anatoly techtonik"
    License = "Public Domain"
    LicenseUrl = "https://pypi.org/project/hexdump/"
}

$TOOL_DEFINITIONS += @{
    Name = "maclookup"
    Category = "Network"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @()
    Tags = @("network", "library")
    Notes = "Python client for the macaddress.io API that looks up the vendor of a MAC address. It needs an API key and the network sandbox."
    Tips = "Looks up the vendor of a MAC address with the macaddress.io API. Needs an API key and the network sandbox. For offline lookups use the Wireshark manuf file in the enrichment folder."
    Usage = "Used from Python: from maclookup import ApiClient"
    SampleCommands = @(
        "python -c `"from maclookup import ApiClient; print(ApiClient('<api key>').get_vendor('00:50:56:C0:00:08'))`""
    )
    SampleFiles = @()
    Dependencies = @("online")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://pypi.org/project/maclookup/"
    Vendor = "CodeLine OY"
    License = "MIT"
    LicenseUrl = "https://pypi.org/project/maclookup/"
}

$TOOL_DEFINITIONS += @{
    Name = "mvt"
    Category = "Files and apps\Mobile"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\mvt-android (Mobile Verification Toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mvt-android.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Mobile\mvt-ios (Mobile Verification Toolkit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command mvt-ios.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\bin\mvt-ios.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\venv\bin\mvt-android.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    ContextMenuSkipReason = "The command depends on the platform and the type of acquisition."
    Tags = @("mobile-forensics", "android", "ioc-scanner", "forensics", "cli")
    Notes = "Mobile Verification Toolkit from Amnesty International finds traces of spyware in iPhone and Android backups, file system dumps, sysdiagnose archives and bug reports."
    Tips = "The indicator files are downloaded when dfirws is updated and work offline. Use --disable-update-check and --disable-indicator-update-check before the command in the offline sandbox. Decrypt an encrypted iPhone backup with mvt-ios decrypt-backup first. Results are saved as JSON with -o, and matches are in the files that end with _detected.json."
    Usage = "mvt-ios check-backup -o <output folder> <backup folder>. For Android: mvt-android check-androidqf, check-backup or check-bugreport."
    SampleCommands = @(
        "mvt-ios --disable-update-check --disable-indicator-update-check check-backup -o mvt-output backup",
        "mvt-android --disable-update-check --disable-indicator-update-check check-bugreport -o mvt-output bugreport.zip"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/mvt-project/mvt"
    Vendor = "Amnesty International Security Lab"
    License = "MVT License 1.1"
    LicenseUrl = "https://github.com/mvt-project/mvt/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "shellconv"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\shellconv.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command shellconv.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\shellconv.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".txt")
    ContextMenuSkipReason = "Needs a text file with escaped bytes and the right architecture."
    Tags = @("disassembler", "malware-analysis", "reverse-engineering", "cli")
    Notes = "shellconv disassembles shellcode that is written as text, such as \x90\x31\xc0 in an exploit or script. It uses objdump."
    Tips = "Reads \x escaped bytes from a text file, not a binary file. The default is 32-bit x86, use --arch i386:x86-64 for 64-bit code. The bytes are also saved as a binary file (out.tmp, or --outfile) that other tools such as speakeasy and rizin can open."
    Usage = "shellconv.py --infile <text file> --outfile shellcode.bin"
    SampleCommands = @(
        "shellconv.py --infile shellcode.txt --arch i386:x86-64 --outfile shellcode.bin"
    )
    SampleFiles = @()
    Dependencies = @("msys2")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/hasherezade/shellconv"
    Vendor = "hasherezade"
    License = "GPL"
    LicenseUrl = "https://github.com/hasherezade/shellconv/blob/master/shellconv.py"
}

$TOOL_DEFINITIONS += @{
    Name = "SQLiteWalker"
    Category = "Files and apps\Database"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Database\SQLiteWalker.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command SQLiteWalker.py"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\SQLiteWalker.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".db", ".sqlite", ".sqlite3", ".zip", ".tar")
    ContextMenuSkipReason = "Graphical tool where the input and output are chosen in the window."
    Tags = @("sqlite", "database", "forensics", "triage", "gui")
    Notes = "SQLiteWalker finds all SQLite databases in a folder or an archive and reports their tables, row counts, WAL and SHM files."
    Tips = "A quick way to find interesting databases in a phone extraction or a collected user profile. Choose an output folder in Desktop\readwrite. The command line options -i, -o and -t do not work in version 1.0.0, so use the graphical interface."
    Usage = "GUI: run SQLiteWalker.py without options, choose the input and output folders and select Run Scan."
    SampleCommands = @(
        "SQLiteWalker.py"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/stark4n6/SQLiteWalker"
    Vendor = "stark4n6"
    License = "MIT"
    LicenseUrl = "https://github.com/stark4n6/SQLiteWalker/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "CanaryTokenScanner"
    Category = "Malware Analysis"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\CanaryTokenScanner.py (find canary tokens and callbacks).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command CanaryTokenScanner.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\CanaryTokenScanner.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".docx", ".docm", ".xlsx", ".xlsm", ".pptx", ".pdf", ".eml")
    ContextMenu = @(
        @{
            Extension = "directory"
            Group     = "Scan"
            Name      = "CanaryTokenScanner (recursive, tokens and callbacks)"
            Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\Tools\bin\CanaryTokenScanner.py --no-fail $args[0]')
        }
        foreach ($extension in @(".docx", ".docm", ".xlsx", ".xlsm", ".pptx", ".pdf", ".eml")) {
            @{
                Extension = $extension
                Name      = "CanaryTokenScanner (tokens and callbacks)"
                Command   = (New-ExplorerCommand 'C:\venv\default\Scripts\python.exe C:\Tools\bin\CanaryTokenScanner.py --no-fail $args[0]')
            }
        }
    )
    Tags = @("malware-analysis", "detection", "static-analysis", "office", "pdf", "cli")
    Notes = "CanaryTokenScanner finds canary tokens and other addresses that a document contacts when it is opened, without opening the document. It also looks inside archives, mail and embedded files."
    Tips = "Run it before opening documents from an attacker or a leak on a computer with network access. Use --json for scripts, --quiet-clean to only list files with findings and --callback-domain to add your own domains. The exit code is 1 when something is found, unless --no-fail is used."
    Usage = "CanaryTokenScanner.py <file or folder>"
    SampleCommands = @(
        "CanaryTokenScanner.py document.docx",
        "CanaryTokenScanner.py --quiet-clean --json evidence"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/0xNslabs/CanaryTokenScanner"
    Vendor = "0xNslabs"
    License = "No license stated"
    LicenseUrl = "https://github.com/0xNslabs/CanaryTokenScanner"
}

$TOOL_DEFINITIONS += @{
    Name = "defender-dump"
    Category = "Malware Analysis"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\defender-dump.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command defender-dump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\defender-dump.py"
            Expect = "Python"
        }
    )
    FileExtensions = @()
    ContextMenuSkipReason = "Needs the root of a volume or a Defender Quarantine folder."
    Tags = @("malware-analysis", "data-recovery", "decryption", "windows", "cli")
    Notes = "defender-dump lists and extracts files that Microsoft Defender has put in quarantine, from a mounted disk or a collected Quarantine folder."
    Tips = "Without --dump it only lists the time, detection name and original path. --dump decrypts the files to quarantine.tar in the current folder, so run it in Desktop\readwrite. The files are real malware. maldump supports the quarantine of more antivirus products."
    Usage = "defender-dump.py <root of mounted volume>, or defender-dump.py -q <Quarantine folder>. Add --dump to extract the files."
    SampleCommands = @(
        "defender-dump.py E:\",
        "defender-dump.py -q Quarantine --dump"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/AlexJ4n6/Defender-Quarantine-Dump"
    Vendor = "AlexJ4n6"
    License = "No license stated"
    LicenseUrl = "https://github.com/AlexJ4n6/Defender-Quarantine-Dump"
}

$TOOL_DEFINITIONS += @{
    Name = "smtpsmug"
    Category = "Network"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Network\smtpsmug.py (test mail servers for SMTP smuggling).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command smtpsmug.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\smtpsmug.py"
            Expect = "Python"
        }
    )
    FileExtensions = @()
    Tags = @("email", "security-testing", "vulnerability", "network", "cli")
    Notes = "smtpsmug tests if a mail server is vulnerable to SMTP smuggling, where one message is split into two by unusual line endings."
    Tips = "Sends test messages, so only use it against servers you are allowed to test, and from the network sandbox. Use --list-tests to see the tests and -c to choose one."
    Usage = "smtpsmug.py -f <sender> -t <recipient> <mail server>"
    SampleCommands = @(
        "smtpsmug.py --list-tests",
        "smtpsmug.py -c lflf -f alice@example.org -t bob@example.org mail.example.org"
    )
    SampleFiles = @()
    Dependencies = @("online")
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/hannob/smtpsmug"
    Vendor = "hannob"
    License = "0BSD"
    LicenseUrl = "https://github.com/hannob/smtpsmug/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "sigs.py"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\sigs.py (hash files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sigs.py --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\sigs.py"
            Expect = "Python"
        }
    )
    FileExtensions = @()
    ContextMenuSkipReason = "The Hash menu for all files covers this."
    Tags = @("hashing", "file-analysis", "cli")
    Notes = "sigs.py calculates MD5, SHA1, SHA256, SHA512 and SHA3 hashes of files, and checks files against a list of hashes."
    Tips = "All common hashes are calculated by default. Use -r for folders, -p for pipe separated output and -c to check a saved list. The SHA512 value is Base64, not hex."
    Usage = "sigs.py [-r] <files or folders>"
    SampleCommands = @(
        "sigs.py sample.exe",
        "sigs.py -r -p evidence"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/clausing/scripts"
    Vendor = "Jim Clausing"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/clausing/scripts/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "hash-id"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\hash-id.py (identify hash types).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command hash-id.py"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\bin\hash-id.py"
            Expect = "Python"
        }
    )
    FileExtensions = @()
    ContextMenuSkipReason = "Takes a hash as text, not a file."
    Tags = @("hashing", "password-cracking", "cryptography", "cli")
    Notes = "hash-id suggests which algorithm a hash was made with, based on its length and characters."
    Tips = "Interactive: paste one hash at a time and stop with Ctrl+C. The result is a guess, since many algorithms have the same length. name-that-hash knows more algorithms and shows the hashcat and John modes."
    Usage = "hash-id.py"
    SampleCommands = @(
        "hash-id.py"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/blackploit/hash-identifier"
    Vendor = "Zion3R (blackploit)"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/blackploit/hash-identifier/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "Kanvas"
    Category = "IR"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\IR\Kanvas (runs dfirws-install -Kanvas).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command dfirws-install.ps1 -Kanvas"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Kanvas"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\Kanvas\kanvas.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".xlsx")
    ContextMenuSkipReason = "Graphical tool where the case file is opened in the window."
    Tags = @("incident-response", "timeline", "visualization", "mitre-attack", "gui")
    Notes = "Kanvas is a case management tool for incident response that keeps the case in a spreadsheet and draws timelines and lateral movement from it."
    Tips = "Installed on demand, and not included in the Basic profile. Start from the included sod.xlsx, since the column names must match, and save the case in Desktop\readwrite. Lookups of IP addresses, domains and hashes need API keys and the network sandbox."
    Usage = "dfirws-install.ps1 -Kanvas, then start Kanvas from the desktop shortcut."
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/WithSecureLabs/Kanvas"
    Vendor = "WithSecureLabs"
    License = "GPL-3.0"
    LicenseUrl = "https://github.com/WithSecureLabs/Kanvas/blob/main/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "evt2sigma"
    Category = "Signatures and information"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Signatures and information\evt2sigma.ps1 (python package).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command evt2sigma.ps1 -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\evt2sigma\Scripts\evt2sigma.py"
            Expect = "Python"
        }
    )
    FileExtensions = @()
    Tags = @("sigma", "detection-rules", "event-log", "cli")
    Notes = "evt2sigma makes a first draft of a Sigma rule from a log entry."
    Tips = "Save one log entry as text or XML and choose the service that matches the log, such as security or sysmon. The rule is a starting point: remove fields that only match your case, and test it with sigma check. Not included in the Basic profile."
    Usage = "evt2sigma.ps1 -f <log entry> -p windows -s <service> -o rule.yml"
    SampleCommands = @(
        "evt2sigma.ps1 -f event.xml -p windows -s sysmon -o rule.yml"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_UPGRADED
    Homepage = "https://github.com/Neo23x0/evt2sigma"
    Vendor = "Florian Roth"
    License = "LGPL-3.0"
    LicenseUrl = "https://github.com/Neo23x0/evt2sigma/blob/master/LICENSE"
}

$TOOL_DEFINITIONS += @{
    Name = "pe2pic"
    Category = "Files and apps\PE"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PE\pe2pic.ps1.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pe2pic.ps1 -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\pe2pic\Scripts\pe2pic.py"
            Expect = "Python"
        }
    )
    FileExtensions = @(".exe", ".dll")
    ContextMenuSkipReason = "Opens the picture and waits until the viewer is closed."
    Tags = @("pe-analysis", "visualization", "static-analysis", "cli")
    Notes = "pe2pic draws a PE file as a picture, where the colors show the sections and the bytes."
    Tips = "Large areas of noise are often packed or encrypted data. --double shows the sections next to the bytes. The picture is also opened, and saved when the viewer is closed. The file is not run."
    Usage = "pe2pic.ps1 --infile <file> --outfile <picture.png>"
    SampleCommands = @(
        "pe2pic.ps1 --double --infile sample.exe --outfile sample.png"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://github.com/hasherezade/pe2pic"
    Vendor = "hasherezade"
    License = "No license stated"
    LicenseUrl = "https://github.com/hasherezade/pe2pic"
}

$TOOL_DEFINITIONS += @{
    Name = "Pygments"
    Category = "Programming\Python"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Programming\Python\pygmentize.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pygmentize --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\venv\default\Scripts\pygmentize.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("code-editor", "python", "cli")
    Notes = "Pygments colors source code. The command pygmentize shows a file with colors in the terminal or saves it as HTML."
    Tips = "Use -g to guess the language when the extension is wrong or missing, and -f html -O full to make a page for a report."
    Usage = "pygmentize <file>"
    SampleCommands = @(
        "pygmentize script.ps1",
        "pygmentize -g sample.txt",
        "pygmentize -f html -O full -o script.html script.ps1"
    )
    SampleFiles = @()
    Dependencies = @()
    PythonVersion = $PYTHON_DEFAULT
    Homepage = "https://pygments.org"
    Vendor = "Georg Brandl and contributors"
    License = "BSD-2-Clause"
    LicenseUrl = "https://github.com/pygments/pygments/blob/master/LICENSE"
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "python"

if ($SUPPLY_CHAIN_SECURITY_AUDIT) {
    # Audit Python packages installed via uv tool (each tool has an isolated venv under UV_TOOL_DIR)
    Write-DateLog "pip-audit: auditing uv tool environments." >> "C:\log\python.txt"
    Get-ChildItem "${env:UV_TOOL_DIR}" -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        Write-DateLog "pip-audit: $($_.Name)" >> "C:\log\python.txt"
        uvx pip-audit --path $_.FullName 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
    }
    # Also audit the shared default venv
    Write-DateLog "pip-audit: auditing venv default." >> "C:\log\python.txt"
    uvx pip-audit --path "C:\venv\default" 2>&1 | ForEach-Object { "$_" } >> "C:\log\python.txt"
} else {
    Write-DateLog "pip-audit: Supply chain security audit disabled - skipping pip-audit." >> "C:\log\python.txt"
}

if (Test-Path -Path "${TOOLS}\Debug") {
    Read-Host "Press Enter to continue"
}

Write-Output "" > C:\venv\default\done
