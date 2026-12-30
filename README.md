# dfirws: DFIR in Windows Sandbox

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="resources/images/logo-wordmark-dark.svg">
    <img src="resources/images/logo-wordmark-light.svg" alt="dfirws: DFIR in Windows Sandbox" width="430">
  </picture>
</p>

[![GitHub Super-Linter](https://github.com/reuteras/dfirws/actions/workflows/linter.yml/badge.svg)](https://github.com/marketplace/actions/super-linter)

DFIRWS is a solution to do digital forensics and incident response work in a Windows Sandbox. There are many great tools available for DFIR work but it can be time consuming to set up a good environment and keep it updated.

The first part of DFIRWS handles downloads and updates of the included tools. This is handled by the script **downloadFiles.ps1**. The second part is the scripts that starts and configures a Windows Sandbox. Third part of DFIRWS is a collection of scripts to sync the tools to an offline environment.

**Recommendation:** Exclude the folder where you have the dfirws code from your antivirus program. I don't want to have to recommend this but the reason is that AV tools classify some legitimate tools as malware. The choice is yours.

## Table of contents

- [Preparation and requirements](#preparation-and-requirements)
- [Installation and configuration](#installation-and-configuration)
- [Download tools and enrichment data](#download-tools-and-enrichment-data)
- [Usage and configuration of the sandbox](#usage-and-configuration-of-the-sandbox)
  - [Distribution profiles](#distribution-profiles)
  - [Sandbox configuration](#sandbox-configuration)
  - [Right-click menus](#right-click-menus)
- [Usage and configuration of the VM](#usage-and-configuration-of-the-vm)
- [Update tools](#update-tools)

## Preparation and requirements

1. *Programs:* You need to have the programs `winget`, `7-zip`, `git` and `rclone` installed on your computer to be able to use DFIRWS. If you miss any of the tools you can install them with **winget** by typing the following commands assuming you have `winget` installed and working.

```PowerShell
winget install 7zip.7zip
winget install Git.Git
winget install Rclone.Rclone
```

You can't have `curl` as a PowerShell alias to `Invoke-WebRequest` since the scripts uses `curl` to download files. If it's an alias it will fail since `Invoke-WebRequest` doesn't support the same syntax. The `downloadFiles.ps1` script will check if `curl` is an alias and check for the other tools as well.

If you have installed `git` in a non-standard location you have to specify the full path to the file `file.exe` in the configuration dfirws-config.ps1`.

1. *PowerShell:* If you haven't enabled the option to run PowerShell scripts you have to start a Windows Terminal or PowerShell prompt as administrator and run

```PowerShell
Set-ExecutionPolicy -ExecutionPolicy Bypass
```

**Important:** This must be done for both **PowerShell** and **pwsh**.

1. *Windows Sandbox:* The Windows Sandbox feature must be enabled on the host. This is true even if you only like to build and run the DFIRWS tools in a VM. The Sandbox feature is used to build and download tools when you run the **downloadFiles.ps1** script.
You can enable the Sandbox feature by using the **Add and remove Windows features** in Windows and add *Windows Sandbox*. An alternative way is to open a Windows terminal as administrator and run:

```PowerShell
Enable-WindowsOptionalFeature -FeatureName "Containers-DisposableClientVM" -All -Online
```

For more information about Windows Sandbox look at the Microsoft page [Windows Sandbox][wsa].

1. *GitHub token:* You also need a GitHub account to create a GitHub token. If you have a GitHub account you can create a token at [https://github.com/settings/tokens](https://github.com/settings/tokens). Select *Generate new token (Fine grained or classic)*. Give the token a name and change the default expiration. The token doesn't need any added rights.
Remember to save the token in your password manager since you can't get the value again.

The token is needed to avoid problems with rate limiting on GitHub since most of the tools are downloaded from there and you will be blocked otherwise and the downloads will fail.

1. *MaxMind token (optional):* If you like to use MaxMind data you need a token from [https://www.maxmind.com/en/geolite2/signup](https://www.maxmind.com/en/geolite2/signup).

2. *IPinfo token (optional):* If you like to use IPinfo data you need a token from [https://ipinfo.io/signup](https://ipinfo.io/signup).

## Installation and configuration

Start a PowerShell terminal as your regular user and checkout the code from GitHub with the `git` command.

```PowerShell
git clone https://github.com/reuteras/dfirws.git
cd dfirws
```

Create the configuration files for the sandbox by running:

```PowerShell
.\createSandboxConfig.ps1
```

Two different configurations for sandboxes will be created:

- dfirws.wsb - network disabled
- network_dfirws.wsb - network enabled

Next copy the file *dfirws-config.ps1.template* to *dfirws-config.ps1*.

```PowerShell
cp dfirws-config.ps1.template dfirws-config.ps1
```

The file *dfirws-config.ps1* is used by the scripts to specify token for MaxMind and GitHub. If you prefer not to save the GitHub token in *dfirws-config.ps1* file you can enter it manually when you run **downloadFiles.ps1**. Another safer alternative is to use your password manager and enter the cli command to get the token from the password manager. Examples for 1Password are available in the file *dfirws-config.ps1.template*.

The same file selects the speech-to-text models with `$WHISPER_MODELS`. The default is one model for Swedish and one for English and other languages, 1.7 GB in total. Set it to `@()` to download no models. Models that are not listed are removed at the next download with `-Release`.

## Download tools and enrichment data

Before using a sandbox or creating a VM all the tools has to be downloaded and prepared for use in DFIRWS. Sandboxes will be started to run and install packages for Python, bash, Rust, Node.js and more. Since Windows only allows one running Sandbox at the time you have to close any running sandbox before running **downloadFiles.ps1**.

Download programs and prepare them for use by running:

```PowerShell
.\downloadFiles.ps1 -AllTools
```

Enrichment data can be downloaded by running:

```PowerShell
.\downloadFiles.ps1 -Enrichment
```

Enrichment also includes offline artifact knowledge in `C:\enrichment\knowledge` (dfirws notes on new artifacts such as the Windows 11 AIDD DLL inventory, see [resources/knowledge](resources/knowledge/README.md)) and clones of ForensicArtifacts, Artifacts KB, Windows Forensic Artifacts, the Forensics Wiki and dtformats in `C:\enrichment\git`.

ClamAV signatures can be downloaded with freshclam by running:

```PowerShell
.\downloadFiles.ps1 -Freshclam
```

To simplify the download of tools, enrichment data and ClamAV signatures you can run the following command:

```PowerShell
.\downloadFiles.ps1 -AllTools -Enrichment -Freshclam
```

To only update the runtimes, build tools and installers in **basic.ps1**, such as Java, Python and Ghidra, without starting any sandbox you can run:

```PowerShell
.\downloadFiles.ps1 -Basic
```

Every update rebuilds the right-click menu files in `downloads\dfirws` from the tool metadata (`tools_*.json`) at the end, including for build sandboxes that were skipped because their tools were unchanged. The shortcuts on the desktop and in the Start menu are also created then and saved in `shortcuts.zip`, which the sandbox unpacks at startup. To only rebuild the menus and shortcuts, for example after changing the generator in `setup\shared.ps1`, run the following. It takes a few seconds and needs no network or sandbox.

```PowerShell
.\downloadFiles.ps1 -ContextMenus
```

### Verification

Run verification from PowerShell 7 with Pester 5 installed on the host. If needed, install it once with `Install-Module Pester -MinimumVersion 5.0 -Scope CurrentUser`.

```PowerShell
.\downloadFiles.ps1 -Verify                        # Check the existing cache
.\downloadFiles.ps1 -AllTools -VerifyOnSuccess     # Check only after a clean download
.\downloadFiles.ps1 -Verify -SkipFunctionalTests   # Check paths and samples without launching menu commands
.\downloadFiles.ps1 -ShowErrors                    # Review recorded issues
```

`-VerifyOnSuccess` skips verification after download warnings, errors or failures. `-Verify` takes precedence when both switches are supplied. Errors and failures return exit code 1. Warnings and skips alone return 0.

The host checks PowerShell syntax, strict metadata, menu coverage, the Pester suite and generated files for the active profile.

The offline sandbox installs tools, checks commands and file types, checks .NET, Java and Python compatibility, generates the environment report and inspects desktop and Start Menu shortcut targets. It checks Explorer registrations, programs and sample availability.

The host compares menu registry keys and values with the generated tool metadata and flags stale on-demand fragments. If generated file validation fails, verification skips automatic menu launches and continues the other sandbox checks. Automatic launches use local fixtures and selected benign samples. Missing samples produce warnings. Clipboard actions are skipped. A GUI launch check cannot verify what the window displays. ClamAV and YARA scans remain opt-in.

The host prints stage changes and polls `log/verify-progress.txt` every five seconds during sandbox verification. Explorer progress includes the action number, total, extension and tool. Thumbcache Viewer requires a dedicated thumbnail cache at `C:\git\dfirws-sample-files\Thumbcache\Benign\thumbcache_96.db`. A missing cache produces a warning.

Check `log/verify.txt` and `log/verify-summary.json` for results. The same directory contains `metadata-validation.txt`, `menu-coverage.json`, `pester-results.xml`, `pester-output.txt`, `shortcut-results.csv`, `context-menu-results.csv`, `menu-output.txt` and the runtime reports.

#### Faster tests in a running sandbox

`scripts\Invoke-SandboxTest.ps1` keeps one offline sandbox open so that you can repeat tests without a new setup. It uses `wsb.exe`, which is included with Windows Sandbox in current versions of Windows 11.

```PowerShell
.\scripts\Invoke-SandboxTest.ps1 -Start                          # Start and wait for setup
.\scripts\Invoke-SandboxTest.ps1 -Test menus -Filter "*.evtx*"   # Or: shortcuts, fixtures
.\scripts\Invoke-SandboxTest.ps1 -Command "hayabusa.exe help"    # Any PowerShell command
.\scripts\Invoke-SandboxTest.ps1 -Stop
```

The exit code is the exit code of the test. Output is saved in `tmp\sandbox-test\runs`. Changes to scripts in `setup\` are visible at once. Restart the sandbox after changes to tools, `start_sandbox.ps1` or registry files. Without `-InstallAll` on `-Start`, tools that are installed on demand are missing: `menus` accepts that, but `shortcuts` reports their links as failed. Keep the sandbox window open, and stop the sandbox before you run `downloadFiles.ps1`. Run `-Verify` for the complete check.

If you like to cache a local copy of Visual Studio Build Tools you can run. **Important: The Visual Studio Build Tools downloader runs on the host and not in a sandbox!**

```PowerShell
.\downloadFiles.ps1 -VisualStudioBuildTools
```

Personally I run the following command to download everything and cache Visual Studio Build Tools and run the verify code as well.

```PowerShell
.\downloadFiles.ps1 -AllTools -Enrichment -Freshclam -LogBoost -VisualStudioBuildTools -Verify
```

Below is a diagram of the download process of the tools and enrichment data.

```text
downloadFiles.ps1
│
├─[prerequisites]
│   ├── resources\download\common.ps1     (common functions + date logging)
│   ├── dfirws-config.ps1                 (GitHub credentials, paths)
│   │    └── dfirws-config.ps1.template   (fallback)
│   ├── local\defaults\profiles.ps1       (profile definitions: Basic / Full)
│   └── local\profile-config.ps1          (user overrides, if present)
│
├─[profile resolution]  (determines which scripts/tools run)
│   │
│   ├── -DistributionProfile <name>        (CLI flag, highest priority)
│   ├── $DFIRWS_PROFILE                    (from local\profile-config.ps1)
│   └── (none)                             (Full — everything included)
│        │
│        └── active profile controls:
│             ├── $DFIRWS_EXCLUDE_TOOLS     tools skipped in http/release/etc.
│             ├── $DFIRWS_EXCLUDE_GIT_REPOS git repos to skip
│             ├── profileNodeEnabled        enable/disable node.ps1
│             ├── profileRustEnabled        enable/disable rust.ps1
│             ├── profileGoEnabled          enable/disable go.ps1
│             └── profileMsys2Enabled       enable/disable msys2.ps1
│                  │
│                  └── per-script overrides in local\profile-config.ps1:
│                       DFIRWS_PROFILE_NODE / _RUST / _GO / _MSYS2
│                       DFIRWS_EXTRAS  (re-include excluded tools)
│
├─[guard checks]
│   ├── git.exe, rclone.exe, 7z.exe, winget.exe  must be in PATH
│   ├── curl must not be a PS alias  (bypass: -AllowCurlAlias)
│   ├── rclone config touch
│   └── WindowsSandbox must not be running
│
├─[GitHub credentials]  (needed by: -Didier -GoLang -Http -Python -Release)
│   ├── dfirws-config.ps1  GITHUB_USERNAME / GITHUB_TOKEN  (if configured)
│   └── Read-Host prompt   (fallback)
│
├─[download scripts]
│   │
│   ├── resources\download\basic.ps1          -Basic  | always first when toolchains run
│   │    (installers needed by node/go/rust/msys2/python/freshclam/logboost/zimmerman/kape)
│   │
│   ├── resources\download\release.ps1        -Release  | -AllTools
│   │    └── GitHub releases  →  mount\Tools\
│   │
│   ├── resources\download\http.ps1           -Http  | -AllTools
│   │    ├── direct HTTP/HTTPS downloads  →  mount\Tools\  downloads\
│   │    └── VSCode extensions  (skip with -HttpNoVSCodeExtensions)
│   │
│   ├── resources\download\git.ps1            -Git  | -AllTools
│   │    └── git clone/pull repos  →  mount\git\
│   │         (skips repos in $DFIRWS_EXCLUDE_GIT_REPOS)
│   │
│   ├── resources\download\didier.ps1         -Didier  | -AllTools
│   │    └── Didier Stevens tools  →  mount\Tools\
│   │
│   ├── resources\download\winget.ps1         -Winget  | -AllTools
│   │    └── winget install  →  system
│   │
│   ├── resources\download\zimmerman.ps1      -Zimmerman  | -AllTools
│   │    └── [sandbox] .NET 10 + Get-ZimmermanTools + Sync-EZTools  →  mount\Tools\Zimmerman\
│   │         (uses downloads\dotnet10desktop.exe from basic.ps1)
│   │         + KAPE-EZToolsAncillaryUpdater if local\kape.zip exists  →  downloads\KAPE\
│   │
│   ├── resources\download\kape.ps1           -Kape  | -AllTools
│   │    └── requires local\kape.zip, KAPE metadata (-Kape also runs zimmerman.ps1)
│   │
│   ├── resources\download\powershell.ps1     -PowerShell  | -AllTools
│   │    └── PS modules + latest pwsh  →  mount\Tools\
│   │
│   ├── resources\download\node.ps1           -Node  | -AllTools (if profile allows)
│   │    └── Node + npm packages  →  mount\Tools\node\
│   │
│   ├── resources\download\msys2.ps1          -MSYS2  | -AllTools (if profile allows)
│   │    └── MSYS2 + packages  →  mount\Tools\msys2\
│   │
│   ├── resources\download\go.ps1             -GoLang  | -AllTools (if profile allows)
│   │    └── Go toolchain + packages  →  mount\golang\
│   │
│   ├── resources\download\python.ps1         -Python  | -AllTools
│   │    └── Python venvs + packages  →  mount\venv\
│   │
│   ├── resources\download\rust.ps1           -Rust  | -AllTools (if profile allows)
│   │    └── Rust toolchain + cargo crates  →  mount\Tools\
│   │
│   ├── resources\download\freshclam.ps1      -Freshclam  (explicit only)
│   │    └── ClamAV databases  →  downloads\
│   │
│   ├── resources\download\enrichment.ps1     -Enrichment  (explicit only)
│   │    └── threat intel / GeoIP / IOC data  →  enrichment\
│   │
│   └── resources\download\logboost.ps1       -LogBoost  | -AllTools
│        └── LogBoost threat intel  →  downloads\
│             (skipped if "LogBoost" in $DFIRWS_EXCLUDE_TOOLS)
│
├─[optional]
│   └── resources\download\visualstudiobuildtools.ps1   -VisualStudioBuildTools
│
├─[post-download copies]
│   ├── README.md                   →  downloads\
│   ├── resources\images\dfirws.jpg →  downloads\
│   ├── setup\utils\PowerSiem.ps1   →  mount\Tools\bin\
│   └── downloads\done.txt           (timestamp, read by bginfo in sandbox)
│
├─[optional verify]  (-Verify)
│   └── resources\download\verify.ps1
│        └── checks installed tools, runtimes, shortcuts and Explorer menus
│
├─[cleanup]
│   └── Remove  tmp\downloads\  tmp\enrichment\  tmp\mount\  tmp\msys2\
│
└─[log scan]
     ├── log\*  →  scan for "warning" / "error" / "Failed"
     └── report unexpected issues to console
```

### Distribution profiles

DFIRWS supports distribution profiles to control which tools are downloaded. This is useful for standalone or external client installations where you don't need the full tool suite.

Two profiles are available:

- **Full** (default) - Downloads all tools, including all build toolchains (Node.js, Rust, Go, MSYS2) and large optional tools.
- **Basic** - Skips Rust, Go, and MSYS2 toolchains. Keeps Node.js for JavaScript malware analysis. Excludes large optional tools like Autopsy, ELK Stack, Binary Ninja, Neo4j, hashcat, LibreOffice, and others.

To use a profile, pass `-DistributionProfile` to `downloadFiles.ps1`:

```PowerShell
.\downloadFiles.ps1 -DistributionProfile Basic
```

For persistent configuration, copy `local\defaults\profile-config.ps1.template` to `local\profile-config.ps1` and set `$DFIRWS_PROFILE = "Basic"`. You can also override individual toolchain inclusion and add extras (large tools to include despite the profile):

```PowerShell
$DFIRWS_PROFILE = "Basic"
$DFIRWS_EXTRAS = @("Autopsy", "LibreOffice")
```

The `-DistributionProfile` CLI parameter takes precedence over the config file. Explicit switches like `-Rust` or `-Node` always override the profile setting.

## Usage and configuration of the sandbox

### Sandbox configuration

The quickest way to use the DFIRWS is to start a sandbox by clicking on **dfirws.wsb** or running **.\dfirws.wsb** in a PowerShell terminal. The sandbox will start and the tools will be available after a couple of minutes.

![Screen when installation is done](./resources/images/screen.png)

You can use the search field in **explorer** to find the tools you like to use. See example below.

![Search for tools](./resources/images/search.png)

By default the sandbox will have clipboard redirection off as well as secure defaults for other settings. If you like to enable clipboard copy and paste you should change `<ClipboardRedirection>Disable</ClipboardRedirection>` to `<ClipboardRedirection>Enable</ClipboardRedirection>` in the file *dfirws.wsb*. More information about [Windows Sandbox configuration][wsc] by Microsoft.

To customize the sandbox you can copy *local\defaults\config.txt* to *local\config.txt* and change the settings to your liking. The file *local\config.txt* is used by the scripts to specify which tools to install when the sandbox starts. This configuration is only for the sandbox and does not affect the download process by *downloadFiles.ps1*. The difference will be the time it takes to start the sandbox, i.e. running an installer for a program on every start.

Extra tools can be installed in a running **dfirws** sandbox with the script **dfirws-install.ps1**. To list tools that are available to install, with a description and whether they are already installed, run **dfirws-install.ps1 -List** (or **dfirws-install.ps1** without options). To install a tool run **dfirws-install.ps1 -<tool>**.

To find a tool for a task or a file type run **findtool <keyword>**, for example **findtool evtx**, **findtool -Extension .pcap** or **findtool -Tag sigma**. Add **-Detailed** for tips, tags and the homepage. Every word must match, so **findtool deobfuscate javascript** works, and common synonyms are included. Use `findtool -Path 'C:\case\System.evtx'` to see tools and Explorer actions for a file, including any required installation. The file is recognized by its content and name, not only its extension. **-Json** returns the result as JSON for scripts.

Right-click a file or folder and select **dfirws - Investigate** to find out where to start. For a file it shows the type, hashes, Mark of the Web, warnings such as a wrong or double extension, and matching tools. For a folder it groups the files by kind of evidence in a suggested order of work. For Amcache, Prefetch, SRUM, the NTFS change journal, `$MFT` and AIDD it also says what they show and what they do not prove, with sources in `C:\enrichment\knowledge`.

Besides common file types it recognizes artifacts such as registry hives, Prefetch, Recycle Bin records, scheduled tasks, the WMI repository, RDP bitmap cache, `setupapi.dev.log`, IIS logs and the Windows 11 AIDD database. The evidence is not opened or run, and the report is saved in an `investigate-*` folder in **readwrite** that `Open-CaseResults.ps1` lists. The Authenticode signature is not checked, because that can be slow and Windows then parses the untrusted file. Run `Invoke-Investigation.ps1 <file> -CheckSignature` to include it.

Your own Wireshark configuration profiles can be put in *local\wireshark\profiles*, one folder per profile. They are installed together with the profiles that come with **dfirws** when you run **dfirws-install.ps1 -Wireshark**, and a profile there is used instead of a **dfirws** profile with the same name. To only install your own profiles, set `$WSDFIR_WIRESHARK_PROFILES="No"` in *local\config.txt*.

If you like to run your own PowerShell code to customize the **dfirws** sandbox you can copy *local\defaults\customize-sandbox.ps1* to *local\customize.ps1* and modify it. Observe that the latest version of PowerShell will be installed when you start **dfirws** and that version will be used to run the script. Currently this is PowerShell 7.x (the latest release) and some things are different from earlier versions of PowerShell.

More information is available in the [documentation](https://reuteras.github.io/dfirws/). A local copy of the documentation is available by clicking on the **dfirws docs** link on the desktop.

The startup process of the sandbox is illustrated in the diagram below.

```text
dfirws.wsb  (or network_dfirws.wsb)
│
├─[mapped folders, read-only unless noted]
│   ├── setup\              →  C:\Users\WDAGUtilityAccount\Documents\tools\
│   ├── mount\git\          →  C:\git\
│   ├── mount\Tools\        →  C:\Tools\
│   ├── mount\venv\         →  C:\venv\
│   ├── mount\golang\       →  C:\Users\WDAGUtilityAccount\go\
│   ├── downloads\          →  C:\downloads\
│   ├── enrichment\         →  C:\enrichment\
│   ├── local\              →  C:\local\
│   ├── readonly\           →  Desktop\readonly\   (read-only)
│   └── readwrite\          →  Desktop\readwrite\  (read-write)
│
└─[LogonCommand]
   └── setup\start_sandbox.ps1
        │
        ├── setup\wscommon.ps1          (common functions)
        │
        ├─[config]
        │   ├── C:\local\config.txt           (if present)
        │   └── C:\local\defaults\config.txt  (fallback)
        │        │
        │        ├── WSDFIR_NOTEPAD        Yes/No
        │        ├── WSDFIR_NEOVIM         Yes/No
        │        ├── WSDFIR_TEXT_EDITOR    notepad_plus_plus | nvim
        │        ├── WSDFIR_VSCODE_*       Yes/No  (PowerShell/C/Python/
        │        │                                   Spell/Mermaid/Shellcheck/
        │        │                                   ruff/YARA extensions)
        │        ├── WSDFIR_WIRESHARK_PROFILES Yes/No
        │        ├── WSDFIR_SYSMON         Yes/No
        │        ├── WSDFIR_SYSMON_CONF    path to sysmonconfig.xml
        │        ├── WSDFIR_RIGHTCLICK     Yes/No
        │        ├── WSDFIR_CLASSIC_MENU   Yes/No
        │        ├── WSDFIR_REPORT         Yes/No
        │        ├── WSDFIR_DARK           Yes/No
        │        ├── WSDFIR_HIDE_TASKBAR   Yes/No
        │        ├── WSDFIR_START_MENU     Yes/No
        │        ├── WSDFIR_OHMYPOSH       Yes/No
        │        ├── WSDFIR_OHMYPOSH_CONFIG path to .omp.json
        │        └── WSDFIR_FONT_NAME/FULL_NAME
        │
        ├─[base installs]
        │   ├── 7-Zip
        │   ├── PSDecode module
        │   ├── PowerShell 7 (GitHub zip, linked into Program Files)
        │   ├── Java (Corretto)
        │   ├── Python 3
        │   ├── Visual C++ Redistributable
        │   └── .NET 8 / 9 / 10
        │
        ├─[optional installs]  (controlled by config.txt)
        │   ├── Notepad++       (WSDFIR_NOTEPAD=Yes)
        │   └── Neovim          (WSDFIR_NEOVIM=Yes)
        │
        ├─[environment config]
        │   ├── OhMyPosh
        │   ├── IrfanView
        │   ├── Windows Terminal  (from C:\Tools)
        │   ├── Registry settings  (reg\registry.reg)
        │   ├── PowerShell profile
        │   │    ├── C:\local\Microsoft.PowerShell_profile.ps1
        │   │    └── C:\local\defaults\Microsoft.PowerShell_profile.ps1
        │   ├── Text editor associations  (WSDFIR_TEXT_EDITOR)
        │   ├── Right-click menus  (WSDFIR_RIGHTCLICK=Yes)  
        │   ├── Date/time format  (ISO 8601)
        │   ├── Dark theme        (WSDFIR_DARK=Yes)
        │   ├── Wallpaper
        │   ├── Hide taskbar      (WSDFIR_HIDE_TASKBAR=Yes)
        │   ├── Firewall disabled
        │   └── PATH  (C:\Tools\*  C:\git\*  C:\venv\bin  etc.)
        │
        ├─[tool config]
        │   ├── Graphviz
        │   ├── Cutter plugins   (from C:\git)
        │   ├── BeaconHunter / IDR
        │   ├── Jupyter notebooks + config
        │   ├── Zimmerman tools  (iisGeolocate + GeoLite2 DB if present,
        │   │                     RegistryExplorer, ShellBagsExplorer,
        │   │                     TimelineExplorer)
        │   ├── geolocus DB      (from C:\enrichment, if present)
        │   ├── mvt IOCs         (from C:\venv\iocs\mvt, if present)
        │   ├── opencode-ai config
        │   │    ├── C:\local\opencode.json
        │   │    └── C:\local\defaults\opencode.json
        │   ├── opencode-ai skills
        │   │    ├── C:\local\opencode-skills\
        │   │    └── C:\local\defaults\opencode-skills\
        │   ├── .zshrc
        │   │    ├── C:\local\.zshrc
        │   │    └── C:\local\defaults\.zshrc
        │   └── Desktop shortcuts  (jupyter, dfirws docs, Windows Terminal,
        │                           dfirws tools folder)
        │
        ├─[customization]  (Sandbox only, skipped when run in VM)
        │   ├── C:\local\customize.ps1            (if present)
        │   ├── C:\local\customise.ps1             (alternate spelling)
        │   └── C:\local\defaults\customize-sandbox.ps1  (fallback)
        │
        └─[optional]
            └── Sysmon  (WSDFIR_SYSMON=Yes, config: WSDFIR_SYSMON_CONF)
```

### Right-click menus

When `WSDFIR_RIGHTCLICK` is `Yes` (the default) the sandbox adds a **dfirws** submenu to the right-click menu of the file types the tools handle, for example `.evtx`, `.lnk`, `.pdf`, Office files, `.msg`, `.pst`, `.msi` and `.pcap`. Set `WSDFIR_CLASSIC_MENU` to `No` to keep the Windows 11 menu, where the entries are under **Show more options**. Terminal entries start in *Desktop\readwrite* and tools that write files put their output there.

Tool entries follow the selected profile. Groups appear when at least one action is available. Most file types keep a single list of actions.

| Menu | Actions |
| --- | --- |
| **dfirws - all files: …** | One menu each for Identify, View, Binary analysis, Strings and hashes, Scan, Windows metadata and Copy |
| **dfirws - PE (EXE)** | Headers and imports, Signatures and resources, Managed code, Extract |
| **dfirws - PE (DLL)** | Headers and imports, Signatures and resources, Managed code, FLOSS |
| **dfirws - Folder: …** | One menu each for Inventory, Hashes and duplicates, File types and metadata, Event logs, Scan, Disk and filesystem, Browser artifacts, Windows artifacts and Mobile forensics |

Explorer shows at most 16 entries in one of these menus, so the all-files and folder actions have one top-level menu per group instead of a single menu with submenus. To inspect a renamed executable, use **dfirws - all files: Binary analysis**. To copy a digest, use **Hash → Copy to clipboard**. **dfirws - Hash** calculates individual hashes or all five at once. **dfirws - Folder: Inventory** and **dfirws - Folder: Hashes and duplicates** export a recursive inventory, SHA256 manifest or duplicate groups to timestamped CSV files in `Desktop\readwrite`. Reports include byte counts and UTC modification times. Files with matching SHA256 values appear together in duplicate reports.

For a combined report, use **dfirws - Folder: Inventory → Triage folder**. It hashes each file once and saves `inventory.csv`, `sha256.csv`, `duplicates.csv`, and `run.json` together in a timestamped `folder-triage-*` directory under `Desktop\readwrite`. The console prints the output path. The manifest records the input folder, UTC start time, file and duplicate counts, and report names.

For text, log and CSV files with indicators, use **Indicators → Extract IPs, domains, URLs and hashes** in the file type's dfirws menu. It refangs `hxxp`, `[.]`, `[:]` and `[@]`, and saves each IPv4 or IPv6 address, domain, URL, email address and MD5, SHA1, SHA256 or SHA512 hash once to `indicators.csv`, with its count, first line and, for addresses, whether it is public, private or reserved. Domains are checked against the public suffix list, so file names such as `kernel32.dll` are left out.

**Extract and enrich offline** also adds country, city and ASN from the MaxMind (or IPinfo) databases, marks IPv4 addresses found in the Tor exit, VPN, data center, crawler and other IP lists in `C:\enrichment\git`, and matches values against the signature-base, Volexity and SecurityScorecard indicator sets. Nothing is sent over the network, and `indicators.log` lists the sources that were used or missing. Each run is saved in an `indicators-*` directory under `Desktop\readwrite` and appears in `Open-CaseResults.ps1`. From the terminal, run `Export-IndicatorRun.ps1 <file> [-Enrich]`.

For event logs, use **evtx_dump (JSONL to readwrite)** on an EVTX file. It saves `events.jsonl`, `export.log`, and `run.json` in an `evtx-export-*` directory. Run `Open-CaseResults.ps1` from the DFIRWS terminal to open a local index of folder triage and EVTX runs under `Desktop\readwrite`. Use `-Root <directory>` to browse a different results directory. Reopen the index through the command to refresh it.

Use **EvtxECmd (Open in Timeline Explorer)** on an EVTX file to export `events.csv` and open it in Timeline Explorer. **EvtxECmd (CSV to readwrite)** saves the same CSV run for later review. The case index links to the CSV and parser log.

Add a dated note from the DFIRWS terminal with `Add-CaseRunNote.ps1 -Run '<run folder path>' -Note 'Reviewed 08:00–09:00 UTC'`. Notes are saved as plain text in the run folder and appear under **Run notes** when you refresh the case index.

Use `resources\contrib\evtx\Export-HostEvtx.ps1` on a computer in the network to collect event logs from it or from remote hosts, and `Invoke-EvtxBaseline.ps1` in the sandbox to compare captures against a known-good image and review what is new in `summary.html`: Hayabusa findings, event types, programs, services, scheduled tasks and accounts. See [EVTX golden-image baselines](docs/evtx-baselines.md) for versioning and distribution through contrib sync.

**Windows metadata** shows file times, permissions, Authenticode information, alternate streams and Mark of the Web. **View** includes the first 256 bytes in hex and Base64 for files up to 1 MiB. **Copy** puts the filename or full path on the clipboard. **dfirws - Folder: File types and metadata** can export a recursive stream inventory. These actions report what the sandbox can see. A mapped folder may hide NTFS streams, so a missing Zone.Identifier does not establish that the original file lacked one.

Audio and video files, including `.m4a`, `.opus`, `.amr` and `.webm`, have actions for metadata, conversion to WAV and a spectrogram. Convert a recording to WAV if Audacity cannot open it. A spectrogram can show edits, silence and hidden signals.

**Whisper** transcribes speech in audio and video files offline. Choose Swedish, English or automatic language detection. Each run saves `transcript.txt`, `transcript.srt` with times, and a log, and is listed in Case Results. The transcript can miss speech and contain words that were never said, so check it against the recording. Parts without detected speech are skipped. To include them, run `Invoke-Transcription.ps1 sv <file> -AllAudio`.

Audacity opens audio files, and Recaf and Bytecode Viewer inspect Java artifacts. Installing Foxit Reader or PDFStreamDumper adds the corresponding PDF actions. PDFStreamDumper extracts objects to a new directory in `Desktop\readwrite`.

Folder reports also cover extension counts and sizes, empty files and directories, and a text tree of relative paths. ExifTool can export recursive metadata, list detected types or flag possible extension mismatches. Treat mismatches as leads because formats can share a container or use several valid suffixes. Sigcheck inventories signatures offline with revocation checks disabled. Hayabusa and Chainsaw process folders of event logs.

Choose **Browser artifacts** on a Chromium profile for HindSight or on a collection for forensic-webhistory. **Mobile forensics** takes an extracted Android or iOS filesystem. **Windows artifacts** expects a folder containing a Defender database or a Windows Search index. **Event logs** includes APT-Hunter, whose dependencies are installed during the Python build.

Use **Disk and filesystem** to open a collection in Dissect or extract features recursively. Select an NTFS partition image for INDXRipper. Whole disks require an offset on the command line. The bodyfile actions for MFT, EVTX, LNK and Prefetch save timeline input under `Desktop\readwrite`.

Use the file menus to inspect disk partitions, export MFT and USN records, run registry plugins, check Office encryption and examine email headers. QEMU image information and VLC playback appear after installing the respective applications with `dfirws-install.ps1`.

File-specific actions include read-only SQLite inspection, archive listing and integrity checks, JSON and CSV inspection, media metadata, QR decoding and exports to Markdown, JSONL or PCAPNG. YARA scans appear for available Forge core and extended rules. A folder scan always saves its result, also without matches, and is listed in Case Results. The status is `Partial` if some files could not be scanned. ClamAV scans appear after installation.

Regenerate the tool files with `downloadFiles.ps1` and start a fresh sandbox after updating menus. To check them in a running sandbox, run:

```powershell
& "$HOME\Documents\tools\utils\test-context-menus.ps1" -Run
```

Use `-CheckSamples` in place of `-Run` to check local sample availability without launching menu actions. The [coverage report](docs/tool-inclusion-guidelines.md#reviewing-explorer-coverage) lists actions and pending reviews by source and category. The checker follows nested menus and skips clipboard writes. Use `-Filter "Managed code"` to check a single group. It tests available actions with local fixtures and samples from [dfirws-sample-files](https://github.com/reuteras/dfirws-sample-files) and writes `Desktop\readwrite\context-menu-test\<time>\results.csv`. The files the tools create go to `output\` in the same folder. Remove `Desktop\readwrite\context-menu-test` to clean up after testing.

**Report problems with the right-click menus as [issues](https://github.com/reuteras/dfirws/issues).** Please include:

- The file extension and the name of the menu entry
- What happened: error message, the text in the terminal window or a screenshot. Say if nothing happened at all
- What you expected to happen
- A sample file or a link to one, if you can share it (otherwise its type, size and where it came from)
- Your `WSDFIR_RIGHTCLICK` and `WSDFIR_CLASSIC_MENU` settings and the distribution profile you use
- The date of your last `downloadFiles.ps1` run, or the dfirws commit you use
- If you ran the test script: the row from *results.csv* and the matching log file

## Usage and configuration of the VM

You can create a VM with the dfirws tools installed by running **.\createVM.ps1**. Currently only VMWare Workstation is supported on Windows x64. The script will download the Windows 11 Enterprise ISO from Microsoft and create a VM with the tools installed. The VM will be created in the root folder of the checked out repository. The license for Windows 11 Enterprise is valid for 90 days. The VM will be created with the following settings:

- The VM will be created with 4 cores and 16 GB of memory.
- The VM will be created with a 300 GB sparse disk (space is not preallocated).
- The VM will be created with a NAT network adapter.
- The VM will be created with a user named *dfirws* with password *password*.

You can change the settings by copying *local\default\variables.pkr.hcl* to *local\variables.pkr.hcl* and modify the settings to your liking. You can for example change setting for autounattend to change the default keyboard to US (Swedish is the default).

**Important:* The VM isn't hardened in any way and should only be used in an isolated environment.

Currently there is no way to update the tools in the VM. You have to delete the VM and run **.\createVM.ps1** again.

Below is a diagram of the installation process of the VM. The process is similar to the sandbox but with some differences. The installation process is more time consuming than the sandbox since it has to install Windows and all the tools from scratch. The installation process is also more complex since it has to handle the installation of Windows and the tools in a more manual way than the sandbox. The installation process is designed to be modular and customizable. You can change the configuration and installation process by modifying the scripts and configuration files.

```text
createVM.ps1
│
├─[1] DOWNLOAD PHASE  (skip: -NoDownload)
│  └── Invoke-WebRequest  →  curl download  →  iso\<filename>.iso
│
├─[2] VM CREATE PHASE  (skip: -NoCreateVM)
│  │
│  ├── resources\vm\windows_11.pkr.hcl.default  →  tmp\windows_11.pkr.hcl
│  │
│  └── packer build tmp\windows_11.pkr.hcl
│       │
│       ├─[floppy a:\]  Autounattend.xml  FirstLogonCommands
│       │   ├── fixnetwork.ps1
│       │   ├── microsoft-updates.bat
│       │   ├── Add-MpPreference exclusions  (\\vmware-host\Shared Folders\dfirws\)
│       │   │                                (\\vmware-host\Shared Folders\readonly\)
│       │   │                                (\\vmware-host\Shared Folders\readwrite\)
│       │   │                                (C:\Tools  C:\git  C:\downloads)
│       │   │                                (C:\enrichment  C:\venv)
│       │   ├── disable-screensaver.ps1
│       │   └── win-updates.ps1
│       │
│       ├─[provisioner] enable-rdp.bat
│       ├─[restart]
│       ├─[provisioner] install-vm-guest-tools.bat  →  vm-guest-tools.ps1
│       ├─[restart]
│       ├─[provisioner] set-powerplan.ps1
│       ├─[provisioner] compile-dotnet-assemblies.bat
│       ├─[provisioner] set-winrm-automatic.bat
│       └─[snapshot]    "Installed"
│
├─[3] INSTALL PHASE  (skip: -NoInstall)
│  │
│  ├── resources\vm\prepare_zip_files.ps1
│  │    └── 7z  →  tmp\git.zip  tmp\tools.zip  tmp\venv.zip
│  │
│  └── resources\vm\install_dfirws_in_vm.ps1
│       ├── vmrun addSharedFolder  dfirws (readonly, removed later)
│       ├── vmrun addSharedFolder  readonly (readonly)
│       ├── vmrun addSharedFolder  readwrite (writable)
│       ├── resources\vm\copy_files_to_vm.ps1
│       │    ├── setup\wscommon.ps1
│       │    ├── Copy  downloads\  enrichment\  local\
│       │    ├── 7z extract  git.zip  tools.zip  venv.zip  →  C:\
│       │    └── Copy  setup\*  →  ~\Documents\tools\
│       ├─[snapshot]  "DFIRWS copied"
│       ├── resources\vm\run_start_sandbox.ps1
│       │    └── setup\start_sandbox.ps1  (elevated)
│       └─[snapshot]  "DFIRWS installed"
│
├─[4] CUSTOMIZE PHASE  (skip: -NoCustomize)
│  └── resources\vm\run_customize-vm.ps1
│       ├── local\customize-vm.ps1           (if present)
│       └── local\defaults\customize-vm.ps1  (fallback)
│       └─[snapshot]  "DFIRWS customized"
│
└─[5] CLEANUP
     ├── vmrun start  →  wait for IP
     ├── vmrun removeSharedFolder  dfirws
     ├── vmrun stop
     ├── Remove  tmp\windows_11.pkr.hcl  tmp\git.zip  tmp\tools.zip
     │           tmp\venv.zip  tmp\<iso>
     └─[snapshot]  "DFIRWS ready"
```

## Update tools

Update scripts used to create the sandbox (i.e. this code) by running `git pull` and then update the tools by running **.\downloadFiles.ps1** again with the desired parameters. You can also opt to only update parts of the included tools. To update Python tools run:

```PowerShell
.\downloadFiles.ps1 -Python
```

To see available options run **Get-Help .\downloadFiles.ps1**.

## TODO

- Add a Profile that tries to exclude tools flagged by Windows Defender and other antivirus as malware.
- Update documentation with more information about the tools included.
- Look at adding more configuration of the tools in the sandbox, e.g. disable some first usage popups and other things that takes time to click through when you start the apps in the sandbox since the sandbox is reset to a clean state on every start.
- Investigate adding a script to update the tools in the VM. Currently you have to delete the VM and create a new one to get updated tools.
- Describe the offline use case and how to sync tools and enrichment data to an offline environment and to clients in that environment.
- Build more functions to add local tools and data that might have restricted licenses etc.

  [wsa]: https://learn.microsoft.com/en-us/windows/security/threat-protection/windows-sandbox/windows-sandbox-overview
  [wsc]: https://learn.microsoft.com/en-us/windows/security/threat-protection/windows-sandbox/windows-sandbox-configure-using-wsb-file
