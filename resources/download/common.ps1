$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

. ".\setup\shared.ps1"

$CONFIGURATION_FILES = ".\local"
$SETUP_PATH = ".\downloads"
$WSDFIR_TEMP = "C:\tmp"
$TOOLS = ".\mount\Tools"
$SANDBOX_TOOLS = "C:\Tools"

$null=$CONFIGURATION_FILES
$null=$SANDBOX_TOOLS
$null=$SETUP_PATH
$null=$WSDFIR_TEMP
$null=$TOOLS

if (!(Test-Path variable:GIT_FILE)) {
    $GIT_FILE = "C:\Program Files\Git\usr\bin\file.exe"
}

# Resolve 7-Zip path: check PATH first, then common install locations
function Get-SevenZip {
    if (Get-Command "7z.exe" -ErrorAction SilentlyContinue) { return "7z.exe" }
    return @("${env:ProgramFiles}\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") |
        Where-Object { Test-Path $_ } | Select-Object -First 1
}
$SEVENZIP = Get-SevenZip
$null = $SEVENZIP

function ConvertTo-Icon {
    Param(
        [Parameter(Mandatory=$True)] $bitmapPath,
        [Parameter(Mandatory=$True)] $iconPath
    )

    if (Test-Path $bitmapPath) {
        $b = [System.Drawing.Bitmap]::FromFile($bitmapPath)
        $icon = [System.Drawing.Icon]::FromHandle($b.GetHicon())
        $file = New-Object System.IO.FileStream($iconPath, 'OpenOrCreate')
        $icon.Save($file)
        $file.Close()
        $icon.Dispose()
    } else {
        Write-Warning "$BitmapPath does not exist"
    }
}

$CURL = "C:\Windows\system32\curl.exe"

# Runs curl and retries when the connection fails. Some hosts reset many IPv6 connections,
# so the last half of the attempts use IPv4 only. Returns the output of the last attempt.
# $LASTEXITCODE is 0 on success. HTTP errors such as 404 are not connection errors.
function Invoke-CurlRequest {
    param (
        [Parameter(Mandatory=$True)] [string]$Url,
        [Parameter(Mandatory=$False)] [string[]]$Arguments = @(),
        [Parameter(Mandatory=$False)] [int[]]$DelaySeconds = @(2, 4, 8, 16, 30)
    )

    $attempts = $DelaySeconds.Count + 1
    for ($attempt = 1; $attempt -le $attempts; $attempt++) {
        [string[]]$ipArgs = if ($attempt -gt $attempts / 2) { @("--ipv4") } else { @() }
        $output = & $CURL @ipArgs @Arguments "$Url"
        if ($LASTEXITCODE -eq 0 -or $attempt -eq $attempts) {
            return $output
        }
        # Avoid words that the log check reports: a later attempt often works.
        Write-SynchronizedLog "No answer from $Url (curl exit code ${LASTEXITCODE}, attempt $attempt of $attempts). Trying again."
        Start-Sleep -Seconds $DelaySeconds[$attempt - 1]
    }
}

