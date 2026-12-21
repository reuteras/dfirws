<#
.SYNOPSIS
    Extract IP addresses, domains, URLs, email addresses and hashes from a text file.

.DESCRIPTION
    Refangs common defanged forms (hxxp, [.], [:], [@]) and saves every
    indicator once, with its type, number of occurrences and first line, to
    indicators.csv in an indicators-* folder under the current directory
    (Desktop\readwrite from the Explorer menu). run.json and indicators.log
    describe the run, so it appears in Open-CaseResults.ps1.

    With -Enrich the indicators are also looked up offline, nothing is sent
    over the network:
    - country, city and ASN of public IP addresses from the MaxMind GeoLite2
      databases, or the IPinfo database when MaxMind is missing (mmdbinspect)
    - IPv4 membership in the IP lists in C:\enrichment\git (Tor exit nodes,
      VPN and data center ranges, Cloudflare, crawlers and others)
    - exact matches in the signature-base, Volexity and SecurityScorecard
      indicator sets. Domains also match a listed parent domain.
    A missing source is recorded in indicators.log and skipped.

.EXAMPLE
    Export-IndicatorRun.ps1 .\notes.txt -Enrich
#>
param(
    [Parameter(Mandatory, Position = 0)][string]$Path,
    [switch]$Enrich,
    [string]$OutputRoot = $PWD.ProviderPath,
    [string]$EnrichmentRoot = 'C:\enrichment',
    [string]$IocRoot = 'C:\git\signature-base\iocs',
    [string]$MmdbInspect = 'C:\Tools\mmdbinspect\mmdbinspect.exe',
    [string[]]$SuffixList = @(
        'C:\venv\default\Lib\site-packages\tldextract\.tld_set_snapshot',
        'C:\venv\dfir-unfurl\Lib\site-packages\publicsuffix2\public_suffix_list.dat'
    )
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

# Common file name extensions that are also top-level domains. In logs they
# are nearly always file names (evil.zip, run.sh), so they are not domains.
$FILE_LIKE_TLDS = @('zip', 'mov', 'sh', 'py', 'pl', 'rs', 'md', 'cs', 'so', 'pm', 'ps', 'cab', 'bat')
# Used only when no public suffix list is available.
$FILE_EXTENSIONS = @('exe', 'dll', 'sys', 'txt', 'log', 'ini', 'cfg', 'conf', 'json', 'xml', 'csv', 'tsv',
    'html', 'htm', 'php', 'asp', 'aspx', 'jsp', 'js', 'css', 'vbs', 'doc', 'docx', 'xls', 'xlsx', 'ppt',
    'pptx', 'pdf', 'rtf', 'png', 'jpg', 'jpeg', 'gif', 'bmp', 'ico', 'svg', 'tmp', 'dat', 'bin', 'db',
    'lnk', 'evtx', 'etl', 'jar', 'class', 'msi', 'iso', 'img', 'vhd', 'vhdx', 'dmp', 'pcap', 'pcapng',
    'yar', 'yara', 'tar', 'gz', 'tgz', 'rar', 'config', 'manifest', 'cmd', 'old', 'bak')

$URL_PATTERN = [regex]'(?i)\b(?:https?|ftp)://[^\s"''<>`\]\)\}|]+'
$EMAIL_PATTERN = [regex]'(?i)(?<![\w.%+-])[a-z0-9._%+-]+@(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]{1,62}(?![\w-])'
$IPV4_PATTERN = [regex]'(?<![\w.])(?:\d{1,3}\.){3}\d{1,3}(?!\w|\.\d)'
$IPV6_PATTERN = [regex]'(?i)(?<![\w:.])(?:[0-9a-f]{0,4}:){2,7}(?:[0-9a-f]{1,4}|(?:\d{1,3}\.){3}\d{1,3})?(?![\w:])'
$HASH_PATTERN = [regex]'(?<!\w)(?:[0-9A-Fa-f]{128}|[0-9A-Fa-f]{64}|[0-9A-Fa-f]{40}|[0-9A-Fa-f]{32})(?!\w)'
$DOMAIN_PATTERN = [regex]'(?i)(?<![\w@.-])(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+(?:[a-z][a-z0-9-]{1,62})(?![\w-])'
$HASH_TYPES = @{ 32 = 'MD5'; 40 = 'SHA1'; 64 = 'SHA256'; 128 = 'SHA512' }

function ConvertTo-Refanged {
    param([string]$Text)
    $Text = $Text -replace '\bhxxp(s?)(?=\[?:)', 'http$1' -replace '\bfxp(?=\[?:)', 'ftp'
    $Text = $Text -replace '\[://\]', '://' -replace '\[:\]', ':'
    $Text = $Text -replace '\[\.\]|\(\.\)|\{\.\}|\[dot\]|\(dot\)', '.'
    $Text -replace '\[@\]|\[at\]|\(at\)', '@'
}

function Get-TldSet {
    param([string[]]$Candidates)
    foreach ($candidate in $Candidates) {
        if (!(Test-Path -LiteralPath $candidate -PathType Leaf)) { continue }
        $set = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $idn = [Globalization.IdnMapping]::new()
        foreach ($line in [IO.File]::ReadLines($candidate)) {
            $rule = $line.Trim()
            if (!$rule -or $rule.StartsWith('//')) { continue }
            $tld = ($rule.TrimStart('!', '*', '.') -split '\.')[-1]
            if (!$tld) { continue }
            [void]$set.Add($tld)
            try { [void]$set.Add($idn.GetAscii($tld)) } catch { }
        }
        if ($set.Count) { return [pscustomobject]@{ Path = $candidate; Set = $set } }
    }
}

function Test-DomainName {
    param([string]$Value, $Tlds)
    $tld = ($Value -split '\.')[-1].ToLowerInvariant()
    if ($tld -in $FILE_LIKE_TLDS) { return $false }
    if ($Tlds) { return $Tlds.Contains($tld) }
    return $tld -match '^[a-z]{2,24}$' -and $tld -notin $FILE_EXTENSIONS
}

function Get-IpScope {
    param([Net.IPAddress]$Address)
    if ($Address.AddressFamily -eq 'InterNetwork') {
        $b = $Address.GetAddressBytes()
        if ($b[0] -eq 10 -or ($b[0] -eq 172 -and $b[1] -ge 16 -and $b[1] -le 31) -or ($b[0] -eq 192 -and $b[1] -eq 168)) { return 'Private' }
        if ($b[0] -eq 127) { return 'Loopback' }
        if ($b[0] -eq 169 -and $b[1] -eq 254) { return 'Link-local' }
        if ($b[0] -eq 100 -and $b[1] -ge 64 -and $b[1] -le 127) { return 'Shared (CGNAT)' }
        if ($b[0] -ge 224 -and $b[0] -le 239) { return 'Multicast' }
        if (($b[0] -eq 192 -and $b[1] -eq 0 -and $b[2] -eq 2) -or ($b[0] -eq 198 -and $b[1] -eq 51 -and $b[2] -eq 100) -or ($b[0] -eq 203 -and $b[1] -eq 0 -and $b[2] -eq 113)) { return 'Documentation' }
        if ($b[0] -eq 0 -or $b[0] -ge 240) { return 'Reserved' }
        return 'Public'
    }
    if ([Net.IPAddress]::IsLoopback($Address) -or $Address.Equals([Net.IPAddress]::IPv6None)) { return 'Loopback' }
    if ($Address.IsIPv4MappedToIPv6) { return Get-IpScope $Address.MapToIPv4() }
    if ($Address.IsIPv6LinkLocal) { return 'Link-local' }
    if ($Address.IsIPv6Multicast) { return 'Multicast' }
    $b = $Address.GetAddressBytes()
    if (($b[0] -band 0xFE) -eq 0xFC -or $Address.IsIPv6SiteLocal) { return 'Private' }
    if ($b[0] -eq 0x20 -and $b[1] -eq 0x01 -and $b[2] -eq 0x0D -and $b[3] -eq 0xB8) { return 'Documentation' }
    return 'Public'
}

function Get-Indicator {
    # Returns Type, Value and Scope for every indicator in one line of text.
    param([string]$Line, $Tlds)
    foreach ($match in $URL_PATTERN.Matches($Line)) {
        [pscustomobject]@{ Type = 'URL'; Value = $match.Value.TrimEnd('.', ',', ';', ':', '!', '?', "'"); Scope = '' }
    }
    foreach ($match in $EMAIL_PATTERN.Matches($Line)) {
        if (Test-DomainName ($match.Value -split '@')[-1] $Tlds) {
            [pscustomobject]@{ Type = 'Email'; Value = $match.Value.ToLowerInvariant(); Scope = '' }
        }
    }
    foreach ($match in $IPV4_PATTERN.Matches($Line)) {
        $octets = @($match.Value -split '\.' | ForEach-Object { [int]$_ })
        if (@($octets | Where-Object { $_ -gt 255 }).Count) { continue }
        # Rebuild from the numbers: .NET reads zero-padded octets as octal.
        $address = [Net.IPAddress]::Parse($octets -join '.')
        [pscustomobject]@{ Type = 'IPv4'; Value = $address.ToString(); Scope = Get-IpScope $address }
    }
    foreach ($match in $IPV6_PATTERN.Matches($Line)) {
        # Require a compressed form or all eight groups, so times and MAC
        # addresses are not taken for IPv6 addresses.
        $text = $match.Value
        $colons = ($text.ToCharArray() | Where-Object { $_ -eq ':' }).Count
        if ($text -notmatch '::' -and $colons -lt 7) { continue }
        if ($text -eq '::') { continue }
        $address = $null
        if (![Net.IPAddress]::TryParse($text, [ref]$address) -or $address.AddressFamily -ne 'InterNetworkV6') { continue }
        [pscustomobject]@{ Type = 'IPv6'; Value = $address.ToString(); Scope = Get-IpScope $address }
    }
    foreach ($match in $HASH_PATTERN.Matches($Line)) {
        [pscustomobject]@{ Type = $HASH_TYPES[$match.Length]; Value = $match.Value.ToLowerInvariant(); Scope = '' }
    }
    foreach ($match in $DOMAIN_PATTERN.Matches($Line)) {
        if (Test-DomainName $match.Value $Tlds) {
            [pscustomobject]@{ Type = 'Domain'; Value = $match.Value.ToLowerInvariant(); Scope = '' }
        }
    }
}

function New-IPv4ListSet {
    # Reads IPv4 addresses and CIDR ranges, one per line. Anything after the
    # address or range (":port", ";score", comments) is dropped. Built with
    # .NET calls only: a PowerShell loop over the 150,000 list lines is slow.
    param([string[]]$Files)
    $set = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($file in $Files) {
        $text = [regex]::Replace([IO.File]::ReadAllText($file), '(?m)^[ \t]*([0-9./]+)[^\r\n]*', '$1')
        $set.UnionWith([string[]]$text.Split([char[]]"`r`n", [StringSplitOptions]::RemoveEmptyEntries))
    }
    return ,$set
}

function Test-IPv4ListSet {
    # True when the address, or any network that contains it, is in the set.
    param($ListSet, [Net.IPAddress]$Address)
    if ($ListSet.Contains($Address.ToString())) { return $true }
    $b = $Address.GetAddressBytes()
    $number = [long]$b[0] * 16777216 + [long]$b[1] * 65536 + [long]$b[2] * 256 + [long]$b[3]
    for ($bits = 32; $bits -ge 0; $bits--) {
        $size = [long]1 -shl (32 - $bits)
        $network = $number - $number % $size
        $text = '{0}.{1}.{2}.{3}/{4}' -f (($network -shr 24) -band 255), (($network -shr 16) -band 255), (($network -shr 8) -band 255), ($network -band 255), $bits
        if ($ListSet.Contains($text)) { return $true }
    }
    return $false
}

function Add-IocValue {
    param($Table, [string]$Value, [string]$Label)
    $key = (ConvertTo-Refanged $Value.Trim()).ToLowerInvariant()
    if (!$key) { return }
    if (!$Table.ContainsKey($key)) { $Table[$key] = [Collections.Generic.List[string]]::new() }
    if (!$Table[$key].Contains($Label)) { $Table[$key].Add($Label) }
}

function Get-IocTable {
    # Exact values from the local indicator sets, keyed by lowercase value.
    param([string]$IocRoot, [string]$EnrichmentRoot, $Log)
    $table = @{}
    foreach ($name in 'hash-iocs.txt', 'c2-iocs.txt') {
        $file = Join-Path $IocRoot $name
        if (!(Test-Path -LiteralPath $file -PathType Leaf)) {
            $Log.Add("Skipped signature-base $name (not found: $file)")
            continue
        }
        foreach ($line in [IO.File]::ReadLines($file)) {
            if (!$line.Trim() -or $line.TrimStart().StartsWith('#')) { continue }
            $value, $description = $line -split ';', 2
            $label = if ($name -eq 'c2-iocs.txt') { 'signature-base C2 list' }
                     elseif ($description -and $description.Trim()) { "signature-base: $($description.Trim())" }
                     else { 'signature-base hash list' }
            Add-IocValue -Table $table -Value $value -Label $label
        }
        $Log.Add("Used signature-base $name")
    }
    $volexity = Join-Path $EnrichmentRoot 'git/threat-intel'
    if (Test-Path -LiteralPath $volexity) {
        $files = @(Get-ChildItem -LiteralPath $volexity -Recurse -File -Filter '*.csv')
        foreach ($file in $files) {
            $report = $file.Directory
            if ($report.Name -eq 'indicators') { $report = $report.Parent }
            foreach ($row in Import-Csv -LiteralPath $file.FullName) {
                $column = if ($row.PSObject.Properties.Name -contains 'value') { 'value' } else { @($row.PSObject.Properties.Name)[0] }
                foreach ($value in ([string]$row.$column -split ',')) {
                    Add-IocValue -Table $table -Value $value -Label "Volexity: $($report.Name)"
                }
            }
        }
        $Log.Add("Used Volexity threat-intel ($($files.Count) indicator files)")
    } else {
        $Log.Add("Skipped Volexity threat-intel (not found: $volexity)")
    }
    return $table
}

function Get-IocMatch {
    param($Table, $Indicator)
    $labels = [Collections.Generic.List[string]]::new()
    $key = $Indicator.Value.ToLowerInvariant()
    if ($Table.ContainsKey($key)) { $labels.AddRange($Table[$key]) }
    if ($Indicator.Type -eq 'Domain') {
        $parts = $key -split '\.'
        for ($i = 1; $i -lt $parts.Count - 1; $i++) {
            $parent = $parts[$i..($parts.Count - 1)] -join '.'
            if ($Table.ContainsKey($parent)) {
                foreach ($label in $Table[$parent]) { $labels.Add("$label (parent $parent)") }
            }
        }
    }
    ($labels | Select-Object -Unique) -join '; '
}

function Get-GeoRecord {
    # Looks up public IP addresses with mmdbinspect. Returns a table keyed by IP.
    param([string[]]$Addresses, [string]$EnrichmentRoot, [string]$MmdbInspect, $Log)
    $result = @{}
    if (!$Addresses) { return $result }
    $maxmind = Join-Path $EnrichmentRoot 'maxmind_current'
    $databases = @(foreach ($name in 'GeoLite2-City.mmdb', 'GeoLite2-ASN.mmdb') {
        $db = Join-Path $maxmind $name
        if (Test-Path -LiteralPath $db -PathType Leaf) { $db }
    })
    if (!$databases) {
        $ipinfo = Join-Path $EnrichmentRoot 'ipinfo/country_asn.mmdb'
        if (Test-Path -LiteralPath $ipinfo -PathType Leaf) { $databases = @($ipinfo) }
    }
    if (!$databases) {
        $Log.Add("Skipped GeoIP and ASN (no MaxMind or IPinfo database under $EnrichmentRoot)")
        return $result
    }
    if (!(Get-Command $MmdbInspect -ErrorAction SilentlyContinue)) {
        $Log.Add("Skipped GeoIP and ASN (mmdbinspect not found: $MmdbInspect)")
        return $result
    }
    $dbArgs = foreach ($db in $databases) { '-db'; $db }
    for ($offset = 0; $offset -lt $Addresses.Count; $offset += 200) {
        $batch = $Addresses[$offset..([math]::Min($offset + 199, $Addresses.Count - 1))]
        $global:LASTEXITCODE = 0
        $lines = & $MmdbInspect -jsonl @dbArgs @batch 2>&1
        if ($LASTEXITCODE) {
            $Log.Add("mmdbinspect exited with code ${LASTEXITCODE}: $($lines -join ' ')")
            continue
        }
        foreach ($line in $lines) {
            if ("$line" -notmatch '^\s*\{') { continue }
            $entry = "$line" | ConvertFrom-Json
            $record = $entry.record
            if (!$record) { continue }
            $ip = [string]$entry.requested_lookup
            if (!$result.ContainsKey($ip)) { $result[$ip] = [ordered]@{ Country = ''; City = ''; ASN = ''; ASOrganization = '' } }
            $geo = $result[$ip]
            if ($record.country -is [string]) { $geo.Country = $record.country }
            elseif ($record.country.iso_code) { $geo.Country = $record.country.iso_code }
            if ($record.city.names.en) { $geo.City = $record.city.names.en }
            if ($record.autonomous_system_number) { $geo.ASN = "AS$($record.autonomous_system_number)" }
            elseif ($record.asn) { $geo.ASN = [string]$record.asn }
            if ($record.autonomous_system_organization) { $geo.ASOrganization = $record.autonomous_system_organization }
            elseif ($record.as_name) { $geo.ASOrganization = $record.as_name }
        }
    }
    $Log.Add("Used GeoIP and ASN: $($databases -join ', ')")
    return $result
}

$started = [datetime]::UtcNow
$inputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
$runName = "indicators-$($started.ToString('yyyyMMddTHHmmssZ'))-$([guid]::NewGuid().ToString('N'))"
$run = Join-Path (Get-Item -LiteralPath $OutputRoot -ErrorAction Stop).FullName $runName
[IO.Directory]::CreateDirectory($run) | Out-Null
$csvPath = Join-Path $run 'indicators.csv'
$logPath = Join-Path $run 'indicators.log'
$log = [Collections.Generic.List[string]]::new()
$manifest = [ordered]@{
    Action = if ($Enrich) { 'Indicator enrichment' } else { 'Indicator extraction' }
    InputPath = $inputPath
    StartedUtc = $started.ToString('o')
    Status = 'Partial'
    IndicatorCount = 0
    Counts = [ordered]@{}
    Outputs = @('indicators.csv', 'indicators.log')
}
$manifestPath = Join-Path $run 'run.json'
$manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath

try {
    if (!(Test-Path -LiteralPath $inputPath -PathType Leaf)) { throw "Input file not found: $inputPath" }
    $tlds = Get-TldSet $SuffixList
    if ($tlds) {
        $log.Add("Domains checked against the public suffix list $($tlds.Path)")
        $tlds = $tlds.Set
    } else {
        $log.Add('No public suffix list found. Domains are checked with a file extension list only and may include file names.')
    }

    $found = [ordered]@{}
    $lineNumber = 0
    foreach ($raw in [IO.File]::ReadLines($inputPath)) {
        $lineNumber++
        foreach ($indicator in Get-Indicator (ConvertTo-Refanged $raw) $tlds) {
            $key = "$($indicator.Type)`t$($indicator.Value)"
            if ($found.Contains($key)) {
                $found[$key]['Count']++
            } else {
                $found[$key] = [ordered]@{
                    Type = $indicator.Type
                    Value = $indicator.Value
                    Count = 1
                    FirstLine = $lineNumber
                    Scope = $indicator.Scope
                }
            }
        }
    }
    $rows = @($found.Values)

    if ($Enrich -and $rows) {
        $publicIps = @($rows | Where-Object { $_.Type -in 'IPv4', 'IPv6' -and $_.Scope -eq 'Public' } | ForEach-Object Value)
        $geo = Get-GeoRecord -Addresses $publicIps -EnrichmentRoot $EnrichmentRoot -MmdbInspect $MmdbInspect -Log $log

        $ipLists = [ordered]@{
            'Tor exit node' = 'git/lists_torexit/ipv4.txt'
            'VPN' = 'git/lists_vpn/output/vpn/ipv4.txt'
            'Data center' = 'git/lists_vpn/output/datacenter/ipv4.txt'
            'Cloudflare' = 'git/lists_cloudflare/ipv4.txt'
            'AWS Route 53' = 'git/lists_route53/ipv4.txt'
            'Search engine crawler' = 'git/lists_searchengine/outputs/*.txt'
            'Bot' = 'git/lists_bots/outputs/*.txt'
            'StopForumSpam' = 'git/lists_stopforumspam/ipv4.txt'
            'UptimeRobot' = 'git/lists_uptimerobot/ipv4.txt'
            'KillNet DDoS blocklist (SecurityScorecard)' = 'git/SSC-Threat-Intel-IoCs/KillNet-DDoS-Blocklist/*.txt'
        }
        $publicIPv4 = @($rows | Where-Object { $_.Type -eq 'IPv4' -and $_.Scope -eq 'Public' })
        $listSets = [ordered]@{}
        if ($publicIPv4) {
            foreach ($name in $ipLists.Keys) {
                $files = @(Get-ChildItem -Path (Join-Path $EnrichmentRoot $ipLists[$name]) -File -ErrorAction SilentlyContinue | ForEach-Object FullName)
                if (!$files) {
                    $log.Add("Skipped IP list '$name' (not found: $(Join-Path $EnrichmentRoot $ipLists[$name]))")
                    continue
                }
                $listSets[$name] = New-IPv4ListSet $files
                $log.Add("Used IP list '$name' ($($listSets[$name].Count) entries)")
            }
        }

        $iocs = Get-IocTable -IocRoot $IocRoot -EnrichmentRoot $EnrichmentRoot -Log $log
        foreach ($row in $rows) {
            $info = $geo[$row.Value]
            foreach ($field in 'Country', 'City', 'ASN', 'ASOrganization') {
                $row[$field] = if ($info) { $info[$field] } else { '' }
            }
            $row.IpLists = ''
            if ($row.Type -eq 'IPv4' -and $row.Scope -eq 'Public' -and $listSets.Count) {
                $address = [Net.IPAddress]::Parse($row.Value)
                $row.IpLists = @($listSets.Keys | Where-Object { Test-IPv4ListSet $listSets[$_] $address }) -join '; '
            }
            $row.IocMatches = Get-IocMatch $iocs ([pscustomobject]$row)
        }
    }

    $columns = @('Type', 'Value', 'Count', 'FirstLine', 'Scope')
    if ($Enrich) { $columns += 'Country', 'City', 'ASN', 'ASOrganization', 'IpLists', 'IocMatches' }
    if ($rows) {
        $rows | ForEach-Object { [pscustomobject]$_ } | Select-Object $columns | Export-Csv -LiteralPath $csvPath
    } else {
        ($columns | ForEach-Object { "`"$_`"" }) -join ',' | Set-Content -LiteralPath $csvPath
    }

    $manifest.IndicatorCount = $rows.Count
    foreach ($group in ($rows | Group-Object { $_.Type } | Sort-Object Name)) {
        $manifest.Counts[$group.Name] = $group.Count
    }
    $manifest.Status = if ($rows) { 'Completed' } else { 'No indicators' }
} catch {
    $manifest.Status = 'Failed'
    $log.Add($_.Exception.Message)
    throw "Indicator extraction failed. See '$logPath'."
} finally {
    $log | Set-Content -LiteralPath $logPath
    $manifest | ConvertTo-Json | Set-Content -LiteralPath $manifestPath
}

if ($rows) {
    $manifest.Counts.GetEnumerator() | ForEach-Object { [pscustomobject]@{ Type = $_.Key; Count = $_.Value } } |
        Format-Table -AutoSize | Out-String | Write-Output
}
if ($Enrich) {
    $hits = @($rows | Where-Object { $_.IocMatches -or $_.IpLists })
    if ($hits) {
        Write-Output "Indicators found in local lists:"
        $hits | ForEach-Object { [pscustomobject]$_ } | Format-Table Type, Value, Country, ASN, IpLists, IocMatches -Wrap |
            Out-String -Width 200 | Write-Output
    } else {
        Write-Output "No indicators found in the local lists."
    }
}
$destination = $run
if ($IsWindows -and $Host.UI.SupportsVirtualTerminal -and ![Console]::IsOutputRedirected) {
    $destination = "`e]8;;$(([uri]$destination).AbsoluteUri)`e\$destination`e]8;;`e\"
}
Write-Output "$($manifest.Action) ($($manifest.Status), $($manifest.IndicatorCount) indicators): $destination"
