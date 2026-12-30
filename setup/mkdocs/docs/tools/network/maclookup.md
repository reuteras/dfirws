# maclookup

**Category:** Network

**Homepage:** <https://pypi.org/project/maclookup/>

**Vendor:** CodeLine OY

**License:** [MIT](https://pypi.org/project/maclookup/)

**Source:** Python

**Profiles:** Full, Basic

**Tags:** network, library

**Needs:** online

**Python:** 3.11

Python client for the macaddress.io API that looks up the vendor of a MAC address. It needs an API key and the network sandbox.

## Tips
Looks up the vendor of a MAC address with the macaddress.io API. Needs an API key and the network sandbox. For offline lookups use the Wireshark manuf file in the enrichment folder.

## Usage
Used from Python: from maclookup import ApiClient

## Sample Commands
- `python -c "from maclookup import ApiClient; print(ApiClient('<api key>').get_vendor('00:50:56:C0:00:08'))"`
