. ".\resources\download\common.ps1"
$TOOL_DEFINITIONS = @()

New-Item -ItemType Directory -Force -Path "${TOOLS}\DidierStevens" | Out-Null

$DidierStevensSuite = `
    "1768.json", `
    "1768.py", `
    "amsiscan.py", `
    "base64dump.py", `
    "byte-stats.py", `
    "cipher-tool.py", `
    "count.py", `
    "cs-analyze-processdump.py", `
    "cs-decrypt-metadata.py", `
    "cs-extract-key.py", `
    "csv-stats.py", `
    "cut-bytes.py", `
    "decode-vbe.py", `
    "decoder_add1.py", `
    "decoder_ah.py", `
    "decoder_chr.py", `
    "decoder_rol1.py", `
    "decoder_xor1.py", `
    "decompress_rtf.py", `
    "defuzzer.py", `
    "disitool.py", `
    "emldump.py", `
    "file-magic.def", `
    "file-magic.py", `
    "find-file-in-file.py", `
    "format-bytes.py", `
    "hash.py", `
    "headtail.py", `
    "hex-to-bin.py", `
    "jpegdump.py", `
    "js-ascii.exe", `
    "js-file.exe", `
    "libnspr4.dll", `
    "msoffcrypto-crack.py", `
    "myipaddress.py", `
    "myjson-filter.py", `
    "myjson-transform.py", `
    "nsrl.py", `
    "numbers-to-hex.py", `
    "numbers-to-string.py", `
    "oledump.py", `
    "pdf-parser.py", `
    "pdfid.ini", `
    "pdfid.py", `
    "pdftool.py", `
    "pecheck.py", `
    "plugin_biff.py", `
    "plugin_clsid.py", `
    "plugin_dridex.py", `
    "plugin_dttm.py", `
    "plugin_embeddedfile.py", `
    "plugin_hifo.py", `
    "plugin_http_heuristics.py", `
    "plugin_hyperlink.py", `
    "plugin_jumplist.py", `
    "plugin_linear.py", `
    "plugin_list", `
    "plugin_metadata.py", `
    "plugin_msg_summary.py", `
    "plugin_msg.py", `
    "plugin_msi.py", `
    "plugin_msi_info.py", `
    "plugin_nameobfuscation.py", `
    "plugin_office_crypto.py", `
    "plugin_olestreams.py", `
    "plugin_pcode_dumper.py", `
    "plugin_ppt.py", `
    "plugin_str_sub.py", `
    "plugin_stream_o.py", `
    "plugin_stream_sample.py", `
    "plugin_triage.py", `
    "plugin_vba_dco.py", `
    "plugin_vba_dir.py", `
    "plugin_vba_routines.py", `
    "plugin_vba_summary.py", `
    "plugin_vba.py", `
    "plugin_vbaproject.py", `
    "plugin_version_vba.py", `
    "process-binary-file.py", `
    "process-text-file.py", `
    "python-per-line.library", `
    "python-per-line.py", `
    "re-search.py", `
    "reextra.py", `
    "rtfdump.py", `
    "sets.py", `
    "sortcanon.py", `
    "split-overlap.py", `
    "split.py", `
    "ssdeep.py", `
    "strings.py", `
    "teeplus.py", `
    "translate.py", `
    "what-is-new.py", `
    "xmldump.py", `
    "xor-kpa.py", `
    "xorsearch.py", `
    "zipdump.py"

foreach ($Tool in ${DidierStevensSuite}) {
    $extension = [System.IO.Path]::GetExtension($Tool)
    if ($extension -eq ".exe") {
        $checkString = "PE32"
    } elseif ($extension -eq ".dll") {
        $checkString = "PE32"
    } elseif ($extension -eq ".py") {
        $checkString = "(Python script|^$|JavaScript)"
    } elseif ($extension -eq ".def") {
        $checkString = "magic text fragment"
    } elseif ($extension -eq ".json") {
        $checkString = "JSON text data"
    } elseif ($extension -eq "") {
        $checkString = "ASCII text"
    } else {
        $checkString = "ASCII text"
    }
    $status = Get-FileFromUri -uri "https://raw.githubusercontent.com/DidierStevens/DidierStevensSuite/master/${Tool}" -FilePath "${TOOLS}\DidierStevens\${Tool}" -check "${checkString}"
}