function Get-FileFromUri {
    Param (
        # Empty when Get-DownloadUrlFromPage found no URL. Handled below.
        [Parameter(Mandatory=$True)] [AllowEmptyString()] [string]$Uri,
        [Parameter(Mandatory=$True)] [string]$FilePath,
        [Parameter(Mandatory=$False)] [string]$CheckURL = "",
        [Parameter(Mandatory=$False)] [string]$check = "",
        [Parameter(Mandatory=$False)] [string]$Sha256 = ""
    )

    # Log to the file only: Write-DateLog would become part of the returned value,
    # and the caller would see it as true.
    if ([string]::IsNullOrWhiteSpace($Uri)) {
        Write-SynchronizedLog "Error: Empty URI provided for $FilePath. Skipping download."
        return $false
    }

    if ($Uri -notmatch '^https?://') {
        Write-SynchronizedLog "Error: Invalid URI '$Uri' for $FilePath. URI must start with http:// or https://. Skipping download."
        return $false
    }

    Write-SynchronizedLog "Downloading $Uri to $FilePath. CheckURL: $CheckURL."

    $fileDownloadedOrChanged = $false

    if ((Test-Path -Path "$FilePath") -and $CheckURL -eq "Yes") {
        if (Compare-ToolsDownloaded -URL $Uri -AppName ([System.IO.FileInfo]$FilePath).Name) {
            Write-SynchronizedLog "File $FilePath already downloaded according to tools_downloaded.csv."
            return $false
        }
    }

    if (Test-Path -Path "$FilePath") {
        $filePathHash = Get-FileHash -Path $FilePath -Algorithm SHA256 | Select-Object -ExpandProperty Hash
    } else {
        $filePathHash = ""
    }

    # Remove any leading '..' from the file path and set up temporary file path and final file path
    $CleanPath = $FilePath -replace "^..", ""
    $TmpFilePath= "$PSScriptRoot\..\..\tmp\$CleanPath"
    $FilePath = "$PSScriptRoot\..\..\$CleanPath"
    $downloaded = $false

    If (! ( Test-Path ([System.IO.FileInfo]$FilePath).DirectoryName )) {
        New-Item ([System.IO.FileInfo]$FilePath).DirectoryName -force -type directory | Out-Null
    }

    If (! ( Test-Path ([System.IO.FileInfo]$TmpFilePath).DirectoryName )) {
        New-Item ([System.IO.FileInfo]$TmpFilePath).DirectoryName -force -type directory | Out-Null
    }

    $stringAsStream = [System.IO.MemoryStream]::new()
    $writer = [System.IO.StreamWriter]::new($stringAsStream)
    $writer.write("$Uri")
    $writer.Flush()
    $stringAsStream.Position = 0
    $UriHash = $(Get-FileHash -InputStream $stringAsStream -Algorithm SHA256 | Select-Object -ExpandProperty Hash)
    $ETAG_FILE = "$PSScriptRoot\..\..\downloads\.etag\${UriHash}"

    # The etag and the file date only say something about a file downloaded from this URI.
    # A 304 from -z also saves the etag, so without this a changed URI never replaces the file.
    $fileIsFromUri = (Test-Path "$FilePath") -and (Compare-ToolsDownloaded -URL $Uri -AppName ([System.IO.FileInfo]$FilePath).Name)
    if (! $fileIsFromUri) {
        Remove-Item -Force "${ETAG_FILE}" -ErrorAction SilentlyContinue
    }

    if ("Yes" -eq "${CheckURL}") {
        $ETAG_FLAGS = @()
        $Z_FLAGS = @()
    } else {
        if (Test-Path "${ETAG_FILE}") {
            $ETAG_FLAGS = @("--etag-compare", "${ETAG_FILE}", "--etag-save", "${ETAG_FILE}.new")
        } else {
            $ETAG_FLAGS = @("--etag-save", "${ETAG_FILE}.new")
        }
        if ($fileIsFromUri) {
            $Z_FLAGS = @("-z", "$FilePath")
        } else {
            $Z_FLAGS = @()
        }
    }

    Remove-Item -Force $TmpFilePath, "${ETAG_FILE}.new" -ErrorAction SilentlyContinue

    if ($Uri -like "*github.com*" -and "" -ne $GH_USER -and "" -ne $GH_PASS) {
        $GH_FLAGS = @("-u", "${GH_USER}:${GH_PASS}")
    } else {
        $GH_FLAGS = @()
    }

    if ($Uri -like "*sourceforge.net*") {
        $UA_FLAGS = @("--user-agent", "Wget x64")
    } elseif ($Uri -like "*.amazonaws.com*") {
        $UA_FLAGS = @("--user-agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36")
    } elseif ($Uri -like "*marketplace.visualstudio.com*") {
        # The marketplace can send the file compressed.
        $UA_FLAGS = @("--compressed")
    } else {
        $UA_FLAGS = @()
    }

    $FLAGS = $ETAG_FLAGS + $Z_FLAGS + $GH_FLAGS + $UA_FLAGS + @("-L", "--silent", "--output", "$TmpFilePath")
    Invoke-CurlRequest -Url $Uri -Arguments $FLAGS | Out-Null
    if ($LASTEXITCODE -ne 0) {
        # Log to the file only: Write-DateLog would become part of the returned value.
        Write-SynchronizedLog "ERROR: Failed to download '$Uri' (curl exit code ${LASTEXITCODE})."
        # The file can be incomplete, so neither it nor its etag is used.
        Remove-Item -Force $TmpFilePath, "${ETAG_FILE}.new" -ErrorAction SilentlyContinue
        return $false
    }
    if (Test-Path $TmpFilePath) {
        Write-SynchronizedLog "Downloaded $Uri to $FilePath."
        $downloaded = $true
    }
    if ((Test-Path "${ETAG_FILE}.new") -and (Get-Item "${ETAG_FILE}.new").Length -ge 10) {
        Move-Item -Force "${ETAG_FILE}.new" $ETAG_FILE
    } else {
        Remove-Item -Force "${ETAG_FILE}.new" -ErrorAction SilentlyContinue
        # The old etag does not belong to a new file.
        if ($downloaded) { Remove-Item -Force $ETAG_FILE -ErrorAction SilentlyContinue }
    }

    if (Test-Path $TmpFilePath) {
        $TmpFilePathHash = Get-FileHash -Path $TmpFilePath -Algorithm SHA256 | Select-Object -ExpandProperty Hash
    } else {
        $TmpFilePathHash = ""
    }

    if ($TmpFilePathHash -ne $filePathHash) {
        $fileDownloadedOrChanged = $true
    }

    if ($downloaded) {
        if ($check -ne "" ) {
            $FILE_TYPE = & "$GIT_FILE" -b "$TmpFilePath"
            # Check if the file type is correct. Git file returns "data" for some zip
            # files and "Microsoft OOXML" for zips whose first entry looks like an
            # Office document (RLEAPP and VLEAPP portable releases).
            if (!(($FILE_TYPE | Select-String -Pattern $check -Quiet) -or ($check -eq "Zip archive data" -and $FILE_TYPE -in @("data", "Microsoft OOXML")))) {
                Write-SynchronizedLog "Error: Received file, ${FilePath}, is not the correct type. Type: $FILE_TYPE"
                Remove-Item $TmpFilePath -Force | Out-Null
                return $false
            }
        }
        if ($Sha256 -ne "" -and $TmpFilePathHash -ne $Sha256.ToUpper()) {
            Write-SynchronizedLog "Error: SHA256 of ${FilePath} is ${TmpFilePathHash}, expected $($Sha256.ToUpper()). Not using the download."
            Write-DateLog "ERROR: SHA256 mismatch for $Uri (got ${TmpFilePathHash}, expected $($Sha256.ToUpper()))."
            Remove-Item $TmpFilePath -Force | Out-Null
            return $false
        }
        if ($Sha256 -ne "") {
            Write-SynchronizedLog "SHA256 of ${FilePath} matches the published checksum."
        }
        try {
            $result = rclone --log-level ERROR copyto --metadata --inplace --checksum "${TmpFilePath}" "${FilePath}" | Out-String
            if ("" -eq $result) {
                $result = "OK status from rclone copyto '${TmpFilePath}' '${FilePath}'."
            }
        }
        catch {
            $exceptionMessage = $_.Exception.Message
            Write-SynchronizedLog "Failed to rclone copyto '${TmpFilePath}' '${FilePath}': $exceptionMessage"
        }
        Write-SynchronizedLog "$result"
        Remove-Item $TmpFilePath -Force | Out-Null
        Update-ToolsDownloaded -URL $Uri -Name ([System.IO.FileInfo]$FilePath).Name -Path $FilePath
    } else {
        Write-SynchronizedLog "Already downloaded $Uri according to etag (${ETAG_FILE})."
        return $false
    }

    return $fileDownloadedOrChanged
}

