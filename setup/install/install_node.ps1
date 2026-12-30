$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

. "C:\Users\WDAGUtilityAccount\Documents\tools\wscommon.ps1"
. "C:\Users\WDAGUtilityAccount\Documents\tools\shared.ps1"

$TOOL_DEFINITIONS = @()

# This script runs in a Windows sandbox to install node tools.
Write-Output "Install Node.js."
Write-DateLog "Install npm packages" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Write-DateLog "Install Git (in the background)." >> "C:\log\npm.txt"
Install-Git 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"

New-Item -ItemType Directory "${WSDFIR_TEMP}" 2>&1 | ForEach-Object{ "$_" } | Out-Null

$SEVENZIP = Install-SevenZip
Get-Job | Receive-Job

& "C:\Users\WDAGUtilityAccount\Documents\tools\install\progress_window.ps1" -LogFile "C:\log\npm.txt"

# Update path
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User") + ";C:\Tools\node"
&$SEVENZIP x -aoa "${SETUP_PATH}\nodejs.zip" -o"${TOOLS}\node" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Set-Location "${TOOLS}\node\node-*"
Move-Item * ..

Set-Location "${TOOLS}\node"
Remove-Item -r -Force node-v*
Write-DateLog "Init npm." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
npm init -y  | Out-String -Stream 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Write-DateLog "Add npm packages" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Write-DateLog "Install deobfuscator" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
npm install --global --ignore-scripts deobfuscator | Out-String -Stream 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Save-NpmMetadata -Package "deobfuscator" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Write-DateLog "Install docsify" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
npm install --global --ignore-scripts docsify-cli | Out-String -Stream 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Save-NpmMetadata -Package "docsify-cli" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Write-DateLog "Install jsdom" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
npm install --global --ignore-scripts jsdom | Out-String -Stream 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Save-NpmMetadata -Package "jsdom" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Write-DateLog "Install box-js" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
npm install --global --ignore-scripts box-js | Out-String -Stream 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Save-NpmMetadata -Package "box-js" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Write-DateLog "Install Marp CLI" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
npm install --global --ignore-scripts @marp-team/marp-cli | Out-String -Stream 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Save-NpmMetadata -Package "@marp-team/marp-cli" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Write-DateLog "Install opencode (@opencode/cli)" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
npm install --global --allow-scripts=@opencode/cli @opencode/cli | Out-String -Stream 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
Save-NpmMetadata -Package "@opencode/cli" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"

if (Test-ToolIncludedSandbox -ToolName "LUMEN") {
    Set-Location "${HOME}"
    git clone --recurse-submodules https://github.com/Koifman/LUMEN.git 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
    Move-Item "${HOME}\LUMEN" "${TOOLS}\Lumen" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
    Set-Location "${TOOLS}\Lumen\LUMEN"
    npm install --ignore-scripts 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
    if ($SUPPLY_CHAIN_SECURITY_AUDIT) {
        Write-DateLog "npm audit (Lumen)" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
        npm audit 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
    }
    npm run build 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
}

if ($SUPPLY_CHAIN_SECURITY_AUDIT) {
    # Audit globally-installed npm packages by resolving their dependency tree
    Write-DateLog "npm audit (global packages)" 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
    $npmAuditDir = "C:\tmp\npm-audit"
    New-Item -ItemType Directory -Force -Path $npmAuditDir | Out-Null
    @{
        name    = "dfirws-npm-audit"
        version = "1.0.0"
        dependencies = [ordered]@{
            "@marp-team/marp-cli" = "*"
            "box-js"              = "*"
            "deobfuscator"        = "*"
            "docsify-cli"         = "*"
            "jsdom"               = "*"
            "@opencode/cli"       = "*"
        }
    } | ConvertTo-Json | Out-File -Encoding utf8 "${npmAuditDir}\package.json"
    Set-Location $npmAuditDir
    npm install --package-lock-only --ignore-scripts 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
    npm audit 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
    Set-Location "${TOOLS}\node"
} else {
    Write-DateLog "npm: Supply chain security audit disabled - skipping npm audit." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"
}

Write-DateLog "Node installation done." 2>&1 | ForEach-Object{ "$_" } >> "C:\log\npm.txt"

