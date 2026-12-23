# Lock shared by downloadFiles.ps1 and Invoke-SandboxTest.ps1. Only one sandbox can
# run at a time, so a test sandbox must not start while downloads use build sandboxes.
# Returns an open file to dispose when done, or $null if another process holds the lock.
function Enter-SandboxLock {
    param([Parameter(Mandatory)][string]$Root)

    $directory = Join-Path $Root 'tmp'
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    foreach ($attempt in 1, 2) {
        try {
            return [IO.File]::Open((Join-Path $directory 'sandbox.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
        } catch [IO.IOException] {
            # A run stopped with Ctrl+C in this window leaves the file open until it is collected.
            [GC]::Collect()
            [GC]::WaitForPendingFinalizers()
        }
    }
}