# Saves GitHub repository and release metadata to a cache file for documentation generation.
# This reuses data already fetched by Get-GitHubRelease to avoid duplicate API calls.
# Returns "valid", "invalid" (rejected by GitHub) or "unknown" (could not check).
function Test-GitHubToken {
    param (
        [Parameter(Mandatory = $true)] [string] $User,
        [Parameter(Mandatory = $true)] [string] $Token
    )
    try {
        $status = curl.exe --silent --max-time 20 -o NUL -w "%{http_code}" -u "${User}:${Token}" "https://api.github.com/user"
    } catch {
        return "unknown"
    }
    if ($status -eq "200") { return "valid" }
    if ($status -eq "401") { return "invalid" }
    return "unknown"
}

function Save-GitHubRepoMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    param (
        [Parameter(Mandatory=$True)] [string]$Repo,
        [Parameter(Mandatory=$False)] $ReleaseData = $null
    )

    $metadataDir = "$PSScriptRoot\..\..\downloads\.metadata\github"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    $safeRepo = $Repo -replace "/", "_"
    $metadataFile = "$metadataDir\${safeRepo}.json"

    # Fetch repo-level metadata (description, license, homepage, topics)
    $repoUrl = "https://api.github.com/repos/$Repo"
    try {
        $repoData = curl.exe --silent -L -u "${GH_USER}:${GH_PASS}" $repoUrl | ConvertFrom-Json
    } catch {
        Write-SynchronizedLog "Warning: Could not fetch repo metadata for $Repo."
        return
    }

    if ($null -eq $repoData) {
        Write-SynchronizedLog "Warning: GitHub API returned no data for $Repo."
        return
    }

    if ($repoData.PSObject.Properties['message']) {
        Write-SynchronizedLog "Warning: GitHub API returned no data for $Repo."
        return
    }

    $releaseInfo = $null
    if ($null -ne $ReleaseData) {
        $releaseBody = $ReleaseData.body
        if ($null -ne $releaseBody) {
            if ($releaseBody.Length -gt 500) {
                $releaseBody = $releaseBody.Substring(0, 500) + "..."
            }
        }

        $releaseInfo = [ordered]@{
            TagName    = $ReleaseData.tag_name
            Name       = $ReleaseData.name
            PublishedAt = $ReleaseData.published_at
            Body       = $releaseBody
            Prerelease = $ReleaseData.prerelease
        }
    }

    $licenseInfo = $null
    if ($null -ne $repoData.license) {
        $licenseInfo = [ordered]@{
            Name   = $repoData.license.name
            SpdxId = $repoData.license.spdx_id
            Url    = $repoData.license.url
        }
    }

    $metadata = [ordered]@{
        Repo         = $Repo
        Name         = $repoData.name
        FullName     = $repoData.full_name
        Description  = $repoData.description
        Homepage     = $repoData.homepage
        License      = $licenseInfo
        Topics       = $repoData.topics
        Language     = $repoData.language
        Owner        = $repoData.owner.login
        Stars        = $repoData.stargazers_count
        HtmlUrl      = $repoData.html_url
        Archived     = $repoData.archived
        LatestRelease = $releaseInfo
        FetchedAt    = (Get-Date).ToString("s")
    }

    Set-Content -Path $metadataFile -Value ($metadata | ConvertTo-Json -Depth 4)
    Write-SynchronizedLog "Saved GitHub metadata for $Repo to $metadataFile."
}

