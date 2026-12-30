# Known gaps in the tool definitions, read by scripts/validate-tool-metadata.ps1.
#
# The lists may only get shorter. Give a new tool a definition with a menu,
# verification and sample commands instead of adding it here. The validator also
# fails for an entry that is no longer needed.
@{
    # Downloads that need no definition of their own, with the reason.
    WithoutDefinition = @{
        '${Tool}'                                = 'Defined as Didier Stevens Suite'
        '@opencode/cli'                          = 'Defined as opencode-ai'
        'auditbeat.zip'                          = 'Part of Elastic Stack (ELK + Beats)'
        'capa_explorer.py'                       = 'Ghidra script for capa'
        'cargo-audit'                            = 'Only checks the tools in the build sandbox'
        'chromecacheview.zip'                    = 'Part of NirSoft Browser Utilities'
        'corretto.msi'                           = 'Defined as Amazon Corretto 25'
        'cutter_stackstrings.py'                 = 'Script for Cutter'
        'elastic-agent.zip'                      = 'Part of Elastic Stack (ELK + Beats)'
        'en.utf-8.spl'                           = 'Spelling dictionary for Neovim'
        'filebeat.zip'                           = 'Part of Elastic Stack (ELK + Beats)'
        'Foxit.FoxitReader'                      = 'Defined as Foxit PDF Reader'
        'golang.org/x/vuln/cmd/govulncheck'      = 'Only checks the tools in the build sandbox'
        'heartbeat.zip'                          = 'Part of Elastic Stack (ELK + Beats)'
        'iecacheview.zip'                        = 'Part of NirSoft Browser Utilities'
        'iecookiesview.zip'                      = 'Part of NirSoft Browser Utilities'
        'intel_driver.exe'                       = 'OpenCL driver for hashcat'
        'kibana.zip'                             = 'Part of Elastic Stack (ELK + Beats)'
        'lastactivityview.zip'                   = 'Part of NirSoft Browser Utilities'
        'linux.zip'                              = 'Symbols for Volatility Workbench 3'
        'logstash.zip'                           = 'Part of Elastic Stack (ELK + Beats)'
        'mac.zip'                                = 'Symbols for Volatility Workbench 3'
        'main.zip'                               = 'Defined as CVE Data'
        'metricbeat.zip'                         = 'Part of Elastic Stack (ELK + Beats)'
        'Microsoft.DotNet.DesktopRuntime.10'     = 'Defined as DotNet 10 Desktop Runtime'
        'Microsoft.DotNet.DesktopRuntime.8'      = 'Defined as DotNet 8 Desktop Runtime'
        'mzcacheview.zip'                        = 'Part of NirSoft Browser Utilities'
        'MZCookiesView.zip'                      = 'Part of NirSoft Browser Utilities'
        'OpenVPNTechnologies.OpenVPNConnect'     = 'Defined as OpenVPN'
        'packetbeat.zip'                         = 'Part of Elastic Stack (ELK + Beats)'
        'pip'                                    = 'Package installer for Python, not used in the offline sandbox'
        'pynvim'                                 = 'Python support for Neovim'
        'Python.Python.3.11'                     = 'Defined as Python 3.11'
        'Python.Python.3.13'                     = 'Same tools as Python 3.11, for packages that need a newer version'
        'sysmonconfig-export.xml'                = 'Configuration for Sysmon, part of the Sysinternals Suite'
        'vcredist_16_x64.exe'                    = 'Runtime for other programs'
        'vcredist_18_x64.exe'                    = 'Runtime for other programs'
        'VirusTotal.vt-cli'                      = 'Defined as VirusTotal CLI'
        'volatilityworkbench.zip'                = 'Defined as Volatility Workbench 3'
        'volatilityworkbench2profiles.zip'       = 'Profiles for Volatility Workbench 2.1'
        'vscode-cpp.vsix'                        = 'Extension for Visual Studio Code, which has a definition'
        'vscode-mermaid.vsix'                    = 'Extension for Visual Studio Code, which has a definition'
        'vscode-python.vsix'                     = 'Extension for Visual Studio Code, which has a definition'
        'vscode-ruff.vsix'                       = 'Extension for Visual Studio Code, which has a definition'
        'vscode-yara.vsix'                       = 'Extension for Visual Studio Code, which has a definition'
        'whisper-vad.bin'                        = 'Model for whisper.cpp'
        'x64dbgcutter.py'                        = 'Plugin for Cutter'
    }

    # Tools with FileExtensions but neither ContextMenu nor ContextMenuSkipReason.
    MissingMenu = @(
    )

    # Tools that can be started but have no Verify.
    MissingVerify = @(
        'WinDbg'
    )

    # Command line tools without SampleCommands.
    MissingSampleCommands = @(
    )
}
