#
# Create the dfirws folder on the desktop and in the Start menu.
#
# The shortcuts come from the Shortcuts field in TOOL_DEFINITIONS. Add or change
# them there, not in this file. downloadFiles.ps1 packs them in shortcuts.zip.
#

Write-DateLog "Starting dfirws_folder.ps1"

. "${PSScriptRoot}\..\shared.ps1"

$TERMINAL_INSTALL_DIR = ((Get-ChildItem "$env:ProgramFiles\Windows Terminal").Name | findstr "terminal" | Select-Object -Last 1)
$TERMINAL_INSTALL_LOCATION = "$env:ProgramFiles\Windows Terminal\$TERMINAL_INSTALL_DIR"
$CLI_TOOL = "${TERMINAL_INSTALL_LOCATION}\wt.exe"
$CLI_TOOL_ARGS = "${TERMINAL_TAB_ARGS} C:\Program Files\PowerShell\7\pwsh.exe -NoExit"

New-Item -Force -ItemType Directory "${HOME}\Desktop\dfirws" | Out-Null

$archive = @{
    Path        = "${SETUP_PATH}\dfirws\shortcuts.zip"
    Destination = "${HOME}\Desktop\dfirws"
    UserHome    = "${HOME}"
    Terminal    = "${CLI_TOOL}"
}
if ("${WSDFIR_START_MENU}" -eq "Yes") {
    $archive.StartMenu = "C:\ProgramData\Microsoft\Windows\Start Menu\Programs"
}
$unpacked = $false
try {
    $unpacked = Expand-ShortcutArchive @archive
} catch {
    Write-DateLog "WARNING: Could not unpack shortcuts.zip: $_"
}

if (!$unpacked) {
    # Another user name or terminal version, for example in a VM: create the
    # shortcuts one by one.
    Write-DateLog "Creating the shortcuts from dfirws_folder_*.ps1."
    $FOLDER_SCRIPTS = Get-ChildItem -Path "${SETUP_PATH}\dfirws" -Filter "dfirws_folder_*.ps1" -ErrorAction SilentlyContinue
    foreach ($script in $FOLDER_SCRIPTS) {
        Write-SynchronizedLog "Running dfirws folder script: $($script.FullName)"
        & $script.FullName
    }

    # Copy shortcuts to Start menu
    if ("${WSDFIR_START_MENU}" -eq "Yes") {
        ${sourceDir} = "${HOME}\Desktop\dfirws"
        ${DestinationDir} = "C:\ProgramData\Microsoft\Windows\Start Menu\Programs"

        if (-not (Test-Path -Path ${DestinationDir})) {
            New-Item -Force -ItemType Directory -Path ${DestinationDir}
        }

        # Find all files in the source directory, including subdirectories
        $files = Get-ChildItem -Path ${sourceDir} -Recurse -File

        foreach ($file in $files) {
            $newFolderName = "dfirws - " + $file.DirectoryName.Replace($sourceDir, '').TrimStart('\').Replace('\', ' - ').Replace('\', ' - ').Replace('\', ' - ')
            $newFolderPath = Join-Path -Path $DestinationDir -ChildPath $newFolderName

            # Ensure the new folder exists
            if (-not (Test-Path -Path $newFolderPath)) {
                New-Item -Force -ItemType Directory -Path $newFolderPath | Out-Null
            }

            # Define the new file path within the new folder structure
            $newFilePath = Join-Path -Path $newFolderPath -ChildPath $file.Name

            # Copy the file to the new location
            Copy-Item -Path $file.FullName -Destination $newFilePath | Out-Null
        }

        Write-DateLog "Files have been copied to the destination directory: ${DestinationDir}"
    }
}

# Pin to explorer
$shell = new-object -com "Shell.Application"
$folder = ${shell}.Namespace("${HOME}\Desktop")
$item = ${folder}.Parsename('dfirws')
$verb = ${item}.Verbs() | Where-Object { $_.Name -like 'Pin to *Quick access' }
if ("${verb}") {
    ${verb}.DoIt()
}

Write-DateLog "dfirws_folder.ps1 done"

Write-Output "" > "${WSDFIR_TEMP}\dfirws_folder_done.txt"
