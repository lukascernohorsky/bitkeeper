# Native BitKeeper on Windows

## Run the GUI preview

For the stable snapshot `74f05bd8`, sign in to GitHub and download one
archive from the [Windows run](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866014).
Artifacts have limited retention. Choose by application architecture.

| Target | Full ZIP | Tcl/Tk prerequisite |
| --- | --- | --- |
| Windows x64 | [AMD64](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866014/artifacts/17197732648) | VC++ v14 x64 |
| 32-bit application | [i686](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866014/artifacts/17198156654) | VC++ v14 x86 |
| Windows ARM64 | [AArch64](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866014/artifacts/17198027357) | VC++ v14 ARM64 |

1. Extract the entire ZIP into a new local directory. Leave `runtime`,
   `gui` and the help files beside `bk.exe`. No MSYS or separate Tcl/Tk
   installation is required to use the archive.
2. Check the [Visual C++ runtime instructions](../windows-native-preview.md)
   for the application architecture, including x86 on a 64-bit OS.
3. Open PowerShell in the extracted folder and run these checks.

```powershell
.\bk.exe version
.\bk.exe help bk
.\bk.exe helptool
```

Expect version information, terminal help and a graphical help window.
If the CLI works but the GUI fails, check the matching VC runtime and
the extracted directory structure. This ZIP predates `setup.exe` and
`portable.exe`. It uses the calling shell's environment.

For updates, extract a fresh copy alongside the old one and repeat the
checks. To remove an extracted copy, close the tools and move personal
files and repositories out of its directory before deleting that copy.

## Build the x64 CLI and GUI from source

This procedure builds BitKeeper and Tcl/Tk using three intermediate CI
artifacts. For a full rebuild including the dependencies, follow the
[Windows workflow](../../.github/workflows/windows-toolchain.yml).
Its Linux jobs build the five static libraries, prepare Tcl's LibTomMath
input and generate help from the CLI version. The `native-cli` and
`native-gui` jobs run on Windows. Do not mix artifacts from different runs.

Use an x64 Windows build host with Git, PowerShell 7, Visual Studio C++
x86/x64 build tools, Windows SDK, NMAKE, vswhere, curl and tar. Choose
a fresh, writable work directory without spaces. The Tcl build downloads
and verifies sources from [the lock file](../../vendor/sources.lock).

```powershell
git clone https://github.com/lukascernohorsky/bitkeeper.git
Set-Location bitkeeper
git switch --detach 74f05bd83ff89b6ccce2108f8ba225bad934917a
$work = Join-Path (Split-Path $PWD.Path -Parent) 'bk-work'
New-Item -ItemType Directory -Path $work -ErrorAction Stop
```

Keep this PowerShell session open. Extract each artifact directly under
the indicated subdirectory of `$work`, without an extra ZIP wrapper folder.

| Input | Directory | Check |
| --- | --- | --- |
| [windows-amd64-deps](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866014/artifacts/17198250770) | `deps` | `deps\sources.lock` and `deps\toolchain.txt` |
| [windows-x86_64-tcl-tommath](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866014/artifacts/17198320858) | `tommath` | Keep all files together. |
| [windows-native-gui-help](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50230866014/artifacts/17198370843) | `help` | `help\helptxt` |

Fetch the pinned tools in the same PowerShell session. Stop if a hash
check fails. The checks cover the LLVM-MinGW ZIP and the make executable.

```powershell
$ErrorActionPreference = 'Stop'
$name = 'llvm-mingw-20261202-ucrt-x86_64'
$zip = Join-Path $work "$name.zip"
Invoke-WebRequest "https://github.com/mstorsjo/llvm-mingw/releases/download/20261202/$name.zip" -OutFile $zip
$expected = '89853ceeae5863c9e69b13576d0da910b586aff5b250a3a4c2951cd71b497158'
if ((Get-FileHash $zip -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) {
  throw 'LLVM-MinGW archive SHA-256 mismatch'
}
Expand-Archive -LiteralPath $zip -DestinationPath $work

$ErrorActionPreference = 'Stop'
# Portable make 4.4.1 from Chocolatey; extract without running its installer.
$zip = Join-Path $work 'make-4.4.1.zip'
$dir = Join-Path $work 'make-4.4.1'
Invoke-WebRequest 'https://community.chocolatey.org/api/v2/package/make/4.4.1' -OutFile $zip
Expand-Archive -LiteralPath $zip -DestinationPath $dir
$make = Join-Path $dir 'tools\install\bin\make.exe'
$expected = 'cc6dc291113dcbcc7735835acbfc23c52ed037e4e124ff2d7a0aeae6df563a9f'
if ((Get-FileHash $make -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) {
  throw 'GNU make executable SHA-256 mismatch'
}
```

Run the scripts in
child processes because they change PATH. Stop on any nonzero exit.

```powershell
$llvm = "$work\llvm-mingw-20261202-ucrt-x86_64\bin"
$make = "$work\make-4.4.1\tools\install\bin\make.exe"
pwsh -NoProfile -File scripts/build-windows-tcl.ps1 -Work "$work\tcl" -TomMathInput "$work\tommath"
if ($LASTEXITCODE) { throw 'Tcl build failed' }
pwsh -NoProfile -File scripts/build-windows-cli.ps1 -ToolchainBin $llvm -Make $make -Tcl "$work\tcl\install\bin\tclsh91.exe" -Deps "$work\deps" -Output "$work\cli"
if ($LASTEXITCODE) { throw 'CLI build failed' }
pwsh -NoProfile -File scripts/build-windows-tcl.ps1 -WithTk -Work "$work\tk" -TomMathInput "$work\tommath"
if ($LASTEXITCODE) { throw 'Tk build failed' }
pwsh -NoProfile -File scripts/stage-windows-gui.ps1 -TclTkWork "$work\tk" -Output "$work\gui" -Cli "$work\cli" -HelpFile "$work\help\helptxt"
if ($LASTEXITCODE) { throw 'GUI staging failed' }
& "$work\gui\bk.exe" version
& "$work\gui\bk.exe" helptool
```

Use a new checkout and empty output locations when retrying. For i686 or
ARM64 follow the matching workflow matrix. In particular, the ARM64 CLI
cross build and native ARM64 Tcl/Tk job require different host setups.

[Installation overview](../installation.md)