$TOOL_DEFINITIONS += @{
    Name = "box-js"
    Category = "Files and apps\JavaScript"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\JavaScript\box-js (is a utility to analyze malicious JavaScript files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command box-js --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = "dfirws-install.ps1 -Node"
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\node\box-js.cmd"
            Expect = "text"
        }
    )
    FileExtensions = @(".js")
    ContextMenu = @(
        @{
            Extension = ".js"
            Name      = "box-js (results to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\node\box-js.cmd --preprocess --no-kill --no-shell-error --timeout 60 --prepended-code default --output-dir C:\Users\WDAGUtilityAccount\Desktop\readwrite $args[0]')
        }
    )
    Tags = @("malware-analysis", "javascript", "dynamic-analysis", "deobfuscation")
    Notes = "A tool for studying JavaScript malware."
    Tips = "Emulates JScript and WScript malware and logs dropped files, URLs, shell commands and ActiveX use. Use --loglevel debug when a sample exits early, --no-kill to continue past errors and --timeout to give long sleeps a chance."
    Usage = "box-js <sample.js> --prepended-code default --output-dir <dir>"
    SampleCommands = @(
        "box-js sample.js --output-dir output"
        "box-js sample.js --prepended-code default --output-dir output"
    )
    SampleFiles = @()
    Dependencies = @("nodejs")
    Homepage = "https://github.com/CapacitorSet/box-js#readme"
    Vendor = "CapacitorSet"
    License = "MIT"
    LicenseUrl = "https://github.com/CapacitorSet/box-js/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "deobfuscator"
    Category = "Files and apps\JavaScript"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\JavaScript\deobfuscator (synchrony).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command synchrony --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\node\synchrony.cmd"
            Expect = "text"
        }
    )
    FileExtensions = @(".js")
    ContextMenu = @(
        @{
            Extension = ".js"
            Name      = "synchrony (deobfuscate)"
            Command   = (New-ExplorerCommand 'C:\Tools\node\synchrony.cmd deobfuscate $args[0] -o synchrony-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).js')
        }
    )
    Tags = @("javascript", "deobfuscation", "malware-analysis")
    Notes = "javascript-obfuscator cleaner & deobfuscator"
    Tips = "Cleans output from javascript-obfuscator (string arrays, control flow flattening, dead code). Run js-beautify on the result for readability, then box-js to observe behaviour."
    Usage = "synchrony deobfuscate <file.js> -o <output.js>"
    SampleCommands = @(
        "synchrony deobfuscate sample.js -o clean.js"
    )
    SampleFiles = @()
    Dependencies = @("nodejs")
    Homepage = "https://github.com/relative/synchrony#readme"
    Vendor = "relative"
    License = "GPL-3.0-only"
    LicenseUrl = "https://github.com/relative/synchrony/blob/master/LICENSE.md"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "docsify-cli"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".md", ".html")
    ContextMenuSkipReason = "Builds documentation from a configured project."
    Tags = @("documentation", "markdown")
    Notes = "A magical documentation generator."
    Tips = "Serves a folder of Markdown as a website; handy for reading documentation repositories or your own notes in the sandbox browser."
    Usage = "docsify serve <docs folder>"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("nodejs")
    Homepage = "https://github.com/docsifyjs/docsify-cli#readme"
    Vendor = "docsifyjs"
    License = "MIT"
    LicenseUrl = "https://github.com/docsifyjs/docsify-cli/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "jsdom"
    Category = "Files and apps\JavaScript"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\JavaScript\jsdom (opens README in Notepad++).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command notepad++.exe C:\Tools\node\node_modules\jsdom\README.md"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\node\node_modules\jsdom\package.json"
            Expect = "text"
        }
    )
    FileExtensions = @(".html", ".htm", ".js")
    ContextMenuSkipReason = "Library used from scripts or other applications."
    Tags = @("javascript", "parsing")
    Notes = "jsdom is a pure-JavaScript implementation of many web standards, notably the WHATWG DOM and HTML Standards, for use with Node.js. In general, the goal of the project is to emulate enough of a subset of a web browser to be useful for testing and scraping real-world web applications."
    Tips = "Use jsdom in Node scripts to emulate a browser DOM when stepping through malicious JavaScript that expects document and window objects. box-js is the packaged alternative for WScript samples."
    Usage = "node -e `"const {JSDOM} = require('jsdom'); const dom = new JSDOM('<p>hi</p>'); console.log(dom.window.document.body.textContent)`""
    SampleCommands = @(
        "cd C:\Tools\node; node -e `"const {JSDOM} = require('jsdom'); console.log(new JSDOM('<p>hi</p>').window.document.body.textContent)`""
    )
    SampleFiles = @()
    Dependencies = @("nodejs")
    Homepage = "https://github.com/jsdom/jsdom#readme"
    Vendor = "jsdom"
    License = "MIT"
    LicenseUrl = "https://github.com/jsdom/jsdom/blob/main/LICENSE.txt"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "LUMEN"
    Category = "Files and apps\Log"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Log\Lumen (Browser-based EVTX Companion).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command `${HOME}\Documents\tools\utils\lumen.ps1"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "lumen.ps1"
            Expect = "text"
        }
    )
    FileExtensions = @(".evtx")
    ContextMenuSkipReason = "A web application where the files are opened in the browser."
    Tags = @("log-analysis", "event-log", "forensics", "visualization")
    Notes = "Your Browser-based EVTX Companion."
    Tips = "Browser based EVTX viewer for quick visual review and filtering of a few logs. Use hayabusa, chainsaw or EventHawk for bulk analysis. Excluded from the Basic profile."
    Usage = "Start from the desktop shortcut (lumen.ps1) and open EVTX files in the browser."
    SampleCommands = @(
        "lumen.ps1"
    )
    SampleFiles = @()
    Dependencies = @("nodejs")
    Homepage = "https://github.com/Koifman/LUMEN"
    Vendor = "Koifman"
    License = "MIT"
    LicenseUrl = "https://github.com/Koifman/LUMEN/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "@marp-team/marp-cli"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\node\marp.cmd"
            Expect = "text"
        }
    )
    FileExtensions = @(".md", ".markdown")
    ContextMenu = @(
        foreach ($extension in @(".md", ".markdown")) {
            @{
                Extension = $extension
                Name      = "Marp (slides as HTML to readwrite)"
                Command   = (New-ExplorerCommand 'C:\Tools\node\marp.cmd $args[0] -o slides-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).html')
            }
        }
    )
    Tags = @("markdown", "office", "documentation")
    Notes = "A CLI interface for Marp and Marpit based converters. Markdown presentations."
    Tips = "Converts Markdown to slide decks (HTML, PDF, PPTX) for presenting findings. Use --html to allow inline HTML and --theme for custom styling."
    Usage = "marp slides.md -o slides.pdf"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @("nodejs")
    Homepage = "https://github.com/marp-team/marp-cli#readme"
    Vendor = "marp-team"
    License = "MIT"
    LicenseUrl = "https://github.com/marp-team/marp-cli/blob/main/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "opencode-ai"
    Category = "Utilities"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @()
    FileExtensions = @(".txt", ".md", ".log", ".json")
    ContextMenuSkipReason = "Interactive session with no default evidence-processing operation."
    Tags = @("ai", "automation", "mcp")
    Notes = "AI coding agent for the terminal with MCP server support. Configured with MCP servers for Ghidra (GhidrAssistMCP), radare2 (r2mcp), and regipy."
    Tips = "MCP servers are disabled by default. Enable them in ~/.config/opencode/opencode.json or local/opencode.json. GhidrAssistMCP requires Ghidra to be running with the plugin enabled."
    Usage = "Run opencode in the terminal. MCP servers extend its capabilities for reverse engineering and registry analysis."
    SampleCommands = @(
        "opencode"
    )
    SampleFiles = @()
    Dependencies = @("nodejs")
    Homepage = "https://www.npmjs.com/package/opencode-ai"
    Vendor = "anomalyco"
    License = "MIT"
    LicenseUrl = "https://www.npmjs.com/package/opencode-ai"
    PythonVersion = ""
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "node"

if (Test-Path -Path "${TOOLS}\Debug") {
    Read-Host "Press Enter to continue"
}

Write-Output "" > "${TOOLS}\node\done"
