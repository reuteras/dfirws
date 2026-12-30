# unpy2exe

**Category:** Files and apps

**Homepage:** <http://github.com/matiasb/unpy2exe>

**Vendor:** matiasb

**License:** [MIT](https://github.com/matiasb/unpy2exe/blob/master/LICENSE)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.exe`

**Tags:** reverse-engineering, python, decompiler

**Python:** 3.11

unpy2exe extracts the compiled Python files (.pyc) from executables built with py2exe.

## Tips
Extracts the compiled Python code from py2exe executables. For PyInstaller use pyinstxtractor-ng, then decompile the .pyc files with pycdc.

## Usage
C:\venv\uv\unpy2exe\Scripts\python.exe -P C:\venv\bin\unpy2exe.py -o <output folder> <file.exe>

## Sample Commands
- `C:\venv\uv\unpy2exe\Scripts\python.exe -P C:\venv\bin\unpy2exe.py -o output sample.exe`

## Right-click Actions

| Action | File types |
| --- | --- |
| Extract → unpy2exe (Python files to readwrite) | `.exe` |
