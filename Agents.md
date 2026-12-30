# Agents.md - DFIRWS Project Architecture

This document describes the architecture of the DFIRWS (DFIR in Windows Sandbox) project for AI agents working on the codebase.

## Overview

DFIRWS creates a comprehensive forensic investigation and incident response toolkit that runs in isolated Windows Sandbox environments. The project uses a multi-phase pipeline:

1. **Download phase** (host, online) - Downloads and organizes 400+ tools
2. **Build sandboxes** (temporary, online) - Compile/install tools needing build environments
3. **Final analysis sandbox** (offline) - Isolated DFIR workstation with all tools ready

**Critical constraint**: The final analysis sandbox runs **offline** (no network). All tools must be fully installed or have their files available before the sandbox starts.

## Directory Structure

```text
dfirws/
├── downloadFiles.ps1              # Main entry point - orchestrates all downloads
├── createSandboxConfig.ps1        # Creates .wsb files from templates
├── dfirws-config.ps1.template            # Template for API keys (GitHub, MaxMind)
│
├── resources/
│   ├── download/                  # Download scripts (one per source category)
│   │   ├── common.ps1             # Shared download functions
│   │   ├── basic.ps1              # Core tools: 7-Zip, Java, Python, .NET
│   │   ├── http.ps1               # ~50 tools via direct HTTP download
│   │   ├── release.ps1            # ~120 tools from GitHub releases
│   │   ├── git.ps1                # ~60 git repository clones
│   │   ├── winget.ps1             # ~26 winget packages
│   │   ├── enrichment.ps1         # Threat intel data (MaxMind, YARA, etc.)
│   │   ├── python.ps1             # Launches Python build sandbox
│   │   ├── rust.ps1               # Launches Rust build sandbox
│   │   ├── go.ps1                 # Launches Go build sandbox
│   │   ├── node.ps1               # Launches Node build sandbox
│   │   ├── zimmerman.ps1          # Launches Zimmerman sandbox (Eric Zimmerman's .NET forensic tools)
│   │   ├── didier.ps1             # Didier Stevens tools
│   │   ├── kape.ps1               # KAPE metadata (KAPE is updated in the Zimmerman sandbox)
│   │   ├── msys2.ps1              # MSYS2 build environment
│   │   └── visualstudiobuildtools.ps1
│   │
│   ├── knowledge/                 # Artifact knowledge base (YAML), copied to enrichment\knowledge
│   └── templates/                 # Windows Sandbox XML templates
│       ├── dfirws.wsb.template              # Final analysis sandbox (offline)
│       ├── network_dfirws.wsb.template      # Analysis sandbox (online variant)
│       ├── generate_venv.wsb.template       # Python build sandbox
│       ├── generate_golang.wsb.template     # Go build sandbox
│       ├── generate_rust.wsb.template       # Rust build sandbox
│       ├── generate_node.wsb.template       # Node build sandbox
│       ├── generate_msys2.wsb.template      # MSYS2 setup sandbox
│       ├── generate_freshclam.wsb.template  # ClamAV DB update sandbox
│       └── generate_zimmerman.wsb.template  # Zimmerman tools download + map sync sandbox
│
├── setup/
│   ├── shared.ps1                 # New-CreateToolFiles function
│   ├── start_sandbox.ps1          # Runs inside final sandbox at boot
│   ├── install/
│   │   ├── install_python_tools.ps1  # Runs inside Python build sandbox
│   │   ├── install_rust_tools.ps1    # Runs inside Rust build sandbox
│   │   ├── install_golang_tools.ps1  # Runs inside Go build sandbox
│   │   ├── install_node.ps1          # Runs inside Node build sandbox
│   │   └── install_zimmerman.ps1     # Runs inside Zimmerman sandbox
│   └── utils/
│       ├── dfirws-install.ps1     # On-demand installer (40+ switches, -List shows them)
│       ├── findtool.ps1           # Searches tools_*.json by words, tag, extension or file (-Json for scripts)
│       ├── evidence-type.ps1      # Recognizes files from their first bytes and name (no parsing)
│       └── Invoke-Investigation.ps1  # "dfirws - Investigate" for files and folders
│
├── mount/                         # Mapped into sandbox as read-only
│   ├── Tools/                     # Extracted tool binaries
│   ├── git/                       # Cloned repositories
│   └── venv/                      # Python virtual environments
│
├── downloads/                     # Download cache
│   └── dfirws/                    # Generated metadata files
│       ├── tools_*.json           # Tool metadata per source
│       ├── verify_*.ps1           # Auto-generated verification scripts
│       ├── install_*.ps1          # Auto-generated install scripts
│       ├── right_click_*.reg      # Auto-generated context menu fragments
│       ├── dfirws_folder_*.ps1    # Auto-generated shortcut scripts (fallback)
│       └── shortcuts.zip          # Desktop and Start menu shortcuts of all tools
│
├── enrichment/                    # Threat intel data (read-only in sandbox)
├── local/                         # User config (mapped into sandbox)
│   └── defaults/                  # Default configs shipped with project
├── scripts/
│   ├── generate-tools-docs.py     # Generates wiki from tools_*.json
│   ├── validate-tool-metadata.ps1 # Lints TOOL_DEFINITIONS metadata (CI runs it with -Strict)
│   ├── update-tool-metadata.ps1   # Fills empty Homepage/Vendor/License fields
│   ├── Get-DotNetToolVersions.ps1 # Reports which .NET runtime each downloaded tool needs
│   ├── Get-JavaToolVersions.ps1   # Reports which Java version each jar (and Ghidra) needs
│   ├── Get-PythonToolVersions.ps1 # Reports which Python versions each venv and project can move to
│   ├── Invoke-SandboxTest.ps1     # Runs tests in a sandbox that stays open (wsb exec)
│   └── lib/
│       ├── Get-ToolDefinitionAst.ps1  # Shared static AST parser (never executes scripts)
│       ├── SandboxLock.ps1        # Lock shared by downloadFiles.ps1 and Invoke-SandboxTest.ps1
│       └── SandboxTest.ps1        # Functions for Invoke-SandboxTest.ps1
├── tests/
│   ├── changelog.Tests.ps1        # Pester tests for changelog.ps1 (runs in CI)
│   ├── tool-files.Tests.ps1       # Pester tests for generated files (runs in CI)
│   ├── tool-pages.Tests.ps1       # Checks that the tool pages match the definitions (runs in CI)
│   └── validate-tool-metadata.Tests.ps1  # Pester tests for the metadata validator
└── setup/mkdocs/                  # MkDocs site for tool documentation
```

