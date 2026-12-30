# python-magic

**Category:** Files and apps

**Homepage:** <https://github.com/julian-r/python-magic>

**Vendor:** julian-r

**License:** [MIT](https://github.com/julian-r/python-magic/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**Tags:** file-analysis, python, library

**Python:** 3.11

Python interface to libmagic for identifying file types from their content. Installed as python-magic-bin, which provides the same magic module together with libmagic.dll and its magic.mgc database for Windows.

## Tips
libmagic bindings giving the same identification as the file command. magika is the machine learning alternative. Do not install python-magic in the same venv: it replaces the magic module with one that looks for libmagic on PATH and finds a copy without a database.

## Usage
import magic; magic.from_file('file')