# Saves winget package metadata to a cache file for documentation generation.
function Save-WingetMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    param (
        [Parameter(Mandatory=$True)] [string]$AppName,
        [Parameter(Mandatory=$False)] [string]$Version = ""
    )

    $metadataDir = "$PSScriptRoot\..\..\downloads\.metadata\winget"
    if (!(Test-Path $metadataDir)) {
        New-Item -ItemType Directory -Force -Path $metadataDir | Out-Null
    }

    $metadataFile = "$metadataDir\${AppName}.json"

    try {
        $showOutput = winget show --exact --id "$AppName" 2>&1 | Out-String
    } catch {
        Write-SynchronizedLog "Warning: Could not fetch winget metadata for $AppName."
        return
    }

    $metadata = [ordered]@{
        AppId     = $AppName
        FetchedAt = (Get-Date).ToString("s")
    }

    # winget show's first line is "Found <Name> [<Id>]", not a "Name:" field,
    # so it has to be pulled out separately before the generic "Key: Value" loop.
    if ($showOutput -match "(?m)^Found\s+(.+?)\s+\[.+?\]\s*$") {
        $metadata["Name"] = $Matches[1].Trim()
    }

    foreach ($line in ($showOutput -split "`n")) {
        $line = $line.Trim()
        if ($line -match "^(.+?):\s+(.+)$") {
            $key = $Matches[1].Trim()
            $value = $Matches[2].Trim()
            switch ($key) {
                "Name"            { $metadata["Name"] = $value }
                "Publisher"       { $metadata["Publisher"] = $value }
                "Version"         { $metadata["Version"] = $value }
                "Publisher Url"   { $metadata["PublisherUrl"] = $value }
                "Publisher Support Url" { $metadata["PublisherSupportUrl"] = $value }
                "Author"          { $metadata["Author"] = $value }
                "Description"     { $metadata["Description"] = $value }
                "Homepage"        { $metadata["Homepage"] = $value }
                "License"         { $metadata["License"] = $value }
                "License Url"     { $metadata["LicenseUrl"] = $value }
                "Copyright"       { $metadata["Copyright"] = $value }
                "Copyright Url"   { $metadata["CopyrightUrl"] = $value }
                "Release Notes Url" { $metadata["ReleaseNotesUrl"] = $value }
                "Tags"            { $metadata["Tags"] = $value }
                "Installer Type"  { $metadata["InstallerType"] = $value }
            }
        }
    }

    if ($Version -ne "") {
        $metadata["Version"] = $Version
    }

    Set-Content -Path $metadataFile -Value ($metadata | ConvertTo-Json -Depth 4)
    Write-SynchronizedLog "Saved winget metadata for $AppName to $metadataFile."
}

# Retrieves the download URL for a GitHub release based on a provided regex match.
function Get-DownloadUrl {
    Param (
        [Parameter(Mandatory=$True)] [string]$releases,
        [Parameter(Mandatory=$True)] [string]$match
    )
    try {
        if ($GH_USER -eq "" -or $GH_PASS -eq "") {
            $downloads = (curl.exe --silent -L $releases | ConvertFrom-Json)[0].assets.browser_download_url
        } else {
            $downloads = (curl.exe --silent -L -u "${GH_USER}:${GH_PASS}" $releases | ConvertFrom-Json)[0].assets.browser_download_url
        }
    }
    catch {
        $downloads = ""
    }

    if (!$downloads) {
        try {
            if ($GH_USER -eq "" -or $GH_PASS -eq "") {
                $downloads = (curl.exe --silent -L $releases | ConvertFrom-Json).assets[0].browser_download_url
            } else {
                $downloads = (curl.exe --silent -L -u "${GH_USER}:${GH_PASS}" $releases | ConvertFrom-Json).assets[0].browser_download_url
            }
        }
        catch {
            $downloads = ""
        }
    }

    if (!$downloads) {
        return ""
    }

    if ( ( Write-Output $downloads | Measure-Object -word ).Words -gt 1 ) {
        return $downloads -replace ' ', "`r`n" | findstr /R $match | findstr /R /V "darwin \.sig blockmap \.sha256 \.asc" | Select-Object -First 1
    } else {
        return $downloads
    }
}

