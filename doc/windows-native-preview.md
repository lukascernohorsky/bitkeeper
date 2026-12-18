# Native BitKeeper for Windows (preview)

Extract the complete archive to a local folder. Keep `runtime\` and `gui\`
beside `bk.exe`. No MSYS2, Visual Studio, or separate Tcl/Tk installation
is needed for the preview. Use an archive matching your Windows architecture:

| Archive architecture | Microsoft Visual C++ v14 Redistributable |
| --- | --- |
| aarch64 (Windows ARM64) | [ARM64](https://aka.ms/vc14/vc_redist.arm64.exe) |
| AMD64 (Windows x64) | [x64](https://aka.ms/vc14/vc_redist.x64.exe) |
| i686 (32-bit BitKeeper) | [x86](https://aka.ms/vc14/vc_redist.x86.exe) |

The Tcl/Tk GUI uses Microsoft's shared Visual C++ runtime. If the matching
runtime is not already installed, install the current supported package from
[Microsoft](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist/).
The BitKeeper ZIP does not include that installer or any copied system DLL.
Do not download individual DLLs from third-party sites.

From the extracted folder in PowerShell, run `.\bk.exe version` to check the
CLI and `.\bk.exe helptool` to check Tcl/Tk. Do not copy just `bk.exe` elsewhere.

## Release validation and first installation

Separate hosted consumer jobs download the finished AMD64, i686 and ARM64 GUI archives and the matching CI tracer. They use the Windows system PATH, inspect the target runtime directory (System32 for native packages, SysWOW64 for i686 on x64), execute the actual staged Tcl shell in a bounded loader probe, and run the complete GUI/repository regression without invoking a compiler. An existing VC runtime is not evidence of a first install; the log explicitly reports first_install=False.

For the first-install gate use a disposable clean Windows 10/11 x64 or Windows 11 ARM64 desktop snapshot, native PowerShell 7, no Visual Studio or MSYS2, and no target vcruntime140.dll. For i686 on x64 use native x64 PowerShell and the x86 redistributable. Provide the exact producing commit, matching GUI/CLI artifacts and an explicitly downloaded, Microsoft-signed offline installer. Example ARM64 (use x86_64/x64 or i686/x86 for other packages):

```powershell
.\scripts\test-windows-consumer.ps1 `
  -Architecture aarch64 -Stage C:\test\gui `
  -Tracer C:\test\cli\runtime-trace-tools\trace.exe `
  -Work C:\test\work -RequireMissingRuntime `
  -Redistributable C:\test\vc_redist.arm64.exe