## How Downloads Work

### Download Scripts (resources/download/*.ps1)

Each script follows the same pattern:

1. Source `common.ps1` for shared functions
2. Initialize `$TOOL_DEFINITIONS = @()`
3. Download tools using helper functions:
   - `Get-FileFromUri` - HTTP download with etag caching
   - `Get-GitHubRelease` - GitHub release asset download (checks the SHA256 against the digest GitHub publishes for the asset, or a `.sha256`/`checksums.txt` file in the release, when one exists)
   - `Get-DownloadUrlFromPage` - regular expression URL extraction from web pages
4. Extract/organize into `mount/Tools/` or `downloads/`
5. Add `$TOOL_DEFINITIONS += @{ ... }` entry for each tool
6. Call `New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "name"`

### TOOL_DEFINITIONS Entry Format

Every tool has a standardized metadata entry:

```powershell
$TOOL_DEFINITIONS += @{
    Name = "tool-name"
    Homepage = "https://..."
    Vendor = "author"
    License = "MIT License"
    LicenseUrl = "https://..."
    Category = "Category\Subcategory"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Category\tool.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command tool --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{ Type = "command"; Name = "tool.exe"; Expect = "PE32" }
    )
    FileExtensions = @(".ext1", ".ext2")
    ContextMenu = @(              # Optional right-click menu entries
        @{
            Extension = ".ext1"   # "." prefixed extension or "*" for all files
            Name      = "tool (action)"
            Command   = "pwsh.exe -NoExit -Command tool '%1'"
            Icon      = ""        # Optional
            RequiresInstall = ""  # Optional: dfirws-install.ps1 switch name, e.g. "Wireshark"
        }
    )
    Tags = @("tag1", "tag2")
    Notes = "Description of the tool."
    Tips = "Usage tips."
    Usage = "How to use."
    SampleCommands = @("tool --help")
    SampleFiles = @()
    Dependencies = @()          # High-level deps: "msys2", "dotnet10", "Ghidra", etc.
    PythonVersion = $PYTHON_DEFAULT  # Only for Python tools
}
```

