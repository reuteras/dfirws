# DFIRWS

# Ugly fix for Code Integrity blocking unsigned binaries and speeding up installation
reg add "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\CI\Policy" /v VerifiedAndReputablePolicyState /t REG_DWORD /d 0 /f
"`n" | CiTool.exe -r

# Disable firewall early to enable local web services during setup
netsh firewall set opmode DISABLE 2>&1 | Out-Null

# Cleanup - double Egde shortcut since sometime 2026
if (Test-Path 'C:\Users\Public\Desktop\Microsoft Edge.lnk') {
	Remove-Item 'C:\Users\Public\Desktop\Microsoft Edge.lnk' -Force
}

# Import common functions
if ($env:USERNAME -eq "WDAGUtilityAccount") {
    $TARGET_ENVIRONMENT = "Sandbox"
} else {
    $TARGET_ENVIRONMENT = "VM"
}
. "${HOME}\Documents\tools\wscommon.ps1"

# Start logging
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

Write-DateLog "Start $TARGET_ENVIRONMENT configuration" | Tee-Object -FilePath "${WSDFIR_TEMP}\start_sandbox.log"
filter Write-SetupLog {
    if ($_ -match ' - ((?:WARNING|ERROR): .+)' -and (Test-Path C:\log\log.txt)) {
        Write-SynchronizedLog $Matches[1]
    }
    $_ | Tee-Object -FilePath "$WSDFIR_TEMP\start_sandbox.log" -Append
}

# Verification run (-Verify) only: show this script's console on the left half of the
# screen and C:\log\verify.txt on the right. A normal sandbox keeps this console hidden.
if ($TARGET_ENVIRONMENT -eq "Sandbox" -and (Test-Path "C:\log\log.txt")) {
    & "${HOME}\Documents\tools\install\progress_window.ps1" -LogFile "C:\log\verify.txt"
}

$SANDBOX_PROGRESS_STEPS = (Select-String -Pattern 'Update-SandboxProgress' -Path $PSCommandPath).Count - 1
if ($TARGET_ENVIRONMENT -eq "VM") {
   Initialize-SandboxProgress -TotalSteps $SANDBOX_PROGRESS_STEPS
} else {
   Initialize-SandboxProgress -TotalSteps $SANDBOX_PROGRESS_STEPS -Title "DFIRWS VM Setup"
}

# Check if running in verify mode
if (Test-Path "C:\log\log.txt") {
    Set-Content C:\log\verify-progress.txt "Installing sandbox prerequisites"
    New-Item -ItemType Directory -Force -Path "$HOME\Desktop\readwrite" | Out-Null
	Add-Shortcut -SourceLnk "${HOME}\Desktop\progress.lnk" -DestinationPath "${POWERSHELL_EXE}" -WorkingDirectory "${HOME}\Desktop" -Arguments "-NoExit -command Get-Content C:\log\verify.txt -Wait"
	Write-DateLog "Sandbox started in verify mode." | Write-SetupLog
}

# Set the execution policy to Bypass for default PowerShell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy Unrestricted -Force

# Install 7-Zip first - needed for other installations
Update-SandboxProgress "Installing 7-Zip..."
$SEVENZIP = Install-SevenZip
Write-DateLog "7-Zip installed" | Write-SetupLog

# Install PSDecode module - https://github.com/R3MRUM/PSDecode
Copy-Item "${HOME}\Documents\tools\utils\PSDecode.psm1" "${env:ProgramFiles}\PowerShell\Modules\PSDecode" -Force | Out-Null

# Link latest PowerShell and set execution policy to Bypass
Update-SandboxProgress "Configuring PowerShell 7..."
New-Item -Path "${env:ProgramFiles}\PowerShell\7" -ItemType SymbolicLink -Value "${TOOLS}\pwsh" -Force | Out-Null
& "${POWERSHELL_EXE}" -Command "Set-ExecutionPolicy -Scope CurrentUser Unrestricted"
Write-DateLog "PowerShell installed and execution policy set to Unrestricted for pwsh done." | Write-SetupLog

#
# Install base tools
#

# Always install common Java.
Update-SandboxProgress "Installing Java..."
$procJava = Start-Process -Wait -PassThru msiexec -ArgumentList "/i ${SETUP_PATH}\corretto.msi /qn /norestart"
if ($procJava.ExitCode -ne 0) {
    Write-DateLog "WARNING: Java installer exited with code $($procJava.ExitCode)" | Write-SetupLog
}
Write-DateLog "Java installed" | Write-SetupLog

# Install Python - retry up to 3 times as installer can be unreliable
Update-SandboxProgress "Installing Python..."
$pythonInstalled = $false
for ($attempt = 1; $attempt -le 3; $attempt++) {
    $procPython = Start-Process -Wait -PassThru "${SETUP_PATH}\python3.exe" -ArgumentList "/quiet InstallAllUsers=1 PrependPath=1 Include_test=0"
    if ($procPython.ExitCode -eq 0) {
        $pythonInstalled = $true
        break
    }
    Write-DateLog "Python installation attempt $attempt failed (exit code: $($procPython.ExitCode)), retrying in 5 seconds..." | Write-SetupLog
    Start-Sleep -Seconds 5
}
if ($pythonInstalled) {
    Write-DateLog "Python installed" | Write-SetupLog
} else {
    Write-DateLog "WARNING: Python installation may have failed after 3 attempts" | Write-SetupLog
}

# Python 3.13 - some uv tools are installed on it (see $PYTHON_INTERPRETERS in
# install_python_tools.ps1) and their venvs reference the interpreter by absolute path.
if (Test-Path "${SETUP_PATH}\python3.13.exe") {
    Update-SandboxProgress "Installing Python 3.13..."
    $procPython313 = Start-Process -Wait -PassThru "${SETUP_PATH}\python3.13.exe" -ArgumentList "/quiet InstallAllUsers=1 PrependPath=0 Include_test=0"
    if ($procPython313.ExitCode -eq 0) {
        Write-DateLog "Python 3.13 installed" | Write-SetupLog
    } else {
        Write-DateLog "WARNING: Python 3.13 installer exited with code $($procPython313.ExitCode)" | Write-SetupLog
    }
}

# Install Visual C++ Redistributable 17
Update-SandboxProgress "Installing Visual C++ Redistributable..."
$procVcredist = Start-Process -Wait -PassThru "${SETUP_PATH}\vcredist_18_x64.exe" -ArgumentList "/passive /norestart"
if ($procVcredist.ExitCode -ne 0) {
    Write-DateLog "WARNING: Visual C++ Redistributable installer exited with code $($procVcredist.ExitCode)" | Write-SetupLog
}
Write-DateLog "Visual C++ Redistributable installed" | Write-SetupLog