# Retrieves the download URL for the latest release of a GitHub repository.
function Get-GitHubRelease {
    Param (
        [Parameter(Mandatory=$True)] [string]$repo,
        [Parameter(Mandatory=$True)] [string]$path,
        [Parameter(Mandatory=$True)] [string]$match,
        [Parameter(Mandatory=$False)] [string]$version = "latest",
        [Parameter(Mandatory=$False)] [string]$check = "",
        [Parameter(Mandatory=$False)] [bool]$download = $true
    )

    $Url = ""
    $matchedRelease = $null
    $matchedAsset = $null

    if ($version -eq "latest") {
        Write-SynchronizedLog "Getting the latest release for $repo."

        $releasesURL = "https://api.github.com/repos/$repo/releases/latest"
        $latest_release = curl.exe --silent -L -u "${GH_USER}:${GH_PASS}" $releasesURL | ConvertFrom-Json

        foreach ($asset in $latest_release.assets) {
            if ($asset.browser_download_url -match $match) {
                $Url = $asset.browser_download_url
                $matchedRelease = $latest_release
                $matchedAsset = $asset
                Write-SynchronizedLog "Found download URL: $Url"
            }
        }
    }

    if (!$Url) {
        if ($version -eq "latest") {
            Write-SynchronizedLog "No download URL found for $repo. Trying without 'latest'."
            }
        $releasesURL = "https://api.github.com/repos/$repo/releases"
        $releases = curl.exe --silent -L -u "${GH_USER}:${GH_PASS}" "$releasesURL" | ConvertFrom-Json

        :releaseLoop foreach ($release in $releases) {
            foreach ($asset in $release.assets) {
                if ($asset.browser_download_url -match $match) {
                    if ($release.tag_name -eq $version) {
                        $Url = $asset.browser_download_url
                        $matchedRelease = $release
                        $matchedAsset = $asset
                        Write-SynchronizedLog "Found download URL: $Url"
                        break releaseLoop
                    } elseif ($version -eq "latest") {
                        $Url = $asset.browser_download_url
                        $matchedRelease = $release
                        $matchedAsset = $asset
                        Write-SynchronizedLog "Found download URL: $Url"
                        break releaseLoop
                    }
                }
            }
        }
    }

    # If still no download URL is found, try getting the tarball URL
    if ( !$Url ) {
        $releases = "https://api.github.com/repos/$repo/releases/latest"
        $Url = (curl.exe --silent -L -u "${GH_USER}:${GH_PASS}" $releases | ConvertFrom-Json).zipball_url

        if ( !$Url) {
            Write-SynchronizedLog "Error: Can't find a file to download for repo $repo."
            Write-DateLog "ERROR: Can't find a file to download for repo $repo."
            return $false
        } else {
            Write-SynchronizedLog "Using tarball URL for $repo."
        }
    }

    # Cache repository and release metadata for documentation generation
    Save-GitHubRepoMetadata -Repo $repo -ReleaseData $matchedRelease

    Write-SynchronizedLog "Using $Url for $repo."
    if ($download -eq $false) {
        return $Url
    }
    $sha256 = Get-GitHubAssetSha256 -Release $matchedRelease -Asset $matchedAsset -Repo $repo
    return Get-FileFromUri -uri $Url -FilePath $path -CheckURL "Yes" -check $check -Sha256 $sha256
}

# Returns the published SHA256 of a release asset, or "" if the release has none.
# Uses the digest GitHub computes for uploads (newer releases), then a checksum
# file in the same release: <asset>.sha256 / .sha256sum or a SHA256SUMS /
# checksums file listing the asset. This checks the download against what was
# published; it does not prove who built the file.
function Get-GitHubAssetSha256 {
    Param (
        [Parameter(Mandatory=$False)] $Release,
        [Parameter(Mandatory=$False)] $Asset,
        [Parameter(Mandatory=$False)] [string]$Repo = ""
    )

    if ($null -eq $Asset -or $null -eq $Release) {
        return ""
    }

    if ($Asset.PSObject.Properties["digest"] -and "$($Asset.digest)" -match '^sha256:([0-9a-fA-F]{64})$') {
        return $Matches[1]
    }

    $name = $Asset.name
    $sidecar = $Release.assets | Where-Object { $_.name -eq "${name}.sha256" -or $_.name -eq "${name}.sha256sum" } | Select-Object -First 1
    if (-not $sidecar) {
        $sidecar = $Release.assets | Where-Object { $_.name -match '(?i)(sha256sums|checksums)(\.txt)?$' } | Select-Object -First 1
    }
    if (-not $sidecar) {
        return ""
    }

    $curlArgs = @("--silent", "-L", "--max-filesize", "1048576")
    if ("" -ne $GH_USER -and "" -ne $GH_PASS) {
        $curlArgs += @("-u", "${GH_USER}:${GH_PASS}")
    }
    $content = curl.exe @curlArgs $sidecar.browser_download_url | Out-String
    foreach ($line in ($content -split "`r?`n")) {
        if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
            if ((Split-Path -Leaf $Matches[2]) -eq $name) {
                return $Matches[1]
            }
        } elseif ($line -match '^\s*([0-9a-fA-F]{64})\s*$' -and $sidecar.name -like "${name}.*") {
            return $Matches[1]
        }
    }
    Write-SynchronizedLog "Warning: $($sidecar.name) in $Repo has no SHA256 for $name."
    return ""
}

