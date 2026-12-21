# Script to install DFIRWS tools on demand

param (
    [switch]$ApiMonitor,
    [switch]$Autopsy,
    [switch]$BinaryNinja,
    [switch]$BurpSuite,
    [switch]$Chrome,
    [switch]$ClamAV,
    [switch]$CMDer,
    [switch]$Dbeaver,
    [switch]$DCode,
    [switch]$Dokany,
    [switch]$Fibratus,
    [switch]$Firefox,
    [switch]$ForensicTimeliner,
    [switch]$FoxitReader,
    [switch]$FQLite,
    [switch]$Git,
    [switch]$GoogleEarth,
    [switch]$GoLang,
    [switch]$Gpg4win,
    [switch]$Hashcat,
    [switch]$Jadx,
    [switch]$Kanvas,
    [switch]$Kape,
    [switch]$Lava,
    [switch]$LibreOffice,
    [switch]$LogBoost,
    [switch]$Loki,
    [switch]$Neo4j,
    [switch]$Neovim,
    [switch]$Node,
    [switch]$Obsidian,
    [switch]$OhMyPosh,
    [switch]$OSFMount,
    [switch]$PDFStreamDumper,
    [switch]$PuTTY,
    [switch]$Qemu,
    [switch]$Ruby,
    [switch]$Rust,
    [switch]$Stratoshark,
    [switch]$Tor,
    [switch]$Veracrypt,
    [switch]$VisualStudioBuildTools,
    [switch]$VLC,
    [switch]$VSCode,
    [switch]$Windbg,
    [switch]$WinMerge,
    [switch]$Wireshark,
    [switch]$X64Dbg,
    [switch]$ZAProxy,
    [switch]$Zui,
    [switch]$List
)

# Without a switch, or with -List, show what can be installed.
if ($List.IsPresent -or $PSBoundParameters.Count -eq 0) {
    . (Join-Path $PSScriptRoot "findtool.ps1")
    $installSwitches = @($MyInvocation.MyCommand.Parameters.Values | Where-Object { $_.SwitchParameter -and $_.Name -ne "List" -and $_.Name -notin [System.Management.Automation.PSCmdlet]::CommonParameters } | ForEach-Object { $_.Name })
    $installList = Get-DfirwsInstallList -Switches $installSwitches -Tools (Get-DfirwsToolEntry -ToolsJsonPath "C:\downloads\dfirws")
    $installList | Format-Table -AutoSize -Wrap | Out-String -Width 200 | Write-Output
    Write-Output "Install with: dfirws-install.ps1 -<Switch>   (several switches can be combined)"
    Write-Output "Search all tools with: findtool <keyword>"
    return
}

# Import common functions
. $HOME\Documents\tools\wscommon.ps1

if ($ApiMonitor.IsPresent) {
    Install-Apimonitor
}

if ($Autopsy.IsPresent) {
    Install-Autopsy
}

if ($BinaryNinja.IsPresent) {
    Install-BinaryNinja
}

if ($BurpSuite.IsPresent) {
    Install-BurpSuite
}

if ($Chrome.IsPresent) {
    Install-Chrome
}

if ($ClamAV.IsPresent) {
    Install-ClamAV
}

if ($CMDer.IsPresent) {
    Install-CMDer
}

if ($Dbeaver.IsPresent) {
    Install-Dbeaver
}

if ($DCode.IsPresent) {
    Install-DCode
}

if ($Dokany.IsPresent) {
    Install-Dokany
}

if ($Fibratus.IsPresent) {
    Install-Fibratus
}

if ($Firefox.IsPresent) {
    Install-Firefox
}

if ($ForensicTimeliner.IsPresent) {
    Install-ForensicTimeliner
}

if ($FoxitReader.IsPresent) {
    Install-FoxitReader
}

if ($FQLite.IsPresent) {
    Install-FQLite
}

if ($Git.IsPresent) {
    Install-Git
}

if ($GoLang.IsPresent) {
    Install-GoLang
}

if ($GoogleEarth.IsPresent) {
    Install-GoogleEarth
}

if ($Gpg4win.IsPresent) {
    Install-Gpg4win
}

if ($Hashcat.IsPresent) {
    Install-Hashcat
}

if ($Jadx.IsPresent) {
    Install-Jadx
}

if ($Kanvas.IsPresent) {
    Install-Kanvas
}

if ($Kape.IsPresent) {
    Install-Kape
}

if ($Lava.IsPresent) {
    Install-Lava
}

if ($LibreOffice.IsPresent) {
    Install-LibreOffice
}

if ($LogBoost.IsPresent) {
    Install-LogBoost
}

if ($Loki.IsPresent) {
    Install-Loki
}

if ($Neo4j.IsPresent) {
    Install-Neo4j
}

if ($Neovim.IsPresent) {
    Install-Neovim
}

if ($Node.IsPresent) {
    Install-Node
}

if ($Obsidian.IsPresent) {
    Install-Obsidian
}

if ($OhMyPosh.IsPresent) {
    Install-OhMyPosh
}

if ($OSFMount.IsPresent) {
    Install-OSFMount
}

if ($PDFStreamDumper.IsPresent) {
    Install-PDFStreamDumper
}

if ($PuTTY.IsPresent) {
    Install-PuTTY
}

if ($Qemu.IsPresent) {
    Install-Qemu
}

if ($Ruby.IsPresent) {
    Install-Ruby
}

if ($Rust.IsPresent) {
    Install-Rust
}

if ($Stratoshark.IsPresent) {
    Install-Stratoshark
}

if ($Tor.IsPresent) {
    Install-Tor
}

if ($Veracrypt.IsPresent) {
    Install-Veracrypt
}

if ($VisualStudioBuildTools.IsPresent) {
    Install-VisualStudioBuildTool
}

if ($VLC.IsPresent) {
    Install-VLC
}

if ($VSCode.IsPresent) {
    Install-VSCode
}

if ($Windbg.IsPresent) {
    Install-Windbg
}

if ($WinMerge.IsPresent) {
    Install-WinMerge
}

if ($Wireshark.IsPresent) {
    Install-Wireshark
}

if ($X64dbg.IsPresent) {
    Install-X64dbg
}

if ($ZAProxy.IsPresent) {
    Install-ZAProxy
}

if ($Zui.IsPresent) {
    Install-Zui
}