# Install .NET 8
Update-SandboxProgress "Installing .NET 8..."
$procDotnet8 = Start-Process -Wait -PassThru "${SETUP_PATH}\dotnet8desktop.exe" -ArgumentList "/install /quiet /norestart"
if ($procDotnet8.ExitCode -ne 0) {
    Write-DateLog "WARNING: .NET 8 installer exited with code $($procDotnet8.ExitCode)" | Write-SetupLog
}
Write-DateLog ".NET 8 Desktop runtime installed" | Write-SetupLog

# Install .NET 10
Update-SandboxProgress "Installing .NET 10..."
$procDotnet10 = Start-Process -Wait -PassThru "${SETUP_PATH}\dotnet10desktop.exe" -ArgumentList "/install /quiet /norestart"
if ($procDotnet10.ExitCode -ne 0) {
    Write-DateLog "WARNING: .NET 10 installer exited with code $($procDotnet10.ExitCode)" | Write-SetupLog
}
Write-DateLog ".NET 10 Desktop runtime installed" | Write-SetupLog

# Copy config files and import them - needed for OhMyPosh installation
Update-SandboxProgress "Importing configuration..."
if (Test-Path "${LOCAL_PATH}\config.txt") {
    Copy-Item "${LOCAL_PATH}\config.txt" "${WSDFIR_TEMP}\config.ps1" -Force | Out-Null
} else {
    Copy-Item "${LOCAL_PATH}\defaults\config.txt" "${WSDFIR_TEMP}\config.ps1" -Force | Out-Null
}
. "${WSDFIR_TEMP}\config.ps1"
Write-DateLog "Config files copied and imported" | Write-SetupLog

# Install OhMyPosh
Update-SandboxProgress "Installing OhMyPosh..."
Install-OhMyPosh | Write-SetupLog

# HxD is disabled while its download fails (see resources/download/http.ps1)
# Update-SandboxProgress "Installing HxD..."
# & "${TOOLS}\hxd\HxDSetup.exe" /VERYSILENT /NORESTART
# Write-DateLog "HxD installed" | Write-SetupLog

# Install IrfanView
Update-SandboxProgress "Installing IrfanView..."
& "${SETUP_PATH}\irfanview.exe" /silent /assoc=1 | Out-Null
Write-DateLog "IrfanView installed" | Write-SetupLog

# Install Notepad++ or Neovim
Update-SandboxProgress "Configuring optional editors..."
# The editor chosen in WSDFIR_TEXT_EDITOR is installed even if it is not enabled
# above, since it becomes the default app for text files.
$textEditorIsNeovim = "${WSDFIR_TEXT_EDITOR}".Trim().ToLowerInvariant() -in @("nvim", "neovim")
if (("${WSDFIR_NOTEPAD}" -eq "Yes") -or (Test-Path "C:\log\log.txt") -or -not $textEditorIsNeovim) {
	& "${SETUP_PATH}\notepad++.exe" /S  | Out-Null
	Add-ToUserPath "${env:ProgramFiles}\Notepad++"
	Add-Shortcut -SourceLnk "${HOME}\Desktop\Notepad++.lnk" -DestinationPath "${env:ProgramFiles}\Notepad++\notepad++.exe"
	Write-DateLog "Notepad++ installed" | Write-SetupLog
}

if (("${WSDFIR_NEOVIM}" -eq "Yes") -or (Test-Path "C:\log\log.txt") -or $textEditorIsNeovim) {
	Install-Neovim
	Write-DateLog "Neovim installed" | Write-SetupLog
}

#
# Configure the sandbox
#

# Import registry settings
reg import "${HOME}\Documents\tools\reg\registry.reg" | Out-Null
Write-DateLog "Registry settings imported" | Write-SetupLog

# PowerShell
if (Test-Path "${LOCAL_PATH}\Microsoft.PowerShell_profile.ps1") {
    Copy-Item "${LOCAL_PATH}\Microsoft.PowerShell_profile.ps1" "${HOME}\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1" -Force | Out-Null
    Copy-Item "${LOCAL_PATH}\Microsoft.PowerShell_profile.ps1" "${HOME}\Documents\PowerShell\Microsoft.PowerShell_profile.ps1" -Force | Out-Null
} else {
    Copy-Item "${LOCAL_PATH}\defaults\Microsoft.PowerShell_profile.ps1" "${HOME}\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1" -Force | Out-Null
    Copy-Item "${LOCAL_PATH}\defaults\Microsoft.PowerShell_profile.ps1" "${HOME}\Documents\PowerShell\Microsoft.PowerShell_profile.ps1" -Force | Out-Null
}

# Install Terminal and link to it
Update-SandboxProgress "Install Windows Terminal..."
Expand-Archive "${SETUP_PATH}\Terminal.zip" -DestinationPath "$env:ProgramFiles\Windows Terminal" -Force | Out-Null
$TERMINAL_INSTALL_DIR = ((Get-ChildItem "$env:ProgramFiles\Windows Terminal").Name | findstr "terminal" | Select-Object -Last 1)
if (! (Test-Path "$env:ProgramFiles\Windows Terminal\$TERMINAL_INSTALL_DIR\settings")) {
	New-Item -Path "$env:ProgramFiles\Windows Terminal\$TERMINAL_INSTALL_DIR\settings" -ItemType Directory -Force | Out-Null
}
Copy-Item "$env:ProgramFiles\Windows Terminal\$TERMINAL_INSTALL_DIR\wt.exe" "$env:ProgramFiles\Windows Terminal\"
& "${TOOLS}\sysinternals\junction.exe" "$env:ProgramFiles\Windows Terminal\bin" "$env:ProgramFiles\Windows Terminal\$TERMINAL_INSTALL_DIR" | Out-Null
Copy-Item "$LOCAL_PATH\defaults\Windows_Terminal.json" "$env:ProgramFiles\Windows Terminal\$TERMINAL_INSTALL_DIR\settings\settings.json" -Force | Out-Null
$TERMINAL_INSTALL_LOCATION = "$env:ProgramFiles\Windows Terminal\$TERMINAL_INSTALL_DIR"

# Set date and time format
Update-SandboxProgress "Configuring date and time format..."
Set-ItemProperty -Path "HKCU:\Control Panel\International" -name sShortDate -value "yyyy-MM-dd" | Out-Null
Set-ItemProperty -Path "HKCU:\Control Panel\International" -name sLongDate -value "yyyy-MMMM-dddd" | Out-Null
Set-ItemProperty -Path "HKCU:\Control Panel\International" -name sShortTime -value "HH:mm" | Out-Null
Set-ItemProperty -Path "HKCU:\Control Panel\International" -name sTimeFormat -value "HH:mm:ss" | Out-Null
Write-DateLog "Date and time format set" | Write-SetupLog

