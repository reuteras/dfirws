# LogBoost

**Category:** Files and apps / Log

**Homepage:** <https://github.com/joeavanzato/LogBoost>

**Vendor:** joeavanzato

**License:** [MIT](https://github.com/joeavanzato/LogBoost/blob/main/LICENSE)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.evtx`, `.csv`, `.json`

**Tags:** log-analysis, event-log

**Install in the sandbox:** `dfirws-install.ps1 -LogBoost`

Convert a variety of log formats to CSV while enriching detected IPs with Geolocation, ASN, DNS, WhoIs, Shodan InternetDB and Threat Indicator matches.

## Tips
Converts many log formats to CSV and enriches IPs with GeoIP, ASN, DNS, WhoIs and threat intel. Only downloaded with -LogBoost; the enrichment databases come from the enrichment data set. DNS, WhoIs and Shodan InternetDB lookups need the network sandbox.

## Usage
dfirws-install.ps1 -LogBoost
