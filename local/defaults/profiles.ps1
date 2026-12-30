# Profile definitions for DFIRWS distribution profiles.
# Used by downloadFiles.ps1 to control which tools are downloaded.
#
# Each profile defines:
#   Scripts      - Which build sandbox scripts to run (node, rust, go, msys2)
#   ExcludeTools - Large or optional tools to skip in download scripts
#   ExcludeGitRepos - Git repositories to skip in git.ps1

# $DFIRWS_PROFILES is consumed by downloadFiles.ps1 via dot-sourcing
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param()

$DFIRWS_PROFILES = @{
    "Basic" = @{
        Scripts = @{
            "node"    = $true
            "rust"    = $false
            "go"      = $false
            "msys2"   = $false
        }
        ExcludeTools = @(
            # basic.ps1
            "Ghidra",
            "ClamAV",
            # winget.ps1
            "Autopsy",
            "Burp Suite",
            "QEMU",
            "Google Earth Pro",
            "Obsidian",
            "OpenVPN",
            "Tailscale",
            "Chrome",
            "Firefox",
            "VLC",
            "PuTTY",
            "WireGuard",
            "Foxit PDF Reader",
            "Ruby",
            "VirusTotal CLI",
            # http.ps1
            "Android SDK Platform Tools",
            "Binary Ninja",
            "Neo4j",
            "hashcat",
            "Volatility Workbench 3",
            "Volatility Workbench 2.1",
            "LibreOffice",
            "Elastic Stack (ELK + Beats)",
            "Tor Browser",
            "VeraCrypt",
            "capa Explorer Web",
            "ProcDOT",
            "vscode-cpp",
            "vscode-mermaid",
            "vscode-ruff",
            "NetworkMiner",
            "PolarProxy",
            "Azure CLI",
            # release.ps1
            "Audacity",
            "Zui",
            "ffmpeg",
            "whisper.cpp",
            "cmder",
            "DBeaver",
            "godap",
            "Recaf",
            "4n4lDetector",
            "Dokany",
            "adalanche",
            "Cutter",
            "Fibratus",
            "h2database",
            "Strawberry Perl",
            "zaproxy",
            "YAMAGoya",
            "Velociraptor",
            "fqlite",
            "LogBoost",
            "jadx",
            "vscode-shellcheck",
            "vscode-spell-checker",
            "RLEAPP",
            "VLEAPP",
            "DLEAPP",
            "LAVA",
            "OneDriveExplorer",
            "QELP",
            # release.ps1 - Obsidian plugins (excluded with Obsidian)
            "obsidian-mitre-attack",
            "obsidian-dataview",
            "obsidian-kanban",
            "quickadd",
            "obsidian-calendar-plugin",
            "notebook-navigator",
            "Templater",
            "obsidian-tasks",
            "obsidian-excalidraw-plugin",
            "admonitions",
            "obsidian-timeline",
            # release.ps1 - Fonts
            "Extra Nerd Fonts",
            # node.ps1 (sandbox)
            "LUMEN",
            # install_python_tools.ps1 (sandbox)
            "binary-refinery",
            "jpterm",
            "pyghidra",
            "White-Phoenix",
            "White-Phoenix (venv)",
            "Kanvas",
            "evt2sigma",
            "EventHawk"
        )
        ExcludeGitRepos = @(
            "autopsy_addon_modules"
            "DFIRArtifactMuseum",
            "dictionaries",
            "dfirws-sample-files",
            "EventHawk",
            "IDR",
            "MSRC",
            "fibratus",
            "ICS-OT_wireshark_profiles",
            "MemProcFS.wiki",
            "LeechCore.wiki",
            "libimobiledevice-windows",
            "Trawler",
            "White-Phoenix",
            "EVTX-ATTACK-SAMPLES",
            "cutter-jupyter",
            "cutterref",
            "BlueTuxedo"
        )
    }
    "Full" = @{
        Scripts = @{
            "node"    = $true
            "rust"    = $true
            "go"      = $true
            "msys2"   = $true
        }
        ExcludeTools = @()
        ExcludeGitRepos = @()
    }
}