# Restore the classic (Windows 10 style) context menu when the dfirws
# right-click menu is enabled, unless WSDFIR_CLASSIC_MENU is No. With the
# modern Windows 11 menu the dfirws verbs are still available under
# "Show more options". Config files without WSDFIR_CLASSIC_MENU keep the
# previous behavior (classic menu only together with WSDFIR_RIGHTCLICK=Yes).
Update-SandboxProgress "Configuring context menu and registry..."
if (("${WSDFIR_RIGHTCLICK}" -eq "Yes") -and ("${WSDFIR_CLASSIC_MENU}" -ne "No")) {
    reg add "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" /f /ve | Out-Null
    Write-DateLog "Classic right-click context menu restored" | Write-SetupLog
}

# Add right-click context menu if specified
if ("${WSDFIR_RIGHTCLICK}" -eq "Yes") {
	# Change TERMINAL_INSTALL_DIR to actual installed version
	Get-Content "${HOME}\Documents\tools\reg\right-click.reg" |
		ForEach-Object { $_ -replace "TERMINAL_INSTALL_DIR", "${TERMINAL_INSTALL_DIR}" } |
		Set-Content "${WSDFIR_TEMP}\right-click.reg"

	reg import "${WSDFIR_TEMP}\right-click.reg" | Out-Null
	Write-DateLog "Right-click context menu registry settings imported" | Write-SetupLog

	# Import context menus generated from the ContextMenu entries in TOOL_DEFINITIONS
	# (right_click_*.reg in downloads\dfirws). The Windows Terminal version directory
	# placeholder is replaced here, same as for the static right-click.reg above.
	$generatedContextMenuFiles = @(Get-ChildItem -Path "${SETUP_PATH}\dfirws" -Filter "right_click_*.reg" -File -ErrorAction SilentlyContinue)
	foreach ($generatedReg in $generatedContextMenuFiles) {
		$generatedContent = Get-Content -Path $generatedReg.FullName |
			ForEach-Object { $_ -replace "TERMINAL_INSTALL_DIR", "${TERMINAL_INSTALL_DIR}" }
		if (@($generatedContent | Where-Object { $_ -match "^\[" }).Count -eq 0) {
			continue
		}
		$generatedRegPath = "${WSDFIR_TEMP}\$($generatedReg.Name)"
		$generatedContent | Set-Content -Path $generatedRegPath -Encoding Ascii
		reg import "$generatedRegPath" 2>&1 | Out-Null
	}
	if ($generatedContextMenuFiles.Count -gt 0) {
		Write-DateLog "Generated context menus imported" | Write-SetupLog
	}
	Add-InstallContextMenu -TerminalInstallDir "${TERMINAL_INSTALL_DIR}"
	# Tells Import-OnDemandContextMenu (dfirws-install.ps1) to add the menus of
	# tools installed on demand (ondemand_right_click_*.reg).
	New-Item -ItemType Directory -Force -Path "${env:ProgramFiles}\dfirws" | Out-Null
	New-Item -ItemType File -Force -Path "${env:ProgramFiles}\dfirws\rightclick-enabled.txt" | Out-Null
}

# The Office file menus (mraptor, oleid, olevba, oledump.py) are generated from
# the ContextMenu entries of oletools and the Didier Stevens Suite and imported
# above together with the other right_click_*.reg files.

# Set default editor associations for text files
Update-SandboxProgress "Configuring text editor associations..."
# Extensions you want
$exts = @(
  ".txt",".log",".md",".json",".jsonl",".yaml",".yml",".toml",".ini",".cfg",
  ".xml",".css",".ts",".tsx",".lua",".c",".cpp",".h",".cs",".go",".rs",".sh"
)

# Select editor
$editorSel = $WSDFIR_TEXT_EDITOR
if ([string]::IsNullOrWhiteSpace($editorSel)) { $editorSel = "notepad_plus_plus" }
$editorSel = $editorSel.ToLowerInvariant()

function Resolve-ExePath {
  param(
    [string[]]$names,
    [string[]]$fallbackPaths
  )
  foreach ($n in $names) {
    $cmd = Get-Command $n -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { return $cmd.Source }
  }
  foreach ($p in $fallbackPaths) {
    if ($p -and (Test-Path $p)) { return $p }
  }
  return $null
}

