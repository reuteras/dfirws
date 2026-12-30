# smtpsmug

**Category:** Network

**Homepage:** <https://github.com/hannob/smtpsmug>

**Vendor:** hannob

**License:** [0BSD](https://github.com/hannob/smtpsmug/blob/main/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**Tags:** email, security-testing, vulnerability, network, cli

**Needs:** online

**Python:** 3.11

smtpsmug tests if a mail server is vulnerable to SMTP smuggling, where one message is split into two by unusual line endings.

## Tips
Sends test messages, so only use it against servers you are allowed to test, and from the network sandbox. Use --list-tests to see the tests and -c to choose one.

## Usage
smtpsmug.py -f <sender> -t <recipient> <mail server>

## Sample Commands
- `smtpsmug.py --list-tests`
- `smtpsmug.py -c lflf -f alice@example.org -t bob@example.org mail.example.org`
