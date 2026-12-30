# OpenSSL

**Category:** Utilities / Cryptography

**Homepage:** <https://openssl-library.org>

**Vendor:** OpenSSL Project

**License:** [Apache-2.0](https://github.com/openssl/openssl/blob/master/LICENSE.txt)

**Source:** Installer

**Profiles:** Full, Basic

**File Extensions:** `.pem`, `.crt`, `.cer`, `.der`, `.p7b`, `.pfx`, `.p12`

**Tags:** cryptography, encryption, decryption, cli

**Needs:** msys2

OpenSSL shows and converts certificates and keys, and calculates hashes and encrypts or decrypts files.

## Tips
Part of MSYS2. Add -inform DER for binary certificates. Show the signers of a PKCS#7 file with openssl pkcs7 -print_certs.

## Usage
openssl x509 -in <certificate> -noout -text

## Sample Commands
- `openssl x509 -in cert.pem -noout -text`
- `openssl pkcs12 -info -in cert.pfx -nodes`
