BeforeAll {
    $path = "$PSScriptRoot/../resources/download/common.ps1"
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)
    foreach ($name in 'Invoke-CurlRequest', 'Get-DownloadUrlFromPage', 'Get-FileFromUri') {
        $function = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name }, $true)
        # Get-FileFromUri finds the workspace from $PSScriptRoot.
        . ([scriptblock]::Create($function.Extent.Text.Replace('$PSScriptRoot', '$TEST_SCRIPTS')))
    }
    function Write-SynchronizedLog { param($Message) $script:log += $Message }
    function Compare-ToolsDownloaded { param($URL, $AppName) $null = $URL, $AppName; $script:known }
    function Update-ToolsDownloaded { param($URL, $Name, $Path) $null = $URL, $Name, $Path }
    function rclone { Copy-Item -LiteralPath $args[-2] -Destination $args[-1] -Force }

    # Stands in for curl.exe: fails $script:failures times and then works.
    function Invoke-TestCurl {
        $script:calls += , @($args)
        $output = $args[[array]::IndexOf($args, '--output') + 1]
        $etag = $args[[array]::IndexOf($args, '--etag-save') + 1]
        if ($args -contains '--etag-save') { Set-Content -LiteralPath $etag '"etag-from-server"' }
        if ($script:calls.Count -le $script:failures) {
            if ($args -contains '--output') { Set-Content -LiteralPath $output 'part' }
            $global:LASTEXITCODE = 35
            return
        }
        $global:LASTEXITCODE = 0
        if ($args -contains '--output') {
            if (!$script:notModified) { Set-Content -LiteralPath $output 'complete' -NoNewline }
        } else { $script:page }
    }
    $CURL = 'Invoke-TestCurl'
    $null = $CURL
}

Describe 'Download retries' {
    BeforeEach {
        $script:calls = @()
        $script:log = @()
        $script:failures = 0
        $script:page = '<a>"AssetUri":"https://host/tool/1.2/"</a>'
        $script:known = $false
        $script:notModified = $false
        Mock Start-Sleep { }
    }

    It 'does not force IPv4 or wait when the first attempt works' {
        Invoke-CurlRequest -Url 'https://host/' | Should -Be $page
        $calls.Count | Should -Be 1
        $calls[0] | Should -Not -Contain '--ipv4'
        Should -Not -Invoke Start-Sleep
        $log | Should -BeNullOrEmpty
    }

    It 'uses only IPv4 for the last half of the attempts' {
        $script:failures = 6
        Invoke-CurlRequest -Url 'https://host/' | Should -BeNullOrEmpty
        $LASTEXITCODE | Should -Be 35
        ($calls | ForEach-Object { $_ -contains '--ipv4' }) -join ',' | Should -Be 'False,False,False,True,True,True'
    }

    It 'does not log a retry as an error' {
        $script:failures = 3
        Get-DownloadUrlFromPage -Url 'https://host/' -RegEx '"AssetUri":"[^"]+"' | Should -Be '"AssetUri":"https://host/tool/1.2/"'
        $calls.Count | Should -Be 4
        $log.Count | Should -Be 3
        $log -match 'error|warning|failed' | Should -BeNullOrEmpty
    }

    It 'reports a page that cannot be reached' {
        $script:failures = 100
        Get-DownloadUrlFromPage -Url 'https://host/' -RegEx 'x' | Should -Be ''
        $calls.Count | Should -Be 6
        $log[-1] | Should -BeLike 'Failed to get download URL*'
    }

    It 'still loads a page again when the text is missing' {
        Get-DownloadUrlFromPage -Url 'https://host/' -RegEx 'missing' | Should -Be ''
        $calls.Count | Should -Be 3
    }

    It 'finds the first and last URL when the page is a single line' {
        $script:page = '[{"url":"https://host/v1/a.zip"},{"url":"https://host/v2/a.zip"}]'
        Get-DownloadUrlFromPage -Url 'https://host/' -RegEx 'https://[^"]*a\.zip' | Should -Be 'https://host/v1/a.zip'
        Get-DownloadUrlFromPage -Url 'https://host/' -RegEx 'https://[^"]*a\.zip' -last | Should -Be 'https://host/v2/a.zip'
    }

    It 'skips the download when the URI is <Name>' -TestCases @(
        @{ Name = 'empty'; Uri = '' }
        @{ Name = 'not a web address'; Uri = 'download/a.zip' }
    ) {
        # Any other output would make the result true for the caller.
        function Write-DateLog { param($Message) $Message }
        $result = @(Get-FileFromUri -Uri $Uri -FilePath './downloads/a.zip')
        $result.Count | Should -Be 1
        $result[0] | Should -BeFalse
        $calls.Count | Should -Be 0
        $log[-1] | Should -BeLike 'Error:*./downloads/a.zip*'
    }

    # Get-FileFromUri uses Windows paths.
    Context 'Files' -Skip:(!$IsWindows) {
        BeforeEach {
            $root = Join-Path $TestDrive ([guid]::NewGuid())
            $TEST_SCRIPTS = Join-Path $root 'resources/download'
            $null = New-Item -ItemType Directory $TEST_SCRIPTS, "$root/downloads/.etag", "$root/tmp"
            Push-Location $root
        }
        AfterEach { Pop-Location }

        It 'saves the file and its etag after a retry' {
            $script:failures = 2
            Get-FileFromUri -Uri 'https://host/a.zip' -FilePath './downloads/a.zip' | Should -BeTrue
            Get-Content "$root/downloads/a.zip" | Should -Be 'complete'
            $etags = @(Get-ChildItem "$root/downloads/.etag" -File)
            $etags.Count | Should -Be 1
            $etags[0].Extension | Should -Be ''
        }

        It 'reports a failed download and keeps the old file' {
            $script:failures = 100
            Set-Content "$root/downloads/a.zip" 'old' -NoNewline
            $result = @(Get-FileFromUri -Uri 'https://host/a.zip' -FilePath './downloads/a.zip')
            $result.Count | Should -Be 1
            $result[0] | Should -BeFalse
            Get-Content "$root/downloads/a.zip" | Should -Be 'old'
            $log[-1] | Should -BeLike 'ERROR: Failed to download*curl exit code 35*'
            Get-ChildItem "$root/downloads/.etag", "$root/tmp" -File -Recurse | Should -BeNullOrEmpty
        }

        It 'keeps the file when the server says it has not changed' {
            $script:known = $true
            $script:notModified = $true
            Set-Content "$root/downloads/a.zip" 'old' -NoNewline
            Get-FileFromUri -Uri 'https://host/a.zip' -FilePath './downloads/a.zip' | Should -BeFalse
            Get-Content "$root/downloads/a.zip" | Should -Be 'old'
            $log[-1] | Should -BeLike 'Already downloaded*'
        }
    }
}