```

This explicit test requires a missing target DLL and actual loader failure before installing, validates the Microsoft signature, checks the installed target runtime and actual Tcl startup afterward, then performs full regressions. Use elevated interactive PowerShell on the disposable desktop. It never removes an installed shared runtime and no installation occurs in hosted jobs. A restart request fails the uninterrupted first-install gate; preserve evidence and restore a clean snapshot before repeating. The old ARM64 script remains a wrapper. Native 32-bit Windows and x64 emulation on ARM64 are not covered by this test matrix. The package does not embed the Redistributable. The standalone prerequisite helper is a building block for the future installer, not an installer itself.

## W08: retire the bundled Windows MSYS runtime

The earlier native ZIP artifacts already built without MSYS. The old Windows
`installdir` and `image` path still staged a separate historical MSYS runtime, and
native Windows process startup still added its old `gnu/bin` location to PATH.
Remove that vendored runtime and bootstrap from the current source, stop
searching that location implicitly, and reject the retired Windows installer
entry points with instructions to use the native ZIP. The previous sources and
their corresponding notices remain in Git history. Unix packaging and
third-party native library choices are unchanged.

Audit the staged and relocated GUI artifacts for MSYS/Cygwin trees and shell
binaries, also rejecting unexecuted copies. The native GUI test checks the
actual PATH inherited by Tcl along with the existing CLI, diff, and commit
regressions. Features outside those exercised paths, including old ShellX
integration and a first install on a clean Windows desktop, are not certified
by this pass.

## GUI PE import inventory

`gui-imports.tsv` records the direct and delay imports of every delivered EXE and DLL (including Tcl extensions). The provider column distinguishes private libraries, Windows inbox DLL names, API-set contracts, and the Microsoft Visual C++ v14 prerequisite. The staging and relocated consumer tests independently regenerate and compare the inventory, reject forbidden runtimes and missing required imports, and report installed prerequisite DLL versions. These are runner observations, not a minimum supported redistributable version. On ARM64 the native loader regression also covers system hybrid images; the inventory does not claim to resolve API-set hosts or every transitive system dependency. The prerequisite is installed separately using the official Microsoft package, not copied into the archive. First-install validation on clean client desktops remains open.

## W09a: managed per-user installation (PowerShell 7 preview)

From a fresh, trusted extracted GUI archive, in native PowerShell 7 on the
matching host architecture:

```powershell
.\install.ps1
& "$env:LOCALAPPDATA\BitKeeper\bk.exe" version
& "$env:LOCALAPPDATA\BitKeeper\bk.exe" helptool
```

The default target is `%LOCALAPPDATA%\BitKeeper`. The installer does not need
administrator privileges for that directory; it does not change PATH, registry,
file associations, desktop shortcuts, or system dependencies. A separate local
destination with an existing parent directory can be selected with
`-Destination C:\test\BitKeeper`. Use the same destination for subsequent
operations. The native CLI-only ZIP remains portable and is not managed by this
GUI installer. If the matching Microsoft VC v14 runtime is missing, install
the official redistributable separately and repeat; the script never downloads
or installs it.

Close BitKeeper tools before updating or removing them. Run these commands
from the **new** extracted archive (update) or an extracted archive (uninstall),
not with the working directory inside the installation:

```powershell
.\install.ps1 -Action Update
.\install.ps1 -Action Uninstall
```

Update and uninstall require a matching installation receipt and exact
SHA-256 inventory (`payload.tsv`), including regular directory entries.
Modified or extra files, unknown destinations, and reparse points (including
junctions) are refused. Keep repositories and personal files outside the
installation directory. The inventory detects accidental changes; it is not
a digital signature, and does not attest file ACLs or NTFS alternate streams.
Only execute packages obtained from a trusted source.

The update validates a separate sibling staging directory and probes Tcl
before moving the old tree aside and publishing the new one. On a publication
failure it attempts to restore the previous directory. A lock serializes
installer operations. This is not a crash-proof or malicious-concurrent-writer
transaction: after an interruption, inspect any `.bk-install.lock`,
`.bk-new-*` or `.bk-old-*` sibling before recovery. Never delete an old tree
without checking its contents. When cleanup cannot safely finish, the script
reports the retained path. No access to other user profiles or to uninstall
the shared Microsoft runtime is provided.

CI consumer jobs exercise real artifact installation, Tcl startup, CLI
version, replacement with changed package bytes, uninstall, inventory
mismatch rejection, architecture mismatch, unmanaged destinations, junctions
and an existing lock. Clean desktop first-install testing and a signed
graphical installer / shell integration remain separate release gates.

## W09b-01: graphical setup with its own Tcl/Tk

Extract the complete GUI ZIP for your Windows architecture and double-click
`setup.exe`. No system Tcl or Tk installation, file association, interpreter
on PATH, or MSYS installation is needed. The native launcher uses only the
Windows inbox runtime and starts the bundled `runtime\bin\wish.exe` by
absolute path with a Windows-only PATH and no inherited Tcl library overrides.
Do not copy just setup.exe away from the extracted archive.

The graphical window offers Install, Update and Uninstall; these invoke the
same verified W09a transaction engine. It locates native PowerShell 7 in the
standard installation directory, or allows selecting its pwsh.exe. The window
can open before PowerShell is installed, but system changes require native
PowerShell 7. Its child process uses process-scoped execution policy only; no
system execution policy is changed. The launcher and GUI do not download
or silently install anything.

If the matching Microsoft shared VC v14 runtime is absent, setup.exe itself
can show a native Windows error with the official download address instead of
depending on Tk to display it. Install that runtime separately, then reopen
setup.exe. The bundled Tcl/Tk DLLs still use the shared runtime; this is not a
claim that the Tcl/Tk window runs on a completely dependency-free machine.
Run setup from an extracted archive outside the managed installation directory,
particularly when updating or uninstalling, so Wish is not running from the
tree to be replaced or removed.

Consumer CI must trace a real relocated setup window with deliberately poisoned
Tcl/Tk environment variables and fake external interpreters, reject a launcher
missing its private runtime, and invoke the real GUI install, duplicate-install
rejection, update and uninstall buttons in a disposable directory. Static
import inspection additionally rejects direct private Tcl/Tk or shared VC
imports by setup.exe itself. Clean desktop first-install with missing
prerequisites, Start-menu integration and the Windows installed-apps registry
entry remain separate milestones.