# Retrieves the download URL from a web page based on a specified regular expression pattern.
function Get-DownloadUrlFromPage {
    param (
        [Parameter(Mandatory=$True)] [string]$Url,
        [Parameter(Mandatory=$True)] [regex]$RegEx,
        [Parameter(Mandatory=$False)] [switch]$last
    )

    $maxAttempts = 3

    $curlArgs = @("--silent", "-L")
    if ($Url -like "*github.com*" -and $GH_USER -ne "" -and $GH_PASS -ne "") {
        $curlArgs += @("-u", "${GH_USER}:${GH_PASS}")
    }

    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        $downloadUrl = ""
        try {
            $page = Invoke-CurlRequest -Url $Url -Arguments $curlArgs
            # The connection has already been retried.
            if ($LASTEXITCODE -ne 0) { break }
            $found = $page | Select-String -Pattern "$RegEx" -AllMatches | Select-Object -ExpandProperty Matches | Select-Object -ExpandProperty Value
            if ($last) {
                $downloadUrl = $found | Select-Object -Last 1
            } else {
                $downloadUrl = $found | Select-Object -First 1
            }
        }
        catch {
            $downloadUrl = ""
        }
        if ("$downloadUrl" -ne "") {
            return $downloadUrl
        }
        if ($attempt -lt $maxAttempts) {
            Start-Sleep 60
        }
    }

    # Log to the file only. Write-DateLog writes to the output stream, which
    # would become part of the returned URL.
    Write-SynchronizedLog "Failed to get download URL from $Url."
    return ""
}

# Returns the highest release version among the tags of a GitLab project.
# Release candidates and other tags not matching TagRegEx are ignored. TagRegEx
# must capture the version (for example '^v(\d+\.\d+\.\d+)$').
function Get-GitLabLatestTagVersion {
    param (
        [Parameter(Mandatory=$True)] [string]$Project,
        [Parameter(Mandatory=$True)] [regex]$TagRegEx
    )

    $encodedProject = [uri]::EscapeDataString($Project)
    $url = "https://gitlab.com/api/v4/projects/${encodedProject}/repository/tags?per_page=100&order_by=updated"

    for ($attempt = 1; $attempt -le 3; $attempt++) {
        try {
            $tags = curl.exe --silent -L "$url" | ConvertFrom-Json
            $versions = foreach ($tag in $tags) {
                $match = $TagRegEx.Match($tag.name)
                if ($match.Success) {
                    [version]$match.Groups[1].Value
                }
            }
            $latest = $versions | Sort-Object -Descending | Select-Object -First 1
            if ($null -ne $latest) {
                return $latest.ToString()
            }
        } catch {
            Write-SynchronizedLog "Failed to parse tags from ${url}: $($_.Exception.Message)"
        }
        if ($attempt -lt 3) {
            Start-Sleep 60
        }
    }

    Write-SynchronizedLog "Failed to get latest tag version for GitLab project $Project."
    return ""
}

function Write-SynchronizedLog {
    param (
        [Parameter(Mandatory=$True)] [string]$Message,
        [Parameter(Mandatory=$false)] [string]$LogFile = "$PSScriptRoot\..\..\log\log.txt"
    )

    $logMutex = New-Object -TypeName 'System.Threading.Mutex' -ArgumentList $false, 'Global\dfirwsLogMutex'

    try {
        $result = $logMutex.WaitOne()
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $fullMessage = "$timestamp - $Message"
        Add-Content -Path $LogFile -Value $fullMessage 2>&1 | Out-Null
    }
    finally {
        $result = $logMutex.ReleaseMutex()
    }

    if (!$result) {
        Write-Debug "Error"
    }
}

function Write-DateLog {
    param (
        [Parameter(Mandatory=$True)] [string]$Message
    )
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $fullMessage = "$timestamp - $Message"
    Write-Output $fullMessage
}

# Comparison can only be done for the URL field since we don't have a hash for remote files
function Compare-ToolsDownloaded {
    param (
        [Parameter(Mandatory=$True)] [string]$URL,
        [Parameter(Mandatory=$True)] [string]$AppName
    )
    if (Test-Path "$PSScriptRoot\..\..\downloads\tools_downloaded.csv") {
        $toolsDownloaded = Import-Csv "$PSScriptRoot\..\..\downloads\tools_downloaded.csv"
    } else {
        $toolsDownloaded = [System.Collections.Generic.List[PSCustomObject]] @()
    }

    $localFile = $toolsDownloaded | Where-Object { $_.Name -eq $AppName }

    if (!$localFile) {
        return $false
    }

    if ($localFile.URL -eq $URL) {
        return $true
    } else {
        return $false
    }
}

