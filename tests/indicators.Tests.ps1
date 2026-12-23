BeforeAll {
    $script:Runner = (Resolve-Path "$PSScriptRoot/../setup/utils/Export-IndicatorRun.ps1").Path

    function Invoke-IndicatorRun {
        param([string[]]$Lines, [switch]$Enrich, [string[]]$SuffixList = @("$TestDrive/suffixes.dat"))
        $out = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $out | Out-Null
        $sample = Join-Path $out 'sample.txt'
        Set-Content -LiteralPath $sample -Value $Lines
        $null = & $script:Runner $sample -Enrich:$Enrich -OutputRoot $out -EnrichmentRoot "$TestDrive/enrichment" `
            -IocRoot "$TestDrive/iocs" -MmdbInspect "$TestDrive/fake-mmdbinspect.ps1" -SuffixList $SuffixList
        $run = Get-ChildItem -LiteralPath $out -Directory -Filter 'indicators-*'
        [pscustomobject]@{
            Rows = @(Import-Csv -LiteralPath (Join-Path $run.FullName 'indicators.csv'))
            Manifest = Get-Content -LiteralPath (Join-Path $run.FullName 'run.json') -Raw | ConvertFrom-Json
            Log = Get-Content -LiteralPath (Join-Path $run.FullName 'indicators.log')
        }
    }
}

Describe 'Indicator extraction' {
    BeforeAll {
        Set-Content "$TestDrive/suffixes.dat" @('// comment', 'com', 'net', 'org', 'co.uk', '*.ck', 'zip', 'sh')
    }

    It 'refangs and extracts each indicator type once with its count and first line' {
        $result = Invoke-IndicatorRun @(
            'C2 hxxps://bad[.]example[.]com/gate.php?id=1, mail admin[@]phish-example.net'
            'beacon 8.8.8.8 and 8[.]8[.]8[.]8, IPv6 2001:4860:4860::8888'
            'md5 D41D8CD98F00B204E9800998ECF8427E sha1 da39a3ee5e6b4b0d3255bfef95601890afd80709'
            ('sha256 ' + ('ab' * 32))
        )
        $rows = $result.Rows
        ($rows | Where-Object Type -eq URL).Value | Should -Be 'https://bad.example.com/gate.php?id=1'
        ($rows | Where-Object Type -eq Email).Value | Should -Be 'admin@phish-example.net'
        $ip = $rows | Where-Object Value -eq '8.8.8.8'
        $ip.Count | Should -Be 2
        $ip.FirstLine | Should -Be 2
        $ip.Scope | Should -Be 'Public'
        ($rows | Where-Object Type -eq IPv6).Value | Should -Be '2001:4860:4860::8888'
        ($rows | Where-Object Type -eq MD5).Value | Should -Be 'd41d8cd98f00b204e9800998ecf8427e'
        ($rows | Where-Object Type -eq SHA1).Count | Should -Be 1
        ($rows | Where-Object Type -eq SHA256).Count | Should -Be 1
        ($rows | Where-Object Type -eq Domain).Value | Should -Be 'bad.example.com'
        $result.Manifest.Status | Should -Be 'Completed'
        $result.Manifest.Counts.IPv4 | Should -Be 1
    }

    It 'skips times, MAC addresses, versions, invalid addresses and file names' {
        $result = Invoke-IndicatorRun @(
            '2026-12-21 12:30:45 MAC 00:11:22:33:44:55 version 1.2.3.4.5 bad 999.1.1.1'
            'kernel32.dll run.sh payload.zip System.Management.Automation report.txt'
        )
        $result.Rows.Count | Should -Be 0
        $result.Manifest.Status | Should -Be 'No indicators'
    }

    It 'classifies <value> as <scope>' -ForEach @(
        @{ value = '10.1.2.3'; scope = 'Private' }
        @{ value = '127.0.0.1'; scope = 'Loopback' }
        @{ value = '169.254.1.1'; scope = 'Link-local' }
        @{ value = '100.64.0.1'; scope = 'Shared (CGNAT)' }
        @{ value = '192.0.2.10'; scope = 'Documentation' }
        @{ value = 'fe80::1'; scope = 'Link-local' }
        @{ value = 'fd00::1'; scope = 'Private' }
    ) {
        (Invoke-IndicatorRun "host $value end").Rows[0].Scope | Should -Be $scope
    }

    It 'reads zero-padded octets as decimal' {
        (Invoke-IndicatorRun '192.168.001.010').Rows[0].Value | Should -Be '192.168.1.10'
    }

    It 'falls back to a file extension list without a public suffix list' {
        $result = Invoke-IndicatorRun 'evil.example.org and payload.exe' -SuffixList "$TestDrive/missing.dat"
        @($result.Rows.Value) | Should -Be @('evil.example.org')
        ($result.Log -join "`n") | Should -Match 'No public suffix list'
    }
}

