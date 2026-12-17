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

## ARM64 release validation

The hosted ARM64 consumer job downloads the finished GUI archive and uses only
its binaries and the Windows system PATH. It separately downloads a CI tracer
and checks CLI commands, display, real repository diff, and real GUI commit.
It cannot prove first installation if the Windows runner already has the
Visual C++ runtime.

For the first-install gate, use a fresh, disposable Windows 11 ARM64 desktop
snapshot with native PowerShell 7, no Visual Studio or MSYS2, and no
`vcruntime140.dll` in the native System32 directory. Use the GUI archive, the
`runtime-trace-tools\trace.exe` from the matching ARM64 CLI artifact, and a
checkout of their producing commit. Download the ARM64 prerequisite from
Microsoft and provide its local path explicitly. Use an elevated interactive
PowerShell to run the test:

```powershell
.\scripts\test-windows-arm64-consumer.ps1 `
  -Stage C:\test\gui -Tracer C:\test\cli\runtime-trace-tools\trace.exe `
  -Work C:\test\work -RequireMissingRuntime -Redistributable C:\test\vc_redist.arm64.exe
```

This gate checks that Tcl fails with a missing DLL before installation, verifies
the installer signature, installs the prerequisite, and then runs the full
CLI and GUI smoke tests. An existing runtime cannot count as a first install.
If the installer requests a restart, restore the clean snapshot before
re-running the complete gate. Keep the report separate from the preview ZIP.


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
