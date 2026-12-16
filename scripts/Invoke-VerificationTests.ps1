# Isolate Pester and its exit status from downloadFiles.ps1.
$ErrorActionPreference = 'Stop'
Import-Module Pester -MinimumVersion 5.0
$config = New-PesterConfiguration
$config.Run.Path = './tests'
$config.Run.PassThru = $true
$config.TestResult.Enabled = $true
$config.TestResult.OutputPath = './log/pester-results.xml'
$result = Invoke-Pester -Configuration $config
if ($result.Result -ne 'Passed' -or !$result.TotalCount) { exit 1 }
