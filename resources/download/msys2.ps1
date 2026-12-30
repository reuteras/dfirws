. ".\resources\download\common.ps1"
$TOOL_DEFINITIONS = @()

$ROOT_PATH = "${PWD}"

Write-DateLog "Setup MSYS2 and install packages in Sandbox." > ${ROOT_PATH}\log\msys2.txt

# Create install directory for MSYS2
if (! (Test-Path -Path "${ROOT_PATH}\mount\Tools\msys64" )) {
    New-Item -ItemType Directory -Force -Path "${ROOT_PATH}\mount\Tools\msys64" | Out-Null
} elseif (Test-Path -Path "${ROOT_PATH}\mount\Tools\msys64\done") {
    Remove-Item "${ROOT_PATH}\mount\Tools\msys64\done" | Out-Null
}

# Ensure git directory exists for sandbox mapping
if (! (Test-Path -Path "${ROOT_PATH}\mount\git" )) {
    New-Item -ItemType Directory -Force -Path "${ROOT_PATH}\mount\git" | Out-Null
}

# Create WSB file for MSYS2 and run it
(Get-Content ${ROOT_PATH}\resources\templates\generate_msys2.wsb.template).replace('__SANDBOX__', "${ROOT_PATH}\") | Set-Content "${ROOT_PATH}\tmp\generate_msys2.wsb"
Start-Process "${ROOT_PATH}\tmp\generate_msys2.wsb"
Wait-Sandbox -WSBPath "${ROOT_PATH}\tmp\generate_msys2.wsb" -WaitForPath "${ROOT_PATH}\mount\Tools\msys64\done"

# Change tmp directory
if (! (Select-String -Path "${ROOT_PATH}\mount\Tools\msys64\etc\fstab" -Pattern "^C:/tmp/msys2 /tmp " -Quiet)) {
    Write-Output "C:/tmp/msys2 /tmp ntfs auto 0 0" >> "${ROOT_PATH}\mount\Tools\msys64\etc\fstab"
}

Write-DateLog "MSYS2 and packages done." >> ${ROOT_PATH}\log\msys2.txt 2>&1

$TOOL_DEFINITIONS += @{
    Name = "MSYS2"
    Category = "Programming"
    Shortcuts = @()
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "C:\Tools\msys64\msys2.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "bash"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "gcc"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "gdb"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "C:\Tools\msys64\usr\bin\msys-2.0.dll"
            Expect = "PE32"
        }
    )
    FileExtensions = @()
    Tags = @("shell", "linux", "debugging")
    Notes = "MSYS2 is a collection of tools and libraries providing you with an easy-to-use environment for building, installing and running native Windows software."
    Tips = "Provides gcc, cmake, make, git and Unix utilities. The ucrt64\bin and usr\bin directories are on PATH in the sandbox so gcc and bash work directly from PowerShell. Not included in the Basic profile."
    Usage = "bash -lc '<command>' or start the MSYS2 UCRT64 shell"
    SampleCommands = @()
    SampleFiles = @()
    Dependencies = @()
    Homepage = "https://www.msys2.org/"
    Vendor = "MSYS2"
    License = "BSD-3-Clause"
    LicenseUrl = "https://github.com/msys2/MSYS2-packages/blob/master/LICENSE"
    PythonVersion = ""
}

# Built from source in the MSYS2 sandbox by setup\install\install_msys2.ps1.
$TOOL_DEFINITIONS += @{
    Name = "pycdc"
    Category = "Reverse Engineering"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Reverse Engineering\pycdc (Python bytecode decompiler, pycdas disassembler).lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command pycdc --help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "pycdc.exe"
            Expect = "PE32"
        }
        @{
            Type = "command"
            Name = "pycdas.exe"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pyc", ".pyo")
    ContextMenu = @(
        @{
            Extension = ".pyc"
            Name      = "pycdc (decompile)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\pycdc.exe $args[0]')
        }
        @{
            Extension = ".pyc"
            Name      = "pycdas (disassemble)"
            Command   = (New-ExplorerCommand 'C:\Tools\bin\pycdas.exe $args[0]')
        }
    )
    Tags = @("decompiler", "reverse-engineering", "python")
    Notes = "pycdc (Decompyle++) is a C++ decompiler and disassembler for Python bytecode covering Python 1.0 through 3.13. pycdc produces Python source, pycdas a bytecode listing."
    Tips = "Use pycdc on the .pyc files produced by pyinstxtractor-ng. When decompilation of newer bytecode fails, pycdas still gives a readable disassembly. Only available when the MSYS2 build sandbox is enabled in the profile."
    Usage = "pycdc file.pyc"
    SampleCommands = @(
        "pycdc file.pyc",
        "pycdas file.pyc"
    )
    SampleFiles = @()
    Dependencies = @("msys2")
    Homepage = "https://github.com/zrax/pycdc"
    Vendor = "Michael Hansen (zrax)"
    License = "GNU General Public License v3.0"
    LicenseUrl = "https://github.com/zrax/pycdc/blob/master/LICENSE"
    PythonVersion = ""
}

$TOOL_DEFINITIONS += @{
    Name = "OpenSSL"
    Category = "Utilities\Cryptography"
    Shortcuts = @(
        @{
            Lnk      = "`${HOME}\Desktop\dfirws\Utilities\Cryptography\openssl.lnk"
            Target   = "`${CLI_TOOL}"
            Args     = "`${CLI_TOOL_ARGS} -command openssl help"
            Icon     = ""
            WorkDir  = "`${HOME}\Desktop"
        }
    )
    InstallVerifyCommand = ""
    Verify = @(
        @{
            Type = "command"
            Name = "openssl"
            Expect = "PE32"
        }
    )
    FileExtensions = @(".pem", ".crt", ".cer", ".der", ".p7b", ".pfx", ".p12")
    ContextMenuSkipReason = "The command depends on the format and whether the file has a password."
    Tags = @("cryptography", "encryption", "decryption", "cli")
    Notes = "OpenSSL shows and converts certificates and keys, and calculates hashes and encrypts or decrypts files."
    Tips = "Part of MSYS2. Add -inform DER for binary certificates. Show the signers of a PKCS#7 file with openssl pkcs7 -print_certs."
    Usage = "openssl x509 -in <certificate> -noout -text"
    SampleCommands = @(
        "openssl x509 -in cert.pem -noout -text",
        "openssl pkcs12 -info -in cert.pfx -nodes"
    )
    SampleFiles = @()
    Dependencies = @("msys2")
    PythonVersion = ""
    Homepage = "https://openssl-library.org"
    Vendor = "OpenSSL Project"
    License = "Apache-2.0"
    LicenseUrl = "https://github.com/openssl/openssl/blob/master/LICENSE.txt"
}

New-CreateToolFiles -ToolDefinitions $TOOL_DEFINITIONS -Source "msys2"