function Resolve-Editor {
  param([string]$sel)

  if ($sel -eq "neovim" -or $sel -eq "nvim") {
    $exe = Resolve-ExePath `
      -names @("nvim.exe") `
      -fallbackPaths @(
        "$env:ProgramFiles\Neovim\bin\nvim.exe",
        "$env:LOCALAPPDATA\Programs\Neovim\bin\nvim.exe",
        "$env:ChocolateyInstall\bin\nvim.exe"
      )
    if ($exe) {
      return [pscustomobject]@{
        Name     = "Neovim"
        ProgId   = "WSDFIR.Neovim.File"
        AppExe   = "nvim.exe"
        Exe      = $exe
        Cmd      = "`"$exe`" `"%1`""
        Icon     = "`"$exe`",0"
        ShellKey = "EditWithNeovim"
      }
    }
    Write-DateLog "WARNING: WSDFIR_TEXT_EDITOR='$sel' but nvim.exe not found; trying Notepad++." | Write-SetupLog
    # fall through to Notepad++ below
  }

  # Notepad++ (requested or fallback from Neovim)
  $exe = Resolve-ExePath `
    -names @("notepad++.exe") `
    -fallbackPaths @(
      "$env:ProgramFiles\Notepad++\notepad++.exe",
      "${env:ProgramFiles(x86)}\Notepad++\notepad++.exe",
      "$env:ChocolateyInstall\bin\notepad++.exe",
      "$env:LOCALAPPDATA\Programs\Notepad++\notepad++.exe"
    )
  if ($exe) {
    return [pscustomobject]@{
      Name     = "Notepad++"
      ProgId   = "WSDFIR.NotepadPP.File"
      AppExe   = "notepad++.exe"
      Exe      = $exe
      Cmd      = "`"$exe`" `"%1`""
      Icon     = "`"$exe`",0"
      ShellKey = "EditWithNotepadPP"
    }
  }

  # Neither Neovim nor Notepad++ found - return $null so the caller skips associations.
  Write-DateLog "WARNING: No text editor (Neovim or Notepad++) found; skipping file associations." | Write-SetupLog
  return $null
}

function Set-DefaultForExt {
  param(
    [string]$ext,
    [string]$progId
  )

  # 1) The actual association
  $extKey = "HKCU:\Software\Classes\$ext"
  if (-not (Test-Path -LiteralPath $extKey)) {
    New-Item -Path $extKey | Out-Null
  }
  Set-ItemProperty -Path $extKey -Name "(default)" -Value $progId

  # 2) Make Windows treat it as a text file (helps Explorer “open” behavior)
  New-ItemProperty -Path $extKey -Name "PerceivedType" -Value "text" -PropertyType String -Force | Out-Null

  # Special case for .md to be treated as markdown (enables preview pane and other features in Explorer)
  if ($ext -eq ".md") {
    New-ItemProperty -Path $extKey -Name "Content Type" -Value "text/markdown" -PropertyType String -Force | Out-Null
  }

  # 3) Clear Explorer overrides for THIS extension only
  $fe = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext"
  # UserChoice keys have a deny rule, so Remove-Item can not delete them
  foreach ($choice in "UserChoice", "UserChoiceLatest") {
    try {
      Remove-UserChoiceKey -Path "Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext\$choice"
    } catch {
      Write-DateLog "WARNING: Could not remove $choice for ${ext}: $_" | Write-SetupLog
    }
  }
  Remove-Item -Path "$fe\OpenWithList" -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item -Path "$fe\OpenWithProgids" -Recurse -Force -ErrorAction SilentlyContinue
}

# CSV files open in Timeline Explorer when the Zimmerman tools are included in the
# profile, otherwise in the text editor. It is copied to Program Files later on.
$csvViewer = $null
if (Test-Path "${TOOLS}\Zimmerman\TimelineExplorer\TimelineExplorer.exe") {
    $csvViewer = "${env:ProgramFiles}\TimelineExplorer\TimelineExplorer.exe"
} else {
    $exts += ".csv"
}

# --- Pick editor + define ProgID ---
$ed = Resolve-Editor -sel $editorSel

if ($ed) {
    $progRoot = "HKCU:\Software\Classes\$($ed.ProgId)"

    # Create the ProgID key before its subkeys: New-Item -Force on an existing
    # registry key recreates it empty, which removed shell\open\command and left
    # .md and the other extensions without a program to open them.
    New-Item -Path $progRoot -Force | Out-Null
    Set-ItemProperty -Path $progRoot -Name "FriendlyTypeName" -Value ("WSDFIR " + $ed.Name)

    # ProgID open + edit (maximum feel)
    New-Item -Path "$progRoot\shell\open\command" -Force | Out-Null
    Set-ItemProperty -Path "$progRoot\shell\open\command" -Name "(default)" -Value $ed.Cmd

    New-Item -Path "$progRoot\shell\edit\command" -Force | Out-Null
    Set-ItemProperty -Path "$progRoot\shell\edit\command" -Name "(default)" -Value $ed.Cmd

    New-Item -Path "$progRoot\DefaultIcon" -Force | Out-Null
    Set-ItemProperty -Path "$progRoot\DefaultIcon" -Name "(default)" -Value $ed.Icon

    # Register application (helps "Choose an app" scenarios)
    New-Item -Path "HKCU:\Software\Classes\Applications\$($ed.AppExe)\shell\open\command" -Force | Out-Null
    Set-ItemProperty -Path "HKCU:\Software\Classes\Applications\$($ed.AppExe)\shell\open\command" -Name "(default)" -Value $ed.Cmd

    # Always-available context menu entry for all files (*)
    New-Item -Path "HKCU:\Software\Classes\*\shell\$($ed.ShellKey)\command" -Force | Out-Null
    Set-ItemProperty -Path "HKCU:\Software\Classes\*\shell\$($ed.ShellKey)\command" -Name "(default)" -Value $ed.Cmd

    # --- Apply associations (explicitly avoid .lnk) ---
    foreach ($ext in $exts) {
        Set-DefaultForExt -ext $ext -progId $ed.ProgId
        # Explorer asks which app to use when other programs (IrfanView, or the editor
        # that was not chosen) have also registered for the extension, and it does not
        # accept the UserChoice hash on all Windows builds. Leave only the chosen editor.
        $removed = Remove-OtherFileHandler -Extension $ext -ProgId $ed.ProgId
        if ($removed) {
            Write-DateLog "Removed other handlers for ${ext}: $($removed -join ', ')" | Write-SetupLog
        }
    }

    Write-DateLog "Editor associations set" | Write-SetupLog
}

if ($csvViewer) {
    $csvProgId = "WSDFIR.TimelineExplorer.File"
    $progRoot = "HKCU:\Software\Classes\${csvProgId}"
    New-Item -Path $progRoot -Force | Out-Null
    Set-ItemProperty -Path $progRoot -Name "FriendlyTypeName" -Value "WSDFIR Timeline Explorer"
    New-Item -Path "$progRoot\shell\open\command" -Force | Out-Null
    Set-ItemProperty -Path "$progRoot\shell\open\command" -Name "(default)" -Value "`"$csvViewer`" `"%1`""
    New-Item -Path "$progRoot\DefaultIcon" -Force | Out-Null
    Set-ItemProperty -Path "$progRoot\DefaultIcon" -Name "(default)" -Value "`"$csvViewer`",0"

    Set-DefaultForExt -ext ".csv" -progId $csvProgId
    $removed = Remove-OtherFileHandler -Extension ".csv" -ProgId $csvProgId
    if ($removed) {
        Write-DateLog "Removed other handlers for .csv: $($removed -join ', ')" | Write-SetupLog
    }
    Write-DateLog "Default app for .csv set to Timeline Explorer" | Write-SetupLog
}

# Open HTML files in Edge. In some sandboxes the MSEdgeHTM ProgID is missing,
# so the default for .html points to nothing and Windows asks which app to use.
$edgeExe = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "${env:ProgramFiles}\Microsoft\Edge\Application\msedge.exe") |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edgeExe) {
    Write-DateLog "WARNING: msedge.exe not found, not setting default app for HTML files" | Write-SetupLog
} else {
    if (-not (Test-Path "Registry::HKEY_CLASSES_ROOT\MSEdgeHTM\shell\open\command")) {
        $progRoot = "HKCU:\Software\Classes\MSEdgeHTM"
        New-Item -Path "$progRoot\shell\open\command" -Force | Out-Null
        Set-ItemProperty -Path $progRoot -Name "(default)" -Value "Microsoft Edge HTML Document"
        Set-ItemProperty -Path $progRoot -Name "AppUserModelId" -Value "MSEdge"
        New-Item -Path "$progRoot\DefaultIcon" -Force | Out-Null
        Set-ItemProperty -Path "$progRoot\DefaultIcon" -Name "(default)" -Value "`"$edgeExe`",0"
        Set-ItemProperty -Path "$progRoot\shell\open\command" -Name "(default)" -Value "`"$edgeExe`" --single-argument %1"
        Write-DateLog "Registered MSEdgeHTM for $edgeExe" | Write-SetupLog
    }
    foreach ($ext in ".htm", ".html") {
        if (Set-UserFileAssociation -Extension $ext -ProgId "MSEdgeHTM") {
            Write-DateLog "Default app for $ext set to Edge" | Write-SetupLog
        } else {
            Write-DateLog "WARNING: Could not set default app for $ext to Edge" | Write-SetupLog
        }
    }
}

# Set dark theme if selected
Update-SandboxProgress "Applying theme and wallpaper..."
if ("${WSDFIR_DARK}" -eq "Yes") {
    Start-Process -Wait "c:\Windows\Resources\Themes\themeB.theme"
	Stop-Process -Name SystemSettings
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "AppsUseLightTheme" -Value 0 | Out-Null
}

Update-Wallpaper "${SETUP_PATH}\dfirws.jpg"
Write-DateLog "Wallpaper updated" | Write-SetupLog

# Hide the taskbar
if ("${WSDFIR_HIDE_TASKBAR}" -eq "Yes") {
    # From https://www.itechtics.com/hide-show-taskbar/#from-windows-powershell
    &{$p='HKCU:SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3';$v=(Get-ItemProperty -Path $p).Settings;$v[8]=3;&Set-ItemProperty -Path $p -Name Settings -Value $v;&Stop-Process -f -ProcessName explorer}
}

# pev (readpe, pescan, pehash ...) is a Cygwin build that reads pev.conf only from the
# current folder and from $HOME, and exits 1 when its relative default "plugins" folder is
# missing. Set HOME, the folder Git already uses, and point pev at its plugins there. Set it
# before Explorer restarts, so menus and terminals started from Explorer get it.
[Environment]::SetEnvironmentVariable("HOME", "${HOME}", [EnvironmentVariableTarget]::User)
$env:HOME = "${HOME}"
if (Test-Path "${TOOLS}\pev\plugins") {
    Set-Content -Path "${HOME}\pev.conf" -Value "plugins_dir=/cygdrive/c/Tools/pev/plugins" -Encoding Ascii
}

# Restart Explorer process
Update-SandboxProgress "Restarting Explorer..."
Stop-Process -ProcessName "Explorer" -Force
Write-DateLog "Explorer restarted" | Write-SetupLog

#
# Configure PATH
#
# PATH - Windows have a limit of <2048 characters for user PATH

Update-SandboxProgress "Configuring PATH environment variable..."
Write-DateLog "Add to PATH" | Write-SetupLog
$GHIDRA_INSTALL_DIR=""
if (Test-Path "${TOOLS}\ghidra\") {
    $GHIDRA_INSTALL_DIR=((Get-ChildItem "${TOOLS}\ghidra\").Name | findstr "PUBLIC" | Select-Object -Last 1)
}

$ADD_TO_PATH = @("${HOME}\Go\bin"
    "${MSYS2_DIR}"
    "${MSYS2_DIR}\ucrt64\bin"
    "${MSYS2_DIR}\usr\bin"
	"${TOOLS}\perl\perl\bin"
	"${env:ProgramFiles}\7-Zip"
	"${env:ProgramFiles}\Git\bin"
	"${env:ProgramFiles}\Git\cmd"
	"${env:ProgramFiles}\Git\usr\bin"
	"${env:ProgramFiles}\graphviz\bin"
    "${env:ProgramFiles}\IDR\bin"
    "${env:ProgramFiles}\jadx\bin"
	"${env:ProgramFiles}\iisGeolocate"
	"${env:ProgramFiles}\KAPE"
	"${env:ProgramFiles}\loki"
	"${env:ProgramFiles}\RegistryExplorer"
	"${env:ProgramFiles}\ShellBagsExplorer"
	"${env:ProgramFiles}\TimelineExplorer"
	"${env:ProgramFiles}\qemu"
    "${GIT_PATH}\defender-detectionhistory-parser"
    "${GIT_PATH}\ese-analyst"
    "${GIT_PATH}\iShutdown"
    "${GIT_PATH}\libimobiledevice-windows"
    "${GIT_PATH}\Regshot"
    "${GIT_PATH}\Trawler"
    "${GIT_PATH}\White-Phoenix"
	"${RUST_DIR}\bin"
	"${TERMINAL_INSTALL_LOCATION}"
    "${TOOLS}\h2database"
    "${TOOLS}\nmap"
    "${TOOLS}\hfs"
    "${TOOLS}\VolatilityWorkbench"
    "${TOOLS}\WinApiSearch"
    "${TOOLS}\gftrace64"
    "${TOOLS}\procdot\win64"
    "${TOOLS}\systeminformer\x64"
    "${TOOLS}\systeminformer\x86"
    "${TOOLS}\XELFViewer"
    "${TOOLS}\audacity"
    "${TOOLS}\elfparser-ng\Release"
    "${TOOLS}\RdpCacheStitcher"
    "${TOOLS}\AndroidSDK\platform-tools"
	"${TOOLS}\artemis"
    "${TOOLS}\AzureCLI\bin"
	"${TOOLS}\bin"
	"${TOOLS}\bulk_extractor\win64"
	"${TOOLS}\capa"
	"${TOOLS}\cargo\bin"
	"${TOOLS}\chainsaw"
	"${TOOLS}\cutter"
	"${TOOLS}\sqlitebrowser"
	"${TOOLS}\die"
	"${TOOLS}\dumpbin"
	"${TOOLS}\ExeinfoPE"
	"${TOOLS}\exiftool"
	"${TOOLS}\fakenet"
	"${TOOLS}\fasm"
	"${TOOLS}\ffmpeg\bin"
	"${TOOLS}\floss"
	"${TOOLS}\FullEventLogView"
    "${TOOLS}\ghidra\${GHIDRA_INSTALL_DIR}"
	"${TOOLS}\godap"
	"${TOOLS}\GoReSym"
	"${TOOLS}\hayabusa"
	"${TOOLS}\imhex"
	"${TOOLS}\INDXRipper"
	"${TOOLS}\jd-gui"
	"${TOOLS}\MailView"
	"${TOOLS}\MemProcFS"
	"${TOOLS}\mmdbinspect"
	"${TOOLS}\lessmsi"
	"${TOOLS}\node"
	"${TOOLS}\pebear"
	"${TOOLS}\pestudio"
	"${TOOLS}\pev"
	"${TOOLS}\php"
	"${TOOLS}\pstwalker"
	"${TOOLS}\qpdf\bin"
	"${TOOLS}\qrtool"
	"${TOOLS}\radare2\bin"
	"${TOOLS}\redress"
	"${TOOLS}\ripgrep"
	"${TOOLS}\scdbg"
	"${TOOLS}\sleuthkit\bin"
	"${TOOLS}\sqlite"
	"${TOOLS}\ssview"
	"${TOOLS}\sysinternals"
	"${TOOLS}\takajo"
	"${TOOLS}\thumbcacheviewer"
	"${TOOLS}\trid"
	"${TOOLS}\upx"
	"${TOOLS}\WinObjEx64"
	"${TOOLS}\Zimmerman"
    "${TOOLS}\Zimmerman\EvtxECmd"
    "${TOOLS}\Zimmerman\EZViewer"
    "${TOOLS}\Zimmerman\JumpListExplorer"
    "${TOOLS}\Zimmerman\MFTExplorer"
    "${TOOLS}\Zimmerman\RECmd"
    "${TOOLS}\Zimmerman\SDBExplorer"
    "${TOOLS}\Zimmerman\SQLECmd"
    "${TOOLS}\Zimmerman\XWFIM"
	"${TOOLS}\zircolite"
	"${TOOLS}\zstd"
	"${TOOLS}\YAMAGoya"
	"${VENV}\bin"
	"${HOME}\Documents\tools\utils")

$ADD_TO_PATH_STRING = $ADD_TO_PATH -join ";"

Add-MultipleToUserPath $ADD_TO_PATH_STRING

Update-SandboxProgress "Creating Desktop shortcuts..."
Write-DateLog "Start creation of Desktop/dfirws" | Write-SetupLog
Start-Process ${POWERSHELL_EXE} -ArgumentList "${HOME}\Documents\tools\utils\dfirws_folder.ps1" -NoNewWindow

# Add shortcuts to desktop
Add-Shortcut -SourceLnk "${HOME}\Desktop\jupyter.lnk" -DestinationPath "${HOME}\Documents\tools\utils\jupyter.bat" -IconLocation "C:\venv\uv\jupyterlab\Lib\site-packages\jupyter_server\static\favicons\favicon.ico"
Add-Shortcut -SourceLnk "${HOME}\Desktop\dfirws docs.lnk" -DestinationPath "${HOME}\Documents\tools\utils\mkdocs.bat" -IconLocation "$env:windir\System32\shell32.dll" -IconIndex 23
Add-Shortcut -SourceLnk "${HOME}\Desktop\Windows Terminal.lnk" -DestinationPath "${TERMINAL_INSTALL_LOCATION}\wt.exe" -WorkingDirectory "${HOME}\Desktop"

if ("${WSDFIR_CHANGELOG}" -eq "Yes" -and (Test-Path "C:\downloads\CHANGELOG.md")) {
    Add-Shortcut -SourceLnk "${HOME}\Desktop\CHANGELOG.lnk" -DestinationPath "C:\downloads\CHANGELOG.md"
}

# Enable clipboard history
New-Item -Path "HKCU:\Software\Microsoft\Clipboard" -Force | Out-Null
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Clipboard" -Name EnableClipboardHistory -Type DWord -Value 1

#
# Main installation done, now copy files to user profile and other locations
#

# Install Graphviz
Update-SandboxProgress "Installing Graphviz..."
& "${SETUP_PATH}\graphviz.exe" /S /D="${env:ProgramFiles}\graphviz"
Write-DateLog "Installing Graphviz done." | Write-SetupLog

# Copy files to user profile
New-Item -Path "${HOME}/ghidra_scripts" -ItemType Directory -Force | Out-Null

# Add plugins to Cutter
Update-SandboxProgress "Installing Cutter plugins..."
New-Item -ItemType Directory -Force -Path "${HOME}\AppData\Roaming\rizin\cutter\plugins\python" | Out-Null
Copy-Item "${GIT_PATH}\radare2-deep-graph\cutter\graphs_plugin_grid.py" "${HOME}\AppData\Roaming\rizin\cutter\plugins\python" -Force | Out-Null
Copy-Item "${SETUP_PATH}\x64dbgcutter.py" "${HOME}\AppData\Roaming\rizin\cutter\plugins\python" -Force | Out-Null
if (Test-Path "${GIT_PATH}\cutterref"){
    Copy-Item "${GIT_PATH}\cutterref\cutterref.py" "${HOME}\AppData\Roaming\rizin\cutter\plugins\python" -Force | Out-Null
    Robocopy.exe /MT:96 /MIR "${GIT_PATH}\cutterref\archs" "${HOME}\AppData\Roaming\rizin\cutter\plugins\python\archs" | Out-Null
}
Robocopy.exe /MT:96 /MIR "${GIT_PATH}\cutter-jupyter\icons" "${HOME}\AppData\Roaming\rizin\cutter\plugins\python\icons" | Out-Null
Write-DateLog "Installed Cutter plugins." | Write-SetupLog

# BeaconHunter, IDR, and Zimmerman tools - run Robocopy copies in parallel
Update-SandboxProgress "Configuring forensic tools..."
$programFiles = $env:ProgramFiles
$robocopyJobs = @(
    Start-Job { Robocopy.exe /MT:96 /MIR "$using:TOOLS\BeaconHunter" "$using:programFiles\BeaconHunter" }
    Start-Job { Robocopy.exe /MT:96 /MIR "$using:GIT_PATH\IDR" "$using:programFiles\IDR" }
    Start-Job { Robocopy.exe /MT:96 /MIR "$using:TOOLS\Zimmerman\iisGeolocate" "$using:programFiles\iisGeolocate" }
    Start-Job { Robocopy.exe /MT:96 /MIR "$using:TOOLS\Zimmerman\RegistryExplorer" "$using:programFiles\RegistryExplorer" }
    Start-Job { Robocopy.exe /MT:96 /MIR "$using:TOOLS\Zimmerman\SDBExplorer" "$using:programFiles\SDBExplorer" }
    Start-Job { Robocopy.exe /MT:96 /MIR "$using:TOOLS\Zimmerman\ShellBagsExplorer" "$using:programFiles\ShellBagsExplorer" }
    Start-Job { Robocopy.exe /MT:96 /MIR "$using:TOOLS\Zimmerman\TimelineExplorer" "$using:programFiles\TimelineExplorer" }
)
$robocopyJobs | Wait-Job | Out-Null
$robocopyJobs | Remove-Job
if (Test-Path "C:\enrichment\maxmind_current\GeoLite2-City.mmdb") {
    Copy-Item "C:\enrichment\maxmind_current\GeoLite2-City.mmdb" "${env:ProgramFiles}\iisGeolocate\" -Force | Out-Null
}

# Jupyter
Update-SandboxProgress "Configuring Jupyter..."
Robocopy.exe /MT:96 /MIR "${HOME}\Documents\tools\jupyter\.jupyter" "${HOME}\.jupyter" | Out-Null
Copy-Item "${HOME}\Documents\tools\jupyter\common.py" "${HOME}\Documents\jupyter\" -Force | Out-Null
Copy-Item "${HOME}\Documents\tools\jupyter\*.ipynb" "${HOME}\Documents\jupyter\" -Force | Out-Null

# geolocus
if (Test-Path "C:\enrichment\geolocus\.cache\geolocus-cli\geolocus.mmdb") {
    New-Item -Path "${HOME}\.cache\geolocus-cli" -ItemType Directory -Force | Out-Null
    Copy-Item "C:\enrichment\geolocus\.cache\geolocus-cli\geolocus.mmdb" "${HOME}\.cache\geolocus-cli\geolocus.mmdb" -Force | Out-Null
}

# mvt IOCs
if (Test-Path "C:\venv\iocs\mvt") {
    Robocopy.exe /MT:96 /MIR "C:\venv\iocs\mvt" "${HOME}\AppData\Local\mvt" | Out-Null
}

# MITRE ATT&CK data for pySigma (sigma check), which would otherwise be downloaded
if (Test-Path "C:\venv\iocs\pysigma") {
    Robocopy.exe /MT:96 /MIR "C:\venv\iocs\pysigma" "${HOME}\.cache\pysigma" | Out-Null
}

# 4n4lDetector
if (Test-Path "${SETUP_PATH}\4n4lDetector.zip") {
    & $SEVENZIP x "${SETUP_PATH}\4n4lDetector.zip" -o"${env:ProgramFiles}\4n4lDetector" | Out-Null
}

# Config for opencode-ai MCP servers
Update-SandboxProgress "Configuring opencode-ai..."
$opencode_config_dir = "${HOME}\.config\opencode"
New-Item -ItemType Directory -Force -Path "${opencode_config_dir}" | Out-Null
if (Test-Path "${LOCAL_PATH}\opencode.json") {
    Copy-Item "${LOCAL_PATH}\opencode.json" "${opencode_config_dir}\opencode.json" -Force | Out-Null
} else {
    Copy-Item "${LOCAL_PATH}\defaults\opencode.json" "${opencode_config_dir}\opencode.json" -Force | Out-Null
}

$opencode_skills_src = ""
if (Test-Path "${LOCAL_PATH}\opencode-skills") {
    $opencode_skills_src = "${LOCAL_PATH}\opencode-skills"
} elseif (Test-Path "${LOCAL_PATH}\defaults\opencode-skills") {
    $opencode_skills_src = "${LOCAL_PATH}\defaults\opencode-skills"
}

if ($opencode_skills_src -ne "") {
    $opencode_skills_dest = "${opencode_config_dir}\skills"
    New-Item -ItemType Directory -Force -Path "${opencode_skills_dest}" | Out-Null
    Robocopy.exe /MT:96 /MIR "${opencode_skills_src}" "${opencode_skills_dest}" | Out-Null
    Write-DateLog "Installed opencode-ai skills." | Write-SetupLog
} else {
    Write-DateLog "No opencode-ai skills found in local or defaults." | Write-SetupLog
}

# Skills shipped in cloned repositories. Copied after the mirror above, which would remove them.
if (Test-Path "${GIT_PATH}\marimo-pair\skills\marimo-pair") {
    New-Item -ItemType Directory -Force -Path "${opencode_config_dir}\skills" | Out-Null
    Robocopy.exe /MT:96 /MIR "${GIT_PATH}\marimo-pair\skills\marimo-pair" "${opencode_config_dir}\skills\marimo-pair" | Out-Null
    Write-DateLog "Installed marimo-pair opencode-ai skill." | Write-SetupLog
}

if (Test-Path "${GIT_PATH}\yara-rule-skill\yara-rule-skill") {
    New-Item -ItemType Directory -Force -Path "${opencode_config_dir}\skills" | Out-Null
    Robocopy.exe /MT:96 /MIR "${GIT_PATH}\yara-rule-skill\yara-rule-skill" "${opencode_config_dir}\skills\yara-rule-skill" | Out-Null
    Write-DateLog "Installed yara-rule-skill opencode-ai skill." | Write-SetupLog
}

Write-DateLog "Installed opencode-ai config." | Write-SetupLog

# Config for bash and zsh
if (Test-Path "${LOCAL_PATH}\.zshrc") {
    Copy-Item "${LOCAL_PATH}\.zshrc" "${HOME}\.zshrc" -Force | Out-Null
} else {
    Copy-Item "${LOCAL_PATH}\defaults\.zshrc" "${HOME}\.zshrc" -Force | Out-Null
}
if (Test-Path "${LOCAL_PATH}\.zcompdump") {
    Copy-Item "${LOCAL_PATH}\.zcompdump" "${HOME}\.zcompdump" -Force | Out-Null
} else {
    Copy-Item "${LOCAL_PATH}\defaults\.zcompdump" "${HOME}\.zcompdump" -Force | Out-Null
}

#
# Run custom scripts
#

Update-SandboxProgress "Running customization script..."
if ($TARGET_ENVIRONMENT -ne "Sandbox") {
    Write-DateLog "Not running customize script since TARGET_ENVIRONMENT='$TARGET_ENVIRONMENT'." | Write-SetupLog
} elseif (Test-Path "${LOCAL_PATH}\customize.ps1") {
    Write-DateLog "Running customize script." | Write-SetupLog
    PowerShell.exe -ExecutionPolicy Bypass -File "${LOCAL_PATH}\customize.ps1" @args 2>&1 | Write-SetupLog
} elseif (Test-Path "${LOCAL_PATH}\customise.ps1") {
    PowerShell.exe -ExecutionPolicy Bypass -File "${LOCAL_PATH}\customise.ps1" @args 2>&1 | Write-SetupLog
    Write-DateLog "Running customise scripts done." | Write-SetupLog
} else {
    Write-DateLog "No customize scripts found, running defaults\customize-sandbox.ps1." | Write-SetupLog
    PowerShell.exe -ExecutionPolicy Bypass -File "${LOCAL_PATH}\defaults\customize-sandbox.ps1" @args 2>&1 | Write-SetupLog
}

#
# Start sysmon when installation is done
#

Update-SandboxProgress "Starting Sysmon..."
if ("${WSDFIR_SYSMON}" -eq "Yes") {
    & "${TOOLS}\sysinternals\Sysmon64.exe" -accepteula -i "${WSDFIR_SYSMON_CONF}" | Out-Null
}
Write-DateLog "Starting sysmon done." | Write-SetupLog

# Main setup is complete - sandbox is now usable even while background tasks finish.
Set-SandboxProgressReady

# If in verify mode, run install_all and install_verify scripts
if (Test-Path "C:\log\log.txt") {
    # Spawn an independent watchdog process that ensures verify_done is written
    # even if start_sandbox.ps1 hangs (e.g., if an installer blocks indefinitely).
    $watchdogScript = @'
Start-Sleep -Seconds 12600
if (-not (Test-Path "C:\log\verify_done")) {
    Add-Content C:\log\verify.txt "ERROR: Verification watchdog timed out."
    New-Item -ItemType File -Path "C:\log\verify_done" -Force | Out-Null
}
'@
    $watchdogPath = "${WSDFIR_TEMP}\verify_watchdog.ps1"
    Set-Content -Path $watchdogPath -Value $watchdogScript -Encoding UTF8
    Start-Process -WindowStyle Hidden "${POWERSHELL_EXE}" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$watchdogPath`""

    foreach ($scriptName in 'install_all','install_verify') {
        try {
            Set-Content C:\log\verify-progress.txt "Running $scriptName.ps1"
            Write-SynchronizedLog "Running $scriptName.ps1"
            $env:Path = [System.Environment]::GetEnvironmentVariable("Path","User")
            # start_sandbox.ps1 runs hidden, but Start-Process gives the child a new console.
            $child = Start-Process -WindowStyle Hidden -ErrorAction Stop -Wait -PassThru $POWERSHELL_EXE -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File ""$HOME\Documents\tools\install\$scriptName.ps1"""
            if ($child.ExitCode -ne 0) { throw "Exit code $($child.ExitCode)" }
            Write-SynchronizedLog "SUCCESS: $scriptName.ps1 completed."
        } catch { Write-SynchronizedLog "ERROR: $scriptName.ps1 $_" }
    }
    Get-Job | Wait-Job | Out-Null
    foreach ($job in Get-Job) {
        if ($job.State -ne 'Completed') { Write-SynchronizedLog "ERROR: $($job.Name) ended in state $($job.State)" }
        Receive-Job $job 2>&1 >> "$WSDFIR_TEMP\jobs.txt"
        Remove-Job $job
    }

    # Keep the runtime checks independent, including when a script throws.
    foreach ($runtime in 'DotNet','Java','Python') {
        Set-Content C:\log\verify-progress.txt "Checking $runtime compatibility"
        $report = "C:\log\$($runtime.ToLowerInvariant())-tools"
        $options = @{ Path = @("C:\Tools", "C:\git", "C:\venv", $env:ProgramFiles, ${env:ProgramFiles(x86)}) }
        if ($runtime -eq 'Python') { $options = @{ Path = @("C:\venv", "C:\git"); CheckInterpreter = $true } }
        try {
            $global:LASTEXITCODE = 0
            & "$HOME\Documents\scripts\Get-$($runtime)ToolVersions.ps1" @options -FailOnMissing -CsvPath "$report.csv" 6>&1 2>&1 |
                ForEach-Object {
                    if ($_ -is [System.Management.Automation.ErrorRecord]) { Write-SynchronizedLog "ERROR: $runtime $_" }
                    if ($_ -is [System.Management.Automation.InformationRecord]) { "$_" }
                } | Out-File -FilePath "$report.txt" -Encoding utf8 -ErrorAction Stop
            if ($LASTEXITCODE -ne 0) { throw "Check $report.txt and $report.csv" }
            Write-SynchronizedLog "SUCCESS: $runtime compatibility check completed."
        } catch { Write-SynchronizedLog "ERROR: $runtime compatibility check failed. $_" }
    }
}

# Wait for all jobs to finish and clean up
Update-SandboxProgress "Finalizing setup..."
Get-Job | Wait-Job | Out-Null
Get-Job | Receive-Job 2>&1 | Write-SetupLog
Get-Job | Remove-Job | Out-Null

Write-DateLog "Setup done." | Write-SetupLog

$dfirwsFolderDeadline = (Get-Date).AddMinutes(30)
While (! (Test-Path "${WSDFIR_TEMP}\dfirws_folder_done.txt")) {
    if ((Get-Date) -gt $dfirwsFolderDeadline) {
        if (Test-Path C:\log\log.txt) { Write-SynchronizedLog "ERROR: Shortcut creation timed out." }
        Write-DateLog "WARNING: Timed out waiting for dfirws_folder_done.txt. Continuing." | Write-SetupLog
        break
    }
    Start-Sleep -Seconds 1
}

# Generate the first-boot environment report if specified. Always generated in
# verify mode (the report script skips opening it there) so it gets exercised.
if (("${WSDFIR_REPORT}" -eq "Yes") -or (Test-Path "C:\log\log.txt")) {
    Update-SandboxProgress "Generating environment report..."
    try {
        & "${HOME}\Documents\tools\utils\environment-report.ps1" -LogPath "${WSDFIR_TEMP}\start_sandbox.log"
        Write-DateLog "Environment report generated." | Write-SetupLog
    } catch {
        if (Test-Path C:\log\log.txt) { Write-SynchronizedLog "ERROR: Environment report failed. $_" }
        Write-DateLog "WARNING: Could not generate the environment report: $_" | Write-SetupLog
    }
}

if (Test-Path C:\log\log.txt) {
    try {
        $menuMode = if ($WSDFIR_RIGHTCLICK -ne 'Yes') { '-ExpectNone' }
                    elseif (Test-Path C:\log\skip-functional-tests) { '-CheckSamples' }
                    else { '-Run' }
        $shortcutArgs = if ($WSDFIR_START_MENU -eq 'Yes') { @('-StartMenu') } else { @() }
        Set-Content C:\log\verify-progress.txt "Checking desktop and Start Menu shortcuts"
        & $POWERSHELL_EXE -NoProfile -File "$HOME\Documents\tools\utils\test-shortcuts.ps1" @shortcutArgs
        if ($LASTEXITCODE -ne 0) { Write-SynchronizedLog "ERROR: Shortcut verification failed. See shortcut-results.csv." }
        Set-Content C:\log\verify-progress.txt "Checking Explorer registrations"
        & $POWERSHELL_EXE -NoProfile -File "$HOME\Documents\tools\utils\test-context-menus.ps1" -Automated $menuMode *> C:\log\menu-output.txt
        if ($LASTEXITCODE -ne 0) { Write-SynchronizedLog "ERROR: Menu verification failed. See menu-output.txt and context-menu-results.csv." }
        if (-not (Test-Path C:\log\skip-functional-tests)) {
            Set-Content C:\log\verify-progress.txt "Running offline application fixtures"
            & "$HOME\Documents\tools\utils\test-application-fixtures.ps1"
        }
        Set-Content C:\log\verify-complete 'Complete' -ErrorAction Stop
    } catch {
        Write-SynchronizedLog "ERROR: Explorer verification failed. $_"
    } finally {
        New-Item -ItemType File -Path "C:\log\verify_done" -Force | Out-Null
    }
}

Close-SandboxProgress

Exit 0