Describe 'Indicator enrichment' {
    BeforeAll {
        Set-Content "$TestDrive/suffixes.dat" @('com', 'net', 'org')
        $lists = "$TestDrive/enrichment/git"
        New-Item -ItemType Directory -Force -Path "$lists/lists_torexit", "$lists/lists_vpn/output/datacenter",
            "$lists/SSC-Threat-Intel-IoCs/KillNet-DDoS-Blocklist", "$lists/threat-intel/2024/Report one/indicators",
            "$TestDrive/enrichment/maxmind_current", "$TestDrive/iocs" | Out-Null
        Set-Content "$lists/lists_torexit/ipv4.txt" @('203.0.113.7/32', '198.51.100.0/24')
        Set-Content "$lists/lists_vpn/output/datacenter/ipv4.txt" '8.8.0.0/16'
        Set-Content "$lists/SSC-Threat-Intel-IoCs/KillNet-DDoS-Blocklist/proxylist.txt" '8.8.4.4:1080'
        Set-Content "$lists/threat-intel/2024/Report one/indicators/indicators.csv" @(
            'value,entity_type,description'
            '"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa,bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",file,Dropper'
            'evil[.]example.com,hostname,C2'
        )
        Set-Content "$TestDrive/iocs/hash-iocs.txt" @('# comment', (('cc' * 32) + ';Known bad tool'), ('dd' * 32))
        Set-Content "$TestDrive/iocs/c2-iocs.txt" '8.8.8.8;80'
        'fake' | Set-Content "$TestDrive/enrichment/maxmind_current/GeoLite2-City.mmdb"
        'fake' | Set-Content "$TestDrive/enrichment/maxmind_current/GeoLite2-ASN.mmdb"
        Set-Content "$TestDrive/fake-mmdbinspect.ps1" @'
$ips = $args | Where-Object { $_ -notmatch '^-' -and $_ -notmatch '\.mmdb$' }
foreach ($ip in $ips) {
    @{ database_path = 'GeoLite2-City.mmdb'; requested_lookup = $ip; record = @{ country = @{ iso_code = 'US' }; city = @{ names = @{ en = 'Mountain View' } } } } | ConvertTo-Json -Compress -Depth 5
    @{ database_path = 'GeoLite2-ASN.mmdb'; requested_lookup = $ip; record = @{ autonomous_system_number = 15169; autonomous_system_organization = 'GOOGLE' } } | ConvertTo-Json -Compress -Depth 5
}
'@
        $script:Result = Invoke-IndicatorRun -Enrich @(
            '8.8.8.8 8.8.4.4 198.51.100.20 10.0.0.1'
            "www.evil.example.com $('aa' * 16) $('cc' * 32) $('dd' * 32)"
        )
        $script:Rows = $script:Result.Rows
    }

    It 'adds GeoIP and ASN for public addresses only' {
        $google = $Rows | Where-Object Value -eq '8.8.8.8'
        $google.Country | Should -Be 'US'
        $google.City | Should -Be 'Mountain View'
        $google.ASN | Should -Be 'AS15169'
        $google.ASOrganization | Should -Be 'GOOGLE'
        ($Rows | Where-Object Value -eq '10.0.0.1').Country | Should -BeNullOrEmpty
    }

    It 'matches addresses, CIDR ranges and ip:port entries in the IP lists' {
        ($Rows | Where-Object Value -eq '8.8.8.8').IpLists | Should -Be 'Data center'
        ($Rows | Where-Object Value -eq '8.8.4.4').IpLists | Should -Be 'Data center; KillNet DDoS blocklist (SecurityScorecard)'
        ($Rows | Where-Object Value -eq '198.51.100.20').IpLists | Should -BeNullOrEmpty -Because 'documentation addresses are not public'
    }

    It 'matches signature-base and Volexity values, and parent domains' {
        ($Rows | Where-Object Value -eq '8.8.8.8').IocMatches | Should -Be 'signature-base C2 list'
        ($Rows | Where-Object Value -eq ('cc' * 32)).IocMatches | Should -Be 'signature-base: Known bad tool'
        ($Rows | Where-Object Value -eq ('dd' * 32)).IocMatches | Should -Be 'signature-base hash list'
        ($Rows | Where-Object Value -eq ('aa' * 16)).IocMatches | Should -Be 'Volexity: Report one'
        ($Rows | Where-Object Value -eq 'www.evil.example.com').IocMatches | Should -Be 'Volexity: Report one (parent evil.example.com)'
    }

    It 'records the action and the sources it used' {
        $Result.Manifest.Action | Should -Be 'Indicator enrichment'
        $Result.Log | Should -Contain "Used IP list 'Tor exit node' (2 entries)"
        ($Result.Log -join "`n") | Should -Match "Skipped IP list 'VPN'"
        ($Result.Log -join "`n") | Should -Match 'Used GeoIP and ASN'
    }
}

Describe 'Indicator menu' {
    It 'registers extract and enrich actions for <ext>' -ForEach @(
        @{ ext = '.txt' }, @{ ext = '.log' }, @{ ext = '.csv' }, @{ ext = '.ps1' }, @{ ext = '.vbs' }
        @{ ext = '.bat' }, @{ ext = '.hta' }, @{ ext = '.html' }, @{ ext = '.reg' }
    ) {
        $reg = Get-Content "$PSScriptRoot/../setup/reg/right-click.reg"
        $key = "HKEY_LOCAL_MACHINE\Software\Classes\SystemFileAssociations\$ext\shell\dfirws\shell\group-Indicators\shell"
        $reg | Should -Contain "[$key\Extract\command]"
        $reg | Should -Contain "[$key\Enrich\command]"
        ($reg -join "`n") | Should -Match ([regex]::Escape('Export-IndicatorRun.ps1 -Enrich $args[0]\" \"%1\"'))
    }
}
