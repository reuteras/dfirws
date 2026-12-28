Write-Output "Installing and updating files for dfirws"

$source = "M:\IT\dfirws"
if (! (Test-Path "${source}\dfirws.ps1")) {
	Write-Output "Mounting M: since its missing from your computer"
	net use M: \\ad.polisen.se\Common | Out-Null
}

if (! (Test-Path "${HOME}\dfirws")) {
	Write-Output "Creating directory ${HOME}\dfirws for dfirws"
	mkdir "${HOME}\dfirws" | Out-Null

	Set-Location "${HOME}\dfirws"

	Write-Output "Copy initial zip file"
	Copy-Item "${source}\dfirws.zip" .
	Write-Output "Expand zip"
	tar -xf dfirws.zip | Out-Null
	Write-Output "Remove zip"
	Remove-Item dfirws.zip
}

$folders = "local", "readonly", "readwrite", "local\defaults", "local\tabby", "local\vscode"
foreach ($folder in $folders) {
	if (! (Test-Path "${HOME}\dfirws\$folder")) {
		mkdir "${HOME}\dfirws\$folder" | Out-Null
	}
}

Write-Output "Update downloads"
Robocopy.exe /MT:96 /MIR "${source}\dfirws\downloads" "${HOME}\dfirws\downloads"  | Out-Null

Write-Output "Update enrichments"
Robocopy.exe /MT:96 /MIR "${source}\dfirws\enrichment" "${HOME}\dfirws\enrichment"  | Out-Null

Write-Output "Update local defaults"
Robocopy.exe /MT:96 /MIR "${source}\dfirws\local\defaults" "${HOME}\dfirws\local\defaults"  | Out-Null

Write-Output "Update mount"
Robocopy.exe /MT:96 /MIR "${source}\dfirws\mount" "${HOME}\dfirws\mount" | Out-Null

Write-Output "Update resources"
Robocopy.exe /MT:96 /MIR "${source}\dfirws\resources" "${HOME}\dfirws\resources" | Out-Null

Write-Output "Update setup."
Robocopy.exe /MT:96 /MIR "${source}\dfirws\setup" "${HOME}\dfirws\setup" /XF "config.txt" | Out-Null

Write-Output "Update docs."
Robocopy.exe /MT:96 /MIR "${source}\dfirws\docs" "${HOME}\dfirws\docs" | Out-Null

Write-Output "Update other files."
if (Test-Path "${PWD}\dfirws.ps1" ) {
	Copy-Item "${source}\dfirws.ps1" "${PWD}\dfirws.ps1" | Out-Null
}

Copy-Item "${source}\dfirws\README.md" "${HOME}\dfirws\README.md" | Out-Null

if ( -not (Test-Path -Path "${HOME}\dfirws\dfirws.wsb" -PathType Leaf )) {
	Write-Output "Create default dfirws.wsb"
	(Get-Content "${HOME}\dfirws\resources\templates\dfirws.wsb.template").replace("__SANDBOX__", "${HOME}\dfirws") | Set-Content "${HOME}\dfirws\dfirws.wsb"
}

if($Null -eq (Get-Process "WindowsSandbox" -ea SilentlyContinue) ){
	Write-Output "Starting sandbox."
	& "${HOME}\dfirws\dfirws.wsb"
} else {
	Write-Output "Sandbox is running and can only run one at the time."
}
