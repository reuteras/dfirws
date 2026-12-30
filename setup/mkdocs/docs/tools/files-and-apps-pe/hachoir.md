# hachoir

**Category:** Files and apps / PE

**Homepage:** <http://hachoir.readthedocs.io/>

**Vendor:** vstinner

**License:** [GPL-2.0](https://github.com/vstinner/hachoir/blob/main/COPYING)

**Source:** Python

**Profiles:** Full, Basic

**File Extensions:** `.exe`, `.dll`, `.png`, `.jpg`, `.zip`, `.tar`, `.gz`, `.mp4`, `.avi`, `.mkv`, `.mov`, `.mp3`, `.wav`, `.flac`, `.jpeg`, `.m4a`, `.m4v`, `.webm`, `.wma`, `.wmv`

**Tags:** binary-analysis, metadata, file-analysis

**Python:** 3.13

Hachoir is a Python library to view and edit a binary stream field by field. In other words, Hachoir allows you to "browse" any binary stream just like you browse directories and files.

## Tips
hachoir-metadata extracts metadata from many formats, hachoir-urwid browses a file field by field, hachoir-subfile carves embedded files and hachoir-strip removes metadata.

## Usage
hachoir-metadata <file>

## Sample Commands
- `hachoir-metadata photo.jpg`
- `hachoir-metadata --raw video.mp4`

## Right-click Actions

| Action | File types |
| --- | --- |
| Hachoir (media metadata) | `.mp4`, `.avi`, `.mkv`, `.mov`, `.mp3`, `.wav`, `.flac`, `.png`, `.jpg`, `.jpeg`, `.m4a`, `.m4v`, `.webm`, `.wma`, `.wmv` |