# Update the tools_downloaded.csv file
function Update-ToolsDownloaded {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory=$True)] [string]$URL,
        [Parameter(Mandatory=$True)] [string]$Name,
        [Parameter(Mandatory=$True)] [string]$Path
    )
    if (Test-Path "$PSScriptRoot\..\..\downloads\tools_downloaded.csv") {
        $toolsDownloaded = [System.Collections.Generic.List[PSCustomObject]] (Import-Csv "$PSScriptRoot\..\..\downloads\tools_downloaded.csv")
    } else {
        $toolsDownloaded = [System.Collections.Generic.List[PSCustomObject]] @()
    }

    $localFile = $toolsDownloaded | Where-Object { $_.Name -eq $Name }

    if (!$localFile) {
        $addNewTool = [PSCustomObject]@{
            URL = $URL
            Name = $Name
            SHA256 = Get-FileHash -Path $Path -Algorithm SHA256 | Select-Object -ExpandProperty Hash
            Size = Get-Item $Path | Select-Object -ExpandProperty Length
            Path = Resolve-Path -Path $Path
        }

        $toolsDownloaded.Add($addNewTool)
    } else {
        $localFile.URL    = $URL
        $localFile.SHA256 = Get-FileHash -Path $Path -Algorithm SHA256 | Select-Object -ExpandProperty Hash
        $localFile.Size   = Get-Item $Path | Select-Object -ExpandProperty Length
        $localFile.Path   = Resolve-Path -Path $Path
    }

    if($PSCmdlet.ShouldProcess($Name)) {
        $toolsDownloaded.ToArray() | Export-Csv "$PSScriptRoot\..\..\downloads\tools_downloaded.csv"
    }
}

# Extracts a downloaded archive with 7-Zip and optionally renames the
# extracted versioned directory to a stable target name. The target is removed
# before extraction by default; -CleanAfterExtract removes it between
# extraction and the rename instead (for archives that unpack to a versioned
# directory next to the target).
function Install-ToolFromArchive {
    param (
        [Parameter(Mandatory=$true)] [string]$Archive,
        [Parameter(Mandatory=$true)] [string]$Destination,
        [Parameter(Mandatory=$false)] [string]$Target = "",
        [Parameter(Mandatory=$false)] [string]$MoveFrom = "",
        [Parameter(Mandatory=$false)] [switch]$CleanAfterExtract
    )

    if ($Target -ne "" -and -not $CleanAfterExtract -and (Test-Path $Target)) {
        Remove-Item $Target -Recurse -Force
    }
    & $SEVENZIP x -aoa $Archive -o"$Destination" | Out-Null
    if ($Target -ne "" -and $CleanAfterExtract -and (Test-Path $Target)) {
        Remove-Item $Target -Recurse -Force
    }
    if ($MoveFrom -ne "") {
        Move-Item $MoveFrom $Target
    }
}

function Clear-Tmp {
    param (
        [Parameter(Mandatory=$True)] [string]$Folder
    )

    if (Test-Path -Path ".\tmp\${Folder}") {
        Remove-Item -Recurse -Force ".\tmp\${Folder}" > $null 2>&1
    }
}

function Get-Winget {
    param (
        [Parameter(Mandatory=$true)] [string]$AppName,
        [Parameter(Mandatory=$true)] [string]$TmpFileName,
        [Parameter(Mandatory=$true)] [string]$DownloadName,
        [Parameter(Mandatory=$false)] [string]$check = "",
        [Parameter(Mandatory=$false)] [string]$InstallerType = ""
    )

    $VERSION = (winget search --exact --id "$AppName") -match '^([A-Z0-9]+|-)' | Select-Object -Last 1 | ForEach-Object { ($_ -split("\s+"))[-2] }

    # Cache winget metadata for documentation generation
    Save-WingetMetadata -AppName $AppName -Version $VERSION

    Clear-Tmp winget
    if (Test-Path ".\downloads\$DownloadName") {
        if (Compare-ToolsDownloaded -URL $VERSION -AppName $AppName) {
            Write-SynchronizedLog "File $AppName version $VERSION already downloaded."
            return
        }
    }

    Write-SynchronizedLog "Downloading $AppName version $VERSION."

    New-Item -ItemType Directory -Force -Path .\tmp\winget | Out-Null
    $wingetArgs = @("download", "--disable-interactivity", "--exact", "--id", "$AppName", "-d", ".\tmp\winget")
    if ($InstallerType -ne "") {
        $wingetArgs += @("--installer-type", $InstallerType)
    }
    winget @wingetArgs 2>&1 | Out-Null
    Remove-Item .\tmp\winget\*.yaml -Force 2>&1 | Out-Null

    if (-not (Test-Path .\tmp\winget\)) {
        Write-SynchronizedLog "Error: winget download failed for $AppName - tmp\winget directory does not exist."
        return $false
    }

    $FileName = Get-ChildItem .\tmp\winget\ | Select-Object -Last 1 -ExpandProperty FullName

    if (-not $FileName) {
        Write-SynchronizedLog "Error: winget download failed for $AppName - no file found in tmp\winget."
        return $false
    }

    if ($check -ne "" ) {
        $FILE_TYPE = & "$GIT_FILE" -b "$FileName"
        if (!($FILE_TYPE | Select-String -Pattern $check -Quiet)) {
            Write-SynchronizedLog "Error: Downloaded file, ${FileName}, is not the correct type. Type: $FILE_TYPE"
            Remove-Item $FileName -Force | Out-Null
            return $false
        }
        if ($FILE_TYPE.Contains("Zip archive data")) {
            if ($SEVENZIP) {
                $7Z_TEST = & $SEVENZIP t -pprocdot -bb0 -bd $FileName 2>&1
                if (! ($7Z_TEST -join "" | Select-String -Pattern "Everything is Ok" -Quiet)) {
                    Write-SynchronizedLog "Error: Downloaded file, ${FileName}, did not pass 7z test. Result: $7Z_TEST"
                    Remove-Item $FileName -Force | Out-Null
                    return $false
                }
            }
        } elseif ($FILE_TYPE.Contains("RAR archive data")) {
            if ($SEVENZIP) {
                $RAR_TEST = & $SEVENZIP t -bb0 -bd $FileName 2>&1
                if (! ($RAR_TEST -join "" | Select-String -Pattern "All OK" -Quiet)) {
                    Write-SynchronizedLog "Error: Downloaded file, ${FileName}, did not pass 7z test. Result: $RAR_TEST"
                    Remove-Item $FileName -Force | Out-Null
                    return $false
                }
            }
        } elseif ($FILE_TYPE.Contains("Composite Document File V2 Document")) {
            if ($SEVENZIP) {
                $MSI_TEST = & $SEVENZIP t -bb0 -bd $FileName 2>&1
                if (! ($MSI_TEST -join "" | Select-String -Pattern "Everything is Ok" -Quiet)) {
                    Write-SynchronizedLog "Error: Downloaded file, ${FileName}, did not pass 7z test. Result: $MSI_TEST"
                    Remove-Item $FileName -Force | Out-Null
                    return $false
                }
            }
        }
    }

    Update-ToolsDownloaded -URL $VERSION -Name $AppName -Path $FileName

    Get-ChildItem .\tmp\winget\ | ForEach-Object {
        if ($_.Name -ne ".\tmp\winget\$TmpFileName") {
            Copy-Item $_.FullName ".\downloads\$DownloadName" -Force
        }
    }

    Clear-Tmp winget

    return $true
}

