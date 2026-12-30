# PQSee

**Category:** Network

**Homepage:** <https://pqsee.com>

**Vendor:** NCSA

**License:** [Apache-2.0](https://github.com/ncsa/pqsee/blob/main/src/pqsee-rs/LICENSE)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.pcap`, `.pcapng`

**Tags:** network-analysis, pcap, cryptography, protocol-analysis

PQSee from NCSA measures post-quantum cryptography (PQC) in network traffic. It finds PQC and hybrid key exchanges and algorithms in TLS, QUIC and SSH (and DNSSEC with --extended) in packet captures, Zeek logs or live traffic, and reports which algorithms appear and how often, using a catalog of about 300 PQC identifiers. Useful for a cryptographic inventory of a capture or to see what a client or server negotiates. The project is new (first releases in December 2026).

## Tips
pqsee.exe analyze takes a .pcap or .pcapng file, a folder of captures, a folder of Zeek JSON logs (ssl.log, x509.log, ssh.log) or a Zeek archive, and writes CSV reports to the output folder. Add --summary for a console summary and --extended for client offers, TLS 1.2 signatures, QUIC and DNSSEC. Replay a capture in the dashboard with --live --tui (press q to quit). pqsee.exe capture writes Zeek-style ssl, ssh and x509 logs from captures. Live capture (-i auto) needs an Administrator terminal and is not useful in the offline sandbox.

## Usage
pqsee.exe analyze <capture.pcap or Zeek log folder> <output folder> --summary

## Sample Commands
- `pqsee.exe analyze capture.pcap pqsee-results --summary`
- `pqsee.exe analyze capture.pcap --live --tui --extended`
- `pqsee.exe analyze <zeek-log-dir> adoption-report --summary`
- `pqsee.exe capture capture.pcap --output zeek-logs`

## Right-click Actions

| Action | File types |
| --- | --- |
| PQSee (post-quantum crypto, CSV to readwrite) | `.pcap`, `.pcapng` |