$DidierStevensBeta = "metatool.py", `
    "onedump.py", `
    "pngdump.py", `
    "xlsbdump.py"

foreach ($Tool in ${DidierStevensBeta}) {
  $status = Get-FileFromUri -uri "https://raw.githubusercontent.com/DidierStevens/Beta/master/${Tool}" -FilePath "${TOOLS}\DidierStevens\${Tool}" -check "Python script"
}

Copy-Item "${TOOLS}\DidierStevens\*" "${TOOLS}\bin" -Force | Out-Null

$null = $status

$TOOL_DEFINITIONS += @{
    Name = "Didier Stevens Suite"
    Homepage = "https://blog.didierstevens.com/didier-stevens-suite/"
    Vendor = "Didier Stevens"
    License = "Public domain"
    Category = "Malware Analysis\DidierStevens"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\1768.py (Analyze Cobalt Strike beacons).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command 1768.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\amsiscan.py (Scan input with AmsiScanBuffer).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command amsiscan.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\base64dump.py (Extract base64 strings from file).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command base64dump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\byte-stats.py (Calculate byte statistics).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command byte-stats.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\cipher-tool.py (Cipher tool).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command cipher-tool.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\count.py (count unique items).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command count.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\cs-analyze-processdump.py (Analyze Cobalt Strike beacon process dumps for further analysis).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command cs-analyze-processdump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\cs-decrypt-metadata.py (Cobalt Strike - RSA decrypt metadata).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command cs-decrypt-metadata.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\cs-extract-key.py (Extract cryptographic keys from Cobalt Strike beacon process dump).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command cs-extract-key.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\csv-stats.py (Tool to produce statistics for CSV files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command csv-stats.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\cut-bytes.py (Cut a section of bytes out of a file).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command cut-bytes.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\decode-vbe.py (Decode VBE script).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command decode-vbe.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\decompress_rtf.py (Tool to decompress compressed RTF).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command decompress_rtf.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\defuzzer.py (Merge 3 or more fuzzed files back to original).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command defuzzer.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\disitool.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command disitool.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\emldump.py (EML dump utility).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command emldump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\file-magic.py (Essentially a wrapper for file (libmagic)).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command file-magic.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\find-file-in-file.py (Find if a file is present in another file).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command find-file-in-file.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\format-bytes.py (This is essentially a wrapper for the struct module).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command format-bytes.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\hash.py (This is essentially a wrapper for the hashlib module).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command hash.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\headtail.py (Output head and tail of input).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command headtail.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\hex-to-bin.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command hex-to-bin.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\jpegdump.py (JPEG file analysis tool).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command jpegdump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\js-ascii.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command js-ascii.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\js-file.exe.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command js-file.exe -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\metatool.py (Tool for Metasploit).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command metatool.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\msoffcrypto-crack.py (Crack MS Office document password).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command msoffcrypto-crack.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\myjson-filter.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command myjson-filter.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\myjson-transform.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command myjson-transform.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\nsrl.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command nsrl.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\numbers-to-hex.py (Program to convert decimal numbers into hex numbers).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command numbers-to-hex.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\numbers-to-string.py (Program to convert numbers into a string).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command numbers-to-string.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\oledump.py (Analyze OLE files (Compound Binary Files)).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command oledump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\onedump.py (Dump tool for OneNote files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command onedump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\pdf-parser.py (use it to parse a PDF document).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pdf-parser.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\pdfid.py (Tool to test a PDF file).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pdfid.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\pdftool.py (Tool to process PDFs).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pdftool.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\pecheck.py (Tool for displaying PE file info).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pecheck.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\pngdump.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pngdump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\python-per-line.py (Program to evaluate a Python expression for each line in the provided text file(s)).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command python-per-line.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\re-search.py (Program to use Pythons re.findall on files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command re-search.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\rtfdump.py (Analyze RTF files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rtfdump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\sets.py (Set operations on 1 or 2 files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sets.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\sortcanon.py (Sort with canonicalization function).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command sortcanon.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\split-overlap.py (Split file with overlap).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command split-overlap.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\split.py (Split a text file into X number of files (2 by default)).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command split.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\ssdeep.py (ssdeep tool).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command ssdeep.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\strings.py (Strings command in Python).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command strings.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\teeplus.py (Save binary data while piping it from stdin to stdout ).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command teeplus.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\translate.py (Translate bytes according to a Python expression).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command translate.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\what-is-new.py (Tool to monitor new items).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command what-is-new.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\xlsbdump.py (XLSB parser).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command xlsbdump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\xmldump.py (This is essentially a wrapper for xml.etree.ElementTree).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command xmldump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\xor-kpa.py (XOR known-plaintext attack).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command xor-kpa.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\xorsearch.py (Bruteforce a file for encodings and search).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command xorsearch.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Malware Analysis\DidierStevens\zipdump.py (ZIP dump utility).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command zipdump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Email\emldump (A utility to parse and analyze EML files).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command emldump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\msoffcrypto-crack.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command msoffcrypto-crack.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\oledump.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command oledump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\rtfdump.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command rtfdump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\Office\zipdump.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command zipdump.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PDF\pdf-parser.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pdf-parser.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PDF\pdfid.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pdfid.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Files and apps\PDF\pdftool.py.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pdftool.py -h"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "`${TOOLS}\DidierStevens\js-file.exe"
            Expect = "PE32"
        }
    )
    Notes = "Didier Stevens Suite is a collection of tools written in Python and some compiled executables for various digital forensics and incident response tasks."
    Tips = "All scripts accept -h and most read stdin so they can be chained. Typical workflow: oledump.py for OLE and Office files, pdfid.py then pdf-parser.py for PDFs, zipdump.py for archives, base64dump.py and xorsearch.py for encoded payloads, 1768.py for Cobalt Strike beacon configs, emldump.py for mail."
    Usage = "Didier Stevens Suite is a collection of tools written in Python and some compiled executables for various digital forensics and incident response tasks."
    SampleCommands = @(
        "1768.py -h",
        "amsiscan.py -h",
        "base64dump.py -h",
        "byte-stats.py -h",
        "cipher-tool.py -h",
        "count.py -h",
        "cs-analyze-processdump.py -h",
        "cs-decrypt-metadata.py -h",
        "cs-extract-key.py -h",
        "csv-stats.py -h",
        "cut-bytes.py -h",
        "decode-vbe.py -h",
        "decompress_rtf.py -h",
        "defuzzer.py -h",
        "disitool.py -h",
        "emldump.py -h",
        "file-magic.py -h",
        "find-file-in-file.py -h",
        "format-bytes.py -h",
        "hash.py -h",
        "headtail.py -h",
        "hex-to-bin.py -h",
        "jpegdump.py -h",
        "js-ascii.exe -h",
        "js-file.exe -h",
        "metatool.py -h",
        "msoffcrypto-crack.py -h",
        "myjson-filter.py -h",
        "myjson-transform.py -h",
        "nsrl.py -h",
        "numbers-to-hex.py -h",
        "numbers-to-string.py -h",
        "oledump.py -h",
        "onedump.py -h",
        "pdf-parser.py -h",
        "pdfid.py -h",
        "pdftool.py -h",
        "pecheck.py -h",
        "pngdump.py -h",
        "python-per-line.py -h",
        "re-search.py -h",
        "rtfdump.py -h",
        "sets.py -h",
        "sortcanon.py -h",
        "split-overlap.py -h",
        "split.py -h",
        "ssdeep.py -h",
        "strings.py -h",
        "teeplus.py -h",
        "translate.py -h",
        "what-is-new.py -h",
        "xlsbdump.py -h",
        "xmldump.py -h",
        "xor-kpa.py -h",
        "xorsearch.py -h",
        "zipdump.py -h"
    )
    SampleFiles = @(
        "N/A"
    )
    Dependencies = @()
    LicenseUrl = "https://github.com/DidierStevens/DidierStevensSuite"
    Tags = @("malware-analysis", "office", "pdf", "pe-analysis", "deobfuscation")
    FileExtensions = @(".one", ".pdf", ".eml", ".msi", ".doc", ".docm", ".docx", ".dot", ".dotm", ".dotx", ".xls", ".xlsm", ".xlsx", ".xlt", ".xltm", ".xltx", ".ppt", ".pptm", ".pptx", ".pot", ".potm", ".potx", ".ppsx", ".ppsm", ".pps", ".vbe", ".jse")
    ContextMenu = @(
        @{
            Extension = "*"
            Group     = "Identify"
            Name      = "file-magic.py"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\file-magic.py $args[0]')
        }
        @{
            Extension = "*"
            Group     = "Strings and hashes"
            Name      = "ssdeep.py"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\ssdeep.py $args[0]')
        }
        @{
            Extension = "*"
            Group     = "Strings and hashes"
            Name      = "strings.py"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\strings.py $args[0]')
        }
        @{
            Extension = "*"
            Group     = "Strings and hashes"
            Name      = "strings.py (save to readwrite)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\strings.py $args[0] > strings-$(Get-Date -Format yyyyMMdd-HHmmss-fffffff).txt')
        }
        @{
            Extension = ".one"
            Name      = "onedump.py"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\onedump.py $args[0]')
        }
        @{
            Extension = ".pdf"
            Name      = "pdf-parser.py"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\pdf-parser.py --stat $args[0]')
        }
        @{
            Extension = ".pdf"
            Name      = "pdfid.py"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\pdfid.py $args[0]')
        }
        @{
            Extension = ".eml"
            Name      = "emldump.py"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\emldump.py $args[0]')
        }
        # Shows and saves the script source. JScript.Encode uses the same encoding as VBScript.Encode.
        foreach ($encodedExtension in @(".vbe", ".jse")) {
            @{
                Extension = $encodedExtension
                Name      = "decode-vbe.py (decode script)"
                Command   = (New-ExplorerCommand 'C:\Users\WDAGUtilityAccount\Documents\tools\utils\Show-DecodedScript.ps1 $args[0]')
            }
        }
        # oledump.py handles OLE files, OOXML (vbaProject.bin inside the zip) and MSI files.
        foreach ($oleExtension in @(".msi", ".doc", ".docm", ".docx", ".dot", ".dotm", ".dotx", ".xls", ".xlsm", ".xlsx", ".xlt", ".xltm", ".xltx", ".ppt", ".pptm", ".pptx", ".pot", ".potm", ".potx", ".ppsx", ".ppsm", ".pps")) {
            @{
                Extension = $oleExtension
                Name      = "oledump.py"
                Command   = (New-ExplorerCommand 'C:\Tools\bin\oledump.py $args[0]')
            }
        }
    )
    PythonVersion = ""
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "didier"