# Files and apps / PE

| Tool | Source | Description | Tags | File Extensions | Profiles |
| --- | --- | --- | --- | --- | --- |
| [4n4lDetector](4n4ldetector.md) | GitHub Release | Advanced static analysis tool. The free version is for personal and research use only. | malware-analysis, pe-analysis, detection | `.exe`, `.dll` | Full only |
| [ASL](asl.md) | Git | Detect packer, compiler, protector, .NET obfuscator, PUA application | pe-analysis, packer-detection | `.exe` |  |
| [HollowsHunter](hollowshunter.md) | GitHub Release | Scans running processes. Recognizes and dumps a variety of in-memory implants | malware-analysis, pe-analysis, dynamic-analysis | `.exe`, `.dll`, `.dmp` |  |
| [PE-bear](pe-bear.md) | GitHub Release | A tool for analyzing PE files | pe-analysis, reverse-engineering | `.exe`, `.dll`, `.sys` |  |
| [PE-sieve](pe-sieve.md) | GitHub Release | Scans a given process. Recognizes and dumps a variety of potentially malicious implants (replaced/injected PEs, shellcodes, hooks, in-memory patches). | pe-analysis, malware-analysis, dynamic-analysis | `.exe`, `.dll` |  |
| [PE-utils](pe-utils.md) | GitHub Release | A set of small utilities, helpers for PIN tracers. | pe-analysis, reverse-engineering | `.exe`, `.dll`, `.sys` |  |
| [WinObjEx64](winobjex64.md) | GitHub Release | WinObjEx64 is an advanced utility that lets you explore the Windows Object Manager namespace. | windows, debugging |  |  |
| [capa](capa.md) | GitHub Release | capa rules for identifying capabilities in binaries. | malware-analysis, pe-analysis, reverse-engineering, mitre-attack | `.exe` |  |
| [capa Explorer Web](capa-explorer-web.md) | HTTP | capa Explorer Web is a web UI for exploring capa results. | malware-analysis, visualization | `.exe`, `.dll` | Full only |
| [capa-rules](capa-rules.md) | GitHub Release | Rules for capa. | detection-rules, malware-analysis |  |  |
| [debloat](debloat.md) | GitHub Release | A GUI and CLI tool for removing bloat from executables | malware-analysis, pe-analysis, deobfuscation | `.exe`, `.dll` |  |
| [dll_to_exe](dll-to-exe.md) | GitHub Release | Converts a DLL into EXE | pe-analysis, conversion | `.dll`, `.exe` |  |
| [hachoir](hachoir.md) | Python | Hachoir is a Python library to view and edit a binary stream field by field. In other words, Hachoir allows you to "browse" any binary stream just like you browse directories and files. | binary-analysis, metadata, file-analysis | `.exe`, `.dll`, `.png`, `.jpg`, `.zip`, `.tar`, `.gz`, `.mp4`, `.avi`, `.mkv`, `.mov`, `.mp3`, `.wav`, `.flac`, `.jpeg`, `.m4a`, `.m4v`, `.webm`, `.wma`, `.wmv` |  |
| [hacksguard](hacksguard.md) | GitHub Release | hacksguard is a fast, multi-threaded terminal UI for static malware triage. It parses PE, ELF and Mach-O headers and sections, calculates entropy, imphash and Rich header data, extracts strings and Authenticode certificates, runs YARA rules and combines it all into a heuristic risk score. | pe-analysis, yara, triage, static-analysis, malware-analysis | `.exe`, `.dll`, `.sys`, `.elf`, `.so`, `.dylib` |  |
| [lief](lief.md) | Python | LIEF parses, modifies and rebuilds PE, ELF and Mach-O executables from Python. | pe-analysis, elf-analysis, binary-analysis, library | `.exe`, `.dll`, `.elf`, `.mach-o` |  |
| [pe2pic](pe2pic.md) | Python | pe2pic draws a PE file as a picture, where the colors show the sections and the bytes. | pe-analysis, visualization, static-analysis, cli | `.exe`, `.dll` |  |
| [pefile](pefile.md) | Python | pefile parses and edits Portable Executable (PE) files from Python and is used by many malware analysis tools. | pe-analysis, reverse-engineering, library | `.exe`, `.dll`, `.sys` |  |
| [pestudio](pestudio.md) | HTTP | pestudio is a tool for analyzing PE files. The free basic edition is for malware analysis in a private context only. | pe-analysis, malware-analysis, static-analysis | `.exe`, `.dll`, `.sys` |  |
| [pfp](pfp.md) | Python | pfp is a Python interpreter for 010 Editor binary templates, so templates can be used to parse files from Python. | binary-analysis, file-analysis, library | `.bin` |  |
| [readpe](readpe.md) | GitHub Release | The PE file analysis toolkit | pe-analysis, reverse-engineering | `.exe`, `.dll`, `.sys`, `.scr`, `.ocx`, `.cpl`, `.com` |  |
| [shellconv](shellconv.md) | Python | shellconv disassembles shellcode that is written as text, such as \x90\x31\xc0 in an exploit or script. It uses objdump. | disassembler, malware-analysis, reverse-engineering, cli | `.txt` |  |