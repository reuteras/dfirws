# Sleuthkit

**Category:** Files and apps / Disk

**Homepage:** <http://www.sleuthkit.org/sleuthkit/>

**Vendor:** sleuthkit

**License:** [Various (IPL-1.0, CPL-1.0, GPL, Apache-2.0, MIT and BSD parts)](https://github.com/sleuthkit/sleuthkit/tree/develop/licenses)

**Source:** GitHub Release

**Profiles:** Full, Basic

**File Extensions:** `.dd`, `.raw`, `.E01`, `.img`, `.vmdk`

**Tags:** disk-forensics, filesystem, forensics

The Sleuth Kit® (TSK) is a library and collection of command line digital forensics tools that allow you to investigate volume and file system data. The library can be incorporated into larger digital forensics tools and the command line tools can be directly used to find evidence.

## Tips
Command line file system tools: mmls for partitions, fls for listing files, icat to extract by inode, tsk_recover for bulk recovery, blkls for unallocated space and mactime for timelines.

## Usage
mmls image.E01 ; fls -o <sector offset> -r image.E01

## Sample Commands
- `mmls.exe image.dd`
- `fls.exe -o 2048 -r image.dd`
- `icat.exe -o 2048 image.dd 0 > MFT`
- `tsk_recover.exe -o 2048 -e image.dd output`

## Right-click Actions

| Action | File types |
| --- | --- |
| Sleuth Kit (partition layout) | `.dd`, `.raw`, `.E01`, `.img`, `.vmdk` |
