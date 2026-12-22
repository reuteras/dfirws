# The Corretto installer uses a versioned directory. Explorer does not inherit
# the updated sandbox PATH, so resolve the installed runtime explicitly.
param(
    [Parameter(Mandatory)][ValidateSet('Recaf','BCV','MsgViewer')][string]$Viewer,
    [Parameter(Mandatory)][string]$Path
)
$java = Get-ChildItem -Path 'C:\Program Files\Amazon Corretto\*\bin\java.exe' -File |
    Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
if (!$java) { throw 'Amazon Corretto was not found.' }
if ($Viewer -eq 'Recaf') {
    & $java.FullName --module-path C:\Tools\javafx-sdk\lib --add-modules javafx.controls -jar C:\Tools\lib\recaf.jar -i $Path
} elseif ($Viewer -eq 'MsgViewer') {
    & $java.FullName -jar C:\Tools\lib\msgviewer.jar $Path
} else {
    & $java.FullName -Xmx3G -jar C:\Tools\lib\BCV.jar $Path
}