### New-CreateToolFiles (setup/shared.ps1)

This function processes TOOL_DEFINITIONS and generates:

- `verify_<source>.ps1` - Verification commands for each tool
- `install_<source>.ps1` - Installation commands
- `dfirws_folder_<source>.ps1` - Desktop shortcut creation commands, only used when
  `shortcuts.zip` does not match the sandbox (see [Desktop shortcuts](#desktop-shortcuts))
- `tools_<source>.json` - Full metadata export (used for wiki generation)
- `right_click_<source>.reg` - Context menu registry fragments for tools with
  `ContextMenu` entries

The JSON export includes all fields plus `SourceType` (derived from the `-Source` parameter).

Context menu fragments group verbs under
`HKEY_LOCAL_MACHINE\Software\Classes\SystemFileAssociations\<ext>\shell\dfirws`
(or `...\Classes\*\shell\dfirws_all` for `*`) and are imported by
`start_sandbox.ps1` when `WSDFIR_RIGHTCLICK` is `Yes`.

Explorer shows at most 16 entries (verbs and groups together) in one registry
cascade menu and silently drops the rest. Folder (`directory`), all-files
(`*`), `.exe` and `.dll` verbs therefore get one top-level menu per `Group`
(`Directory\shell\dfirws_folder_<Group>`, `*\shell\dfirws_all_<Group>`,
`.exe\shell\dfirws_<Group>`), and
host verification (`Test-ContextMenuSize` in `scripts/lib/Verification.ps1`)
fails when any merged menu, on-demand menus included, has more than 16 entries.

**New tools should set `ContextMenu` whenever they can take a file on the
command line**, with one entry per extension they handle (see
`docs/tool-inclusion-guidelines.md`, section 8). Context menu commands use
full paths (programs started directly by Explorer may lack the sandbox PATH; terminal
verbs reload it with `--reloadEnvironment`) and start in
`Desktop\readwrite`, where tools that write files put their output. Do not use
`;` in commands, because Windows Terminal (`wt.exe`) treats it as a command
separator. Generic menus for all files and folders (Hash, Folder, pwsh,
Copy, Windows metadata, and Hex and Base64 under View) stay in `setup/reg/right-click.reg`.

Entries for tools that are installed on demand set `RequiresInstall` to the
`dfirws-install.ps1` switch name. They are written to
`ondemand_right_click_<source>_<name>.reg` instead, which is not imported at
startup. The matching `Install-<Name>` function in `wscommon.ps1` calls
`Import-OnDemandContextMenu -Name <Name>` after a successful install, so the
menu appears only once the tool exists (and only when the right-click menus
are enabled, recorded by `start_sandbox.ps1` in
`C:\Program Files\dfirws\rightclick-enabled.txt`). For extensions without any
other dfirws menu, `Add-InstallContextMenu` adds "Install <name>: <actions>"
entries at startup, and the import replaces them. Build sandboxes copy these
files back together with `right_click_<source>.reg`.

### Desktop Shortcuts

The `Shortcuts` field is the only source for the **dfirws** folder on the desktop and the
Start menu folders. Never add tool shortcuts to `setup/utils/dfirws_folder.ps1`.
`Update-ShortcutArchive` (in `setup/shared.ps1`) creates all shortcuts on the host at the end
of every `downloadFiles.ps1` run, and with `-ContextMenus`, and saves them in
`downloads\dfirws\shortcuts.zip`. `dfirws_folder.ps1` only unpacks it. If the user name or
the Windows Terminal version differs from the ones in the archive, as in a VM, it runs the
`dfirws_folder_<source>.ps1` scripts instead.

Shortcuts can only use the variables in `$SHORTCUT_VARIABLES` and `${CLI_TOOL}`. A tool
installed on demand has a shortcut named `<Tool> (runs dfirws-install -<Switch>)`, which
`Install-<Switch>` removes with `Remove-InstallerShortcut`. `tests/shortcuts.Tests.ps1`
checks that the names match.

## Build Sandbox Architecture

Tools that need compilation or package installation use temporary build sandboxes.

### Pattern: Download Script + Build Sandbox

```text
resources/download/python.ps1   (host, online)
    │
    ├── Downloads Python installer, uv binary
    ├── Creates generate_venv.wsb from template
    ├── Launches sandbox → runs install_python_tools.ps1
    ├── Waits for mount/venv/default/done signal file
    ├── Copies back from log/dfirws/:
    │   ├── tools_python.json
    │   ├── verify_python.ps1
    │   ├── install_python.ps1
    │   └── dfirws_folder_python.ps1
    └── Cleans up log/dfirws/
```

### Sandbox Template Directory Mappings

Build sandboxes mount directories read-write so the sandbox can write output:

| Host Path | Sandbox Path | Access |
|-----------|-------------|--------|
| `setup/` | `C:\Users\WDAGUtilityAccount\Documents\tools` | Read-only |
| `downloads/` | `C:\downloads` | Read-only |
| `mount/Tools/` | `C:\Tools` | **Read-write** |
| `mount/venv/` | `C:\venv` | **Read-write** |
| `log/` | `C:\log` | **Read-write** |

The final analysis sandbox mounts everything **read-only** except `readwrite/`.

### Copy-Back Pattern

After a build sandbox finishes, the download script copies generated files back:

```powershell
if (Test-Path -Path "${ROOT_PATH}\log\dfirws") {
    Copy-Item "${ROOT_PATH}\log\dfirws\*_python.ps1" "${ROOT_PATH}\downloads\dfirws\" -Force
    Copy-Item "${ROOT_PATH}\log\dfirws\tools_python.json" "${ROOT_PATH}\downloads\dfirws\" -Force
    Remove-Item -Recurse -Force "${ROOT_PATH}\log\dfirws" 2>&1 | Out-Null
}
```

Go, Rust and Node skip their build sandbox when their tools are unchanged, so
the copied-back `right_click_<source>.reg` files can be older than the menu
generator. `downloadFiles.ps1` therefore ends every run with
`Update-ContextMenuFiles` (in `setup/shared.ps1`), which rebuilds every source's
`right_click_*.reg` and `ondemand_right_click_*.reg` from `tools_<source>.json`
on the host. `-ContextMenus` runs only that step. `Get-ContextMenuEntry` and
`Write-ContextMenuFiles` are shared by `New-CreateToolFiles`, this rebuild and
the host verification, so the three always agree.

### Current Build Sandboxes

| Sandbox | Install Script | What It Builds | Build Tools |
|---------|---------------|----------------|-------------|
| generate_venv.wsb | install_python_tools.ps1 | 120+ Python packages via uv | Python, uv |
| generate_rust.wsb | install_rust_tools.ps1 | 5 Rust tools via cargo | Rust, msys2 gcc |
| generate_golang.wsb | install_golang_tools.ps1 | 1 Go tool | Go |
| generate_node.wsb | install_node.ps1 | 7 npm packages | Node.js, npm |
| generate_msys2.wsb | install_msys2.ps1 | MSYS2 environment + pycdc (built from git, static) | msys2 gcc, cmake, pkg-config |
| generate_freshclam.wsb | install_freshclam.ps1 | ClamAV signatures | ClamAV |
| generate_zimmerman.wsb | install_zimmerman.ps1 | Zimmerman tools via Get-ZimmermanTools + `--sync` of EvtxECmd/RECmd/SQLECmd maps, and KAPE via KAPE-EZToolsAncillaryUpdater if `local\kape.zip` exists (keeps .NET 10 off the host) | .NET 10 Desktop runtime |

### Adding a New Build Sandbox

To add a tool that needs compilation:

1. Create `resources/templates/generate_<name>.wsb.template` (copy from existing)
2. Create `setup/install/install_<name>.ps1` (runs inside sandbox)
3. Add launch logic to `resources/download/<name>.ps1` (or existing script)
4. Add copy-back code for generated metadata files
5. The install script should source `shared.ps1` and call `New-CreateToolFiles`

## Final Sandbox (start_sandbox.ps1)

The analysis sandbox runs **offline**. It:

1. Loads config from `C:\local\config.txt`
2. Installs base software from `C:\downloads\` (7-Zip, Java, .NET, etc.)
3. Configures PATH (max 2048 chars on Windows)
4. Copies plugins to user directories (Cutter plugins, etc.)
5. Runs auto-generated install scripts from `downloads/dfirws/`
6. Unpacks the desktop and Start menu shortcuts from `downloads/dfirws/shortcuts.zip`
7. Runs user customization scripts from `local/`

### Key Sandbox Paths

| Path | Contents |
|------|----------|
| `C:\Tools\` | All extracted tool binaries (read-only) |
| `C:\git\` | Cloned Git repositories (read-only) |
| `C:\venv\` | Python virtual environments (read-only) |
| `C:\downloads\` | Installer cache (read-only) |
| `C:\enrichment\` | Threat intel data (read-only) |
| `C:\local\` | User configuration (read-only) |
| `Desktop\readwrite\` | User working directory (read-write) |

## Testing in a Running Sandbox

Use `scripts/Invoke-SandboxTest.ps1` to test changes without a full `-Verify`:
`-Start`, then `-Test menus -Filter "*.evtx*"`, `-Test shortcuts`, `-Test fixtures`
or `-Command "<PowerShell>"`, and `-Stop` when done. It returns the exit code of the
test and prints the output, which is also saved in `tmp\sandbox-test\runs\`.

- `setup/` is mapped live. Restart after changes to tools, `start_sandbox.ps1` or
  registry fragments.
- Only one sandbox can run at a time. Never start one with `wsb` or a `.wsb` file
  directly while `downloadFiles.ps1` runs: its build sandbox then fails and the run
  waits for hours. The script checks this with `tmp\sandbox.lock`.
- `wsb exec` returns no output, and its own exit code is 0 when the command fails.
  `setup/utils/run-sandbox-job.ps1` saves the output inside the sandbox.
- `wsb exec --run-as ExistingLogin` works only while the sandbox window is open.

## Documentation Pipeline

```text
TOOL_DEFINITIONS (PowerShell)
    ↓ New-CreateToolFiles
tools_*.json (JSON metadata)
    ↓ scripts/generate-tools-docs.py
setup/mkdocs/docs/tools/*.md (Markdown)
    ↓ mkdocs build
https://reuteras.github.io/dfirws/tools/ (Published wiki)
```

The `generate-tools-docs.py` script:
- Reads all `tools_*.json` files from `downloads/dfirws/`
- Groups tools by category
- Generates per-category index tables (Tool, Source, Description, Tags, File Extensions)
- Generates individual tool detail pages, with example commands, right-click actions,
  install command, dependencies and Python version

Run `scripts/update-docs.ps1` after `downloadFiles.ps1` when a definition has changed.
`tests/tool-pages.Tests.ps1` runs in CI and fails when a tool has no page, a page has no
tool, or a page does not show the current texts, commands and right-click actions.

## Key Conventions

### Dependencies Field

The `Dependencies` field tracks high-level build/runtime dependencies between components:
- `"msys2"` - Needs gcc/g++ from MSYS2
- `"dotnet8"` / `"dotnet10"` - Needs .NET runtime
- `"Ghidra"` - Needs Ghidra installed
- `"corretto25"` - Needs Java runtime (Amazon Corretto 25)
- `"nodejs"` - Needs Node.js runtime
- `"golang"` - Needs Go runtime
- `"enrichment"` - Needs enrichment databases
- `"Radare2"` - Needs radare2 installed

### PythonVersion Field

Python tools have `PythonVersion = $PYTHON_DEFAULT` (currently 3.11). Tools that have moved to a newer interpreter use `PythonVersion = $PYTHON_UPGRADED` (3.13, or `$PYTHON_DEFAULT` in profiles that exclude `python3.13`). Tools that can't run on the default set it explicitly (e.g. `PythonVersion = "3.13"`).

In `install_python_tools.ps1`, uv tools are installed with `Install-UvTool -Package <spec> [-PythonVersion <ver>] [-With <extras>] [-Name <name>]`. The interpreter for each version comes from `$PYTHON_INTERPRETERS` (3.11 and 3.13 today).

Because uv tool venvs reference the interpreter by absolute path, every version in that table must also be installed by `start_sandbox.ps1` in the final offline sandbox (`python3.exe` = 3.11, `python3.13.exe` = 3.13, both downloaded by `basic.ps1`).

To migrate a tool to a newer Python: add `-PythonVersion $PYTHON_UPGRADED` to its `Install-UvTool` call and set `PythonVersion` in its metadata entry to match, so profiles that exclude the extra interpreter keep the tool on the default. Only tools that can't run on the default should be guarded with `Test-ToolIncludedSandbox -ToolName "python3.13"` and skipped. Check for imports of modules removed from the standard library first (`imp` and `distutils` in 3.12, `cgi` and `imghdr` in 3.13): `Get-PythonToolVersions.ps1` only checks wheels and `Requires-Python`, and `unpy2exe` stays on 3.11 because it imports `imp`.

### Category Field

The `Category` field classifies the tool for wiki navigation and desktop shortcut folder placement. For tools with `Shortcuts`, the category is automatically derived from the first component of the `Lnk` path — the `Category` field must match. For tools with no shortcuts, `Category` is used directly as a fallback.

**Rules:**
- Use only categories from the canonical list below
- Match the exact spelling and capitalisation (case-sensitive)
- For subcategories use a single backslash separator: `Category\Subcategory`
- Do **not** use vendor or author names as categories (e.g. use `Malware Analysis\DidierStevens` as a subcategory). The only exceptions are the top-level `Sysinternals` and `Zimmerman` folders, which are kept because they are widely known

See [docs/categories-and-tags.md](docs/categories-and-tags.md) for the full canonical category list.

### Tags Field

The `Tags` field is an array of lowercase, hyphen-separated strings describing the tool's purpose, capabilities, and context. Tags drive wiki generation and enable filtering.

#### Rules
- All tags must be **lowercase** and **hyphen-separated** (e.g., `malware-analysis`, `pe-analysis`)
- Only use tags from the canonical list below — do not invent new tags without updating this list
- Do **not** use tool names as tags (e.g., `ghidra`, `radare2`, `hayabusa`) — use descriptive tags instead
- CI runs `scripts/validate-tool-metadata.ps1 -Strict`: a category or tag outside docs/categories-and-tags.md, a Category that differs from the shortcut folder, a tool without tags, fewer than 2 or more than 6 tags or an empty Homepage/Vendor/License/LicenseUrl fails the build. So does a download without a definition, a tool with file extensions but no menu (or `ContextMenuSkipReason`), a tool that can be started without `Verify`, and a command line tool without `SampleCommands`, unless it is listed in `scripts/tool-metadata-exceptions.psd1`. Do not add new tools to that file Add new categories or tags to that document in the same change
- Use 2–6 tags per tool; avoid over-tagging. Libraries get `library` and runtimes get `runtime` next to the tags that describe them
- Multiple tags describing the same concept are redundant — pick the most specific one

See [docs/categories-and-tags.md](docs/categories-and-tags.md) for the full canonical tag list (organized by analysis domain, file format, technique, tool type, platform, security area, and enrichment source).

### SourceType Field

Automatically set by `New-CreateToolFiles` from the `-Source` parameter. Maps to display labels in the wiki:

See [docs/categories-and-tags.md](docs/categories-and-tags.md) for the full Source → Wiki Label table.

## MCP Server Integration

opencode-ai is configured with MCP servers for AI-assisted analysis. Config deployed to `~/.config/opencode/opencode.json` during sandbox startup.

| Server | Type | Status | Notes |
|--------|------|--------|-------|
| GhidrAssistMCP | Remote (SSE) | Extension downloaded | Requires Ghidra running with plugin enabled |
| radare2-mcp (r2mcp) | Local (stdio) | Binary downloaded | Known Windows crash issue (#24) |
| regipy MCP | Local (stdio) | Repository cloned + mcp pkg | Uses regipy venv Python |

### MCP Configuration

Default config at `local/defaults/opencode.json` - all servers disabled by default.
Users override by placing `opencode.json` in `local/`.
