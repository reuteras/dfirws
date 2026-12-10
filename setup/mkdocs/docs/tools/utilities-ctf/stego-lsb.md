# stego-lsb

**Category:** Utilities / CTF

**Homepage:** <https://github.com/ragibson/Steganography>

**Vendor:** ragibson

**License:** [MIT](https://github.com/ragibson/Steganography/blob/master/LICENSE.md)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.png`, `.bmp`, `.wav`

**Tags:** steganography, audio

stego-lsb hides and extracts data in the least significant bits of BMP and PNG images, WAV files and byte sequences, and can extract LSB data for steganalysis.

## Tips
Hides and recovers data in the least significant bits of PNG and WAV files. Try -n 1 to 4 bits when recovering unknown payloads.

## Usage
stegolsb steglsb -r -i stego.png -o out.bin -n 1