function Wait-Sandbox {
    param (
        [Parameter(Mandatory=$True)] [string]$WSBPath,
        [Parameter(Mandatory=$True)] [string]$WaitForPath,
        [Parameter(Mandatory=$False)] [int]$TimeoutMinutes = 240,
        [string]$ProgressLog
    )

    $lastUpdate = $null
    $deadline = (Get-Date).AddMinutes($TimeoutMinutes)

    while ($true) {
        if ($ProgressLog) {
            $update = Get-Content -LiteralPath $ProgressLog -Tail 1 -ErrorAction SilentlyContinue
            if ($update -and $update -ne $lastUpdate) {
                Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - [Verify] $update"
                $lastUpdate = $update
            }
        }
        if (Test-Path -Path $WaitForPath) {
            Write-SynchronizedLog "Sandbox finished."
            break
        }
        if ((Get-Date) -gt $deadline) {
            Write-SynchronizedLog "Error: Sandbox for $WSBPath did not finish within $TimeoutMinutes minutes. Stopping sandbox."
            Write-DateLog "ERROR: Sandbox for $WSBPath did not finish within $TimeoutMinutes minutes."
            break
        }
        Start-Sleep -Seconds 5
    }

    Stop-Sandbox -WSBPath $WSBPath

    if (Test-Path -Path $WSBPath) {
        Remove-Item -Force $WSBPath | Out-Null
    }

    if (Test-Path -Path $WaitForPath) {
        Remove-Item -Force $WaitForPath | Out-Null
    }
}

# Returns $true if the tool should be included, $false if excluded by the active profile.
function Test-ToolIncluded {
    param (
        [Parameter(Mandatory=$True)] [string]$ToolName
    )

    # If no profile filtering is active, include everything
    if ($null -eq $DFIRWS_EXCLUDE_TOOLS) {
        return $true
    }
    if ($DFIRWS_EXCLUDE_TOOLS.Count -eq 0) {
        return $true
    }

    # Check if tool is in the extras include list (overrides exclusion)
    if ($null -ne $DFIRWS_EXTRAS_RESOLVED -and $DFIRWS_EXTRAS_RESOLVED -contains $ToolName) {
        return $true
    }

    # Check if tool is excluded by profile
    if ($DFIRWS_EXCLUDE_TOOLS -contains $ToolName) {
        Write-SynchronizedLog "Skipping $ToolName (excluded by profile)."
        return $false
    }

    return $true
}

function Stop-Sandbox {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory=$True)] [string]$WSBPath
    )
    # Close only the window opened from this file. Fall back to all windows if none matches.
    $name = "\$(Split-Path -Leaf $WSBPath)"
    $windows = @(Get-CimInstance Win32_Process -Filter "Name='WindowsSandboxRemoteSession.exe' or Name='WindowsSandboxClient.exe'" -ErrorAction SilentlyContinue)
    $own = @($windows | Where-Object { $_.CommandLine -and $_.CommandLine.Contains($name) })
    if ($own) { $windows = $own }
    $windows | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep 5
}
