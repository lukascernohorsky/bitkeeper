# Native BitKeeper for Windows (preview)

Choose one distribution for your architecture. GitHub Actions wraps each
download in an outer ZIP. Unpack that wrapper first.

- `BitKeeper-Portable-<arch>.zip` includes the CLI, GUI and private Tcl/Tk.
  Extract it to a writable subdirectory without semicolons and start `portable.exe`.
  Keep the folder name when moving the application and its sibling data folder.
- `BitKeeper-Setup-<arch>.exe` is a standalone installer. Run it directly.
  It checks the embedded payload for corruption, extracts it under TEMP,
  starts the bundled Tk installer, then attempts to remove the extracted files
  on exit. Use a short local TEMP path (classic Windows path length limit).
  The checksum is not a digital signature. Use trusted builds only.

The combined GUI preview remains available for diagnostics and scripted
installation. Instructions below referring to `setup.exe` or `install.tcl`
inside an archive apply to that combined preview.

Extract the complete archive to a local folder. Keep `runtime\` and `gui\`
beside `bk.exe`. No MSYS2, Visual Studio, or separate Tcl/Tk installation
is needed for the preview. Choose AMD64 for x64 Windows, i686 for 32-bit BitKeeper on x64,
or aarch64 for Windows 11 ARM64. The packaged Tcl/Tk and zlib use a static
C runtime. No separate Visual C++ Redistributable is required. The native
launcher and CLI use the Windows 10+ inbox Universal CRT.

## Distribution packaging checks

The direct distribution packager assembles the setup and portable ZIP
in a private sibling directory. It verifies the portable ledger (including
the required portable launcher and absence of maintenance files), then
reopens the ZIP and validates the same inventory before publishing the
two artifacts together. An existing output directory is refused; place
the new output outside the verified input stage. These are consistency
checks, not a signature or execution test.

The Windows-only `scripts/test-windows-package-metadata.ps1` prepares
inert file and header fixtures for a complete pair and rejection of an
occupied destination, a portable stage missing the required launcher,
and output under the input stage. It never launches the produced files.
This fixture is prepared for the existing native Windows workflow;
its execution remains unqualified on non-Windows hosts.

## Portable or installed

For portable use, extract the complete ZIP to a writable drive and run
`portable.exe`. This opens a terminal with a process-local PATH. Run
`bk helptool` for graphical help. The launcher points HOME, the application
data directories and temporary files to a sibling folder named after the
extracted directory with `.data` appended. Move both folders together.
No installer registration, persistent PATH changes or shortcuts are requested.
This is environment isolation, not a sandbox for other programs or Windows
history. A bare `bk.exe` invocation uses the calling shell's environment.

For a managed copy, run the standalone installer or the combined preview’s setup.exe. New GUI installs default to Start menu
links for Terminal and Help, user PATH, and Installed apps. Desktop Terminal
and the Explorer folder menu are opt-in. Open a new terminal to use PATH.
The Explorer verb may be under Show more options on Windows 11.
Only one managed installation at a time can own the current user's integration.
Update preserves these selections. Uninstall preserves modified links and
unrelated PATH entries. If the user changes the registry value type,
edits the spelling of the managed entry or adds a duplicate, removal
leaves the ambiguous PATH value intact and reports it for review. Check
the user environment settings before deleting any remaining entry.
An existing equivalent path is never claimed by setup. Installed apps
uses a temporary maintenance copy
outside the installation, which may remain in the Windows temporary directory.
The command-line installer defaults to no Windows integration.

From the extracted folder in PowerShell, run `.\bk.exe version` to check the
CLI and `.\bk.exe helptool` to check Tcl/Tk. Do not copy just `bk.exe` elsewhere.

## Release validation and first installation

CI checks every packaged image for direct and delayed compiler runtime
imports and traces the relocated GUI. For a separate clean-host test use
a disposable desktop with no target vcruntime140.dll and matching artifacts.
Run the test harness in host-native PowerShell 7. Example for ARM64

```powershell
.\scripts\test-windows-consumer.ps1 `
  -Architecture aarch64 -Stage C:\test\gui `
  -Tracer C:\test\cli\runtime-trace-tools\trace.exe `
  -Work C:\test\work -RequireMissingRuntime
```

This check requires the target runtime DLL to remain absent through installation,
update, removal and GUI testing. Hosted runs with a preinstalled runtime cannot
certify this clean-host scenario. Never remove a shared runtime to run the test.

### Tcl/Tk selection on Windows

Setup, portable mode and unpacked previews use the bundled Tcl/Tk 9.1.x.
The managed installation keeps that copy for recovery. Each time an installed
tool needs Tcl or Wish, BitKeeper looks for a pair in the same directory.
It reads absolute local entries from the machine PATH and then the current
user's PATH in the registry, followed by Program Files\Tcl\bin. Quoted
entries and environment-variable expansions to a single local drive path
are supported. Generic and numeric/versioned interpreter names (including
threaded names such as tclsh86t.exe) are recognized. The inherited process
PATH, the working directory and BK_TCLSH/BK_WISH overrides do not select a
packaged interpreter.

Each candidate must match the executable architecture and run the packaged
probe within four seconds. Both must support Tcl/Tk 8.6 or later with the
same major and minor version, ttk, zlib and large integers. The probe runs
before the requested script. No user operation is retried. Elevated sessions
use the bundled pair. Removing a system installation restores the fallback
on the next launch. BitKeeper never modifies the system Tcl/Tk installation.

The CI consumer tests exercise the production selector against an isolated
registry fixture containing a valid external copy of Tcl/Tk, missing pairs,
non-PE files and executables that ignore the probe. They also cover quoted
and expanded registry paths and versioned executable names on each target
architecture. This tests discovery without changing the runner's installed
PATH; the clean-desktop tests separately exercise the installed and portable
packages.

### External Tcl/Tk compatibility and desktop gate

A separate hosted CI matrix builds Tcl/Tk 8.6.18 and 9.0.4 from checksum-pinned
upstream sources for x86, x64 and ARM64. These are test fixtures only (the
upstream Tcl/Tk core, registry/DDE and source-archive dependencies), never
release dependencies. Optional Tcl extensions such as SQLite, Thread and
TDBC are not required by BitKeeper and are not built for these fixtures.
Each lane exercises the same registry selector and runs real BitKeeper Tcl and GUI commands through development-only overrides
in a disposable copy. The release tree remains unchanged: it contains only
the audited private Tcl/Tk 9.1.x. A passing fixture does not establish that
an unelevated managed installation on a real desktop found the system Tcl.

For that separate desktop gate, install the actual setup package, add a
matching external Tcl/Tk through its normal Windows installation, and open
a **non-elevated** PowerShell 7 terminal. Run for each installed runtime;
replace the paths and version with the real executable names:

~~~powershell
.\scripts\test-windows-managed-runtime.ps1 `
  -InstalledRoot C:\test\BitKeeper `
  -ExpectedTcl C:\Tcl86\bin\tclsh86t.exe `
  -ExpectedWish C:\Tcl86\bin\wish86t.exe -ExpectedVersion 8.6.18
~~~

Both the actual Tcl executable and the Wish window's process image must match
the expected system installation. A second check forces the private pair
through the portable policy. On a clean desktop with no compatible external
runtime (or in an elevated terminal), omit the three expectation parameters
to assert that the managed installation uses the bundled runtime. The script
does not edit PATH, the registry or the installed tree. Test the actual
portable ZIP and standalone setup using the clean-desktop procedure below.
Record the OS version, architecture and test markers separately for Windows
10 and Windows 11; hosted CI alone is not that evidence.

### Clean desktop test with the two release packages

For CI builds publishing `BitKeeper-Desktop-Validation-<arch>`, download
that validation kit and the matching standalone EXE and portable ZIP from the
same run. Follow its README; the wrapper uses inbox Windows PowerShell 5.1,
validates the SHA-256 and size of both packages before starting them, and writes
`desktop-result.json` and `desktop-test.log`. Use a known clean, non-elevated
Windows 10/11 desktop. The manifest ties the result to the commit and package
bytes; it does not authenticate the publisher. A hosted `strict=0` report is
not a clean-host result.

The original direct Tcl procedure is still available without the wrapper.
On a disposable Windows desktop, extract the portable ZIP to C:\test\portable.
Place the matching standalone EXE and scripts/test-windows-clean.tcl in C:\test.
From Command Prompt, run the following for x64. Adjust the EXE name for x86 or ARM64.

~~~bat
cd /d C:\test
mkdir trial
portable\runtime\bin\tclsh.exe test-windows-clean.tcl BitKeeper-Setup-x86_64.exe trial
~~~

Use a fresh empty trial directory. The script runs with the portable Tcl, checks
for versioned compiler runtime DLLs in the process's Windows system directory
before and after the test, limits PATH to Windows, loads Tk, runs the portable
version check and exercises the standalone installer with shell options disabled.
Success prints BK_WINDOWS_DISTRIBUTION_TEST_OK with strict=1. The hosted CI mode
records preinstalled runtimes and reports strict=0. Only use the strict result
on a known clean machine. The system directory check alone cannot certify the
entire machine.

### GUI checks

CI opens msgtool and helptool, exercises difftool and citool on a temporary
repository, verifies revtool's revision graph and csettool's latest file list,
and checks the outputtool widget after a real child process finishes.
It loads the definitions and Tk resources for bugform, supportform, fmtool,
fm3tool, renametool, setuptool and installtool without running their entry
procedures. These checks do not cover interactive merge or submission flows.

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

`gui-imports.tsv` records direct and delayed imports for every packaged EXE
and DLL. Staging and consumer checks reject shared VC runtime imports, private
copies of system DLLs, and missing required imports. The trace covers the
exercised code paths. Other Windows components may have their own dependencies.

## W09a managed per-user installation with bundled Tcl

Double-click `setup.exe` in a trusted, extracted GUI archive or use Command Prompt.

```bat
.\runtime\bin\tclsh.exe .\install.tcl
"%LOCALAPPDATA%\BitKeeper\bk.exe" version
"%LOCALAPPDATA%\BitKeeper\bk.exe" helptool
```

The default target is `%LOCALAPPDATA%\BitKeeper`. The installer does not need
administrator privileges for that directory. A separate local
destination with an existing parent directory can be selected with
`-Destination C:\test\BitKeeper`. Use the same destination for subsequent
operations. The native CLI-only ZIP remains portable and is not managed by this
GUI installer.

Close BitKeeper tools before updating or removing them. Run these commands
from the **new** extracted archive (update) or an extracted archive (uninstall),
not with the working directory inside the installation:

```bat
.\runtime\bin\tclsh.exe .\install.tcl -Action Update
.\runtime\bin\tclsh.exe .\install.tcl -Action Uninstall
```

Update and uninstall require a matching installation receipt and exact
SHA-256 inventory (`payload.tsv`), including regular directory entries.
Modified or extra files, unknown destinations, and reparse points (including
junctions) are refused. Keep repositories and personal files outside the
installation directory. The inventory detects accidental changes; it is not
a digital signature, and does not attest file ACLs or NTFS alternate streams.
Only execute packages obtained from a trusted source.

The update validates a separate sibling staging directory and probes Tcl
before moving the old tree aside. With the installation lock still held,
it verifies the receipt and file inventory at the final path and starts the
bundled Tcl interpreter there. Only a successful activation allows cleanup
of the previous installation.

If publication or activation fails, the installer checks the backup against
the original receipt and inventory. It moves a failed replacement to a
`.bk-failed-*` sibling, restores the previous tree and checks it again.
An update that rolls back still reports failure. After a successful rollback,
confirm `bk version` in the restored directory and inspect the retained
replacement before removing it.

If the backup changed, a destination became occupied or recovery failed,
stop and inspect the reported paths. Preserve both copies and personal
files. Do not start an unverified replacement. The lock serializes installer
operations but cannot protect against power loss or unrelated writers.
After an interruption, check for a running installer before touching any
`.bk-install.lock`, `.bk-new-*`, `.bk-old-*` or `.bk-failed-*` sibling.
Keep untouched copies until you have checked their inventories and receipts.
The installer does not manage other profiles or remove shared runtimes.

CI consumer jobs exercise real artifact installation, Tcl startup, CLI
version, replacement with changed package bytes, uninstall, inventory
mismatch rejection, architecture mismatch, unmanaged destinations, junctions
an existing lock, failed activation and a changed backup. Clean desktop first-install testing and a signed
graphical installer remain separate release gates.

## W09b-01: graphical setup with its own Tcl/Tk

Extract the complete GUI ZIP for your Windows architecture and double-click
`setup.exe`. No system Tcl or Tk installation, file association, interpreter
on PATH, or MSYS installation is needed. The native launcher uses only the
Windows inbox runtime and starts the bundled `runtime\bin\wish.exe` by
absolute path with a Windows-only PATH and no inherited Tcl library overrides.
Do not copy just setup.exe away from the extracted archive.

Install, Update and Uninstall call the same Tcl procedures as the command line.
The bundled launcher checks Windows reparse points and hashes files with
Windows CNG. The installer needs no PowerShell or system Tcl/Tk. PowerShell
remains a build and CI tool.

Run setup from an extracted archive outside the managed installation directory,
particularly when updating or uninstalling, so Wish is not running from the
tree to be replaced or removed.

Consumer CI must trace a real relocated setup window with deliberately poisoned
Tcl/Tk environment variables and fake external interpreters, reject a launcher
missing its private runtime, and invoke the real GUI install, duplicate-install
rejection, update and uninstall buttons in a disposable directory. Static
import inspection additionally rejects direct private Tcl/Tk or shared VC
imports by setup.exe itself. Shell integration tests run against temporary
registry keys and folders. Clean desktop validation remains a separate gate.

## Authenticode test builds (W01–W04)

The Windows consumer job tests a separate copy on hosted x86_64, i686
and aarch64 jobs. It signs staged EXEs and DLLs before rebuilding the
payload inventory, packages the copy, then signs the finished standalone
installer. The portable ZIP carries signed binaries inside it. The job
checks Windows signature status and the expected signer, verifies the
extracted portable inventory and exercises both launchers. A one-byte
change must cause a signature hash mismatch and setup exit code 7.

The self-extractor reads the PE security directory to locate the end of
the payload before any certificate table and alignment padding. Its own
digest checks corruption. Verify the publisher separately before running
downloaded files.

Only use disposable hosted runners for this test. A non-exportable
one-hour test key is created in the runner's user store. The public
certificate is temporarily trusted in the machine root store during
verification. Cleanup removes trust and deletes the key before launching
the packages. No test certificate, key or test-signed build is uploaded.
Look for BK_WINDOWS_SIGNING_OK in each consumer log. The ordinary preview
artifacts remain unsigned. Use the separate manual procedure below for release candidates.

## Manual release signing (W05)

### Default signing with osslsigncode

Use a dedicated FreeBSD, Linux or Windows workstation with Python 3.9+
and a current [osslsigncode](https://github.com/mtrojnar/osslsigncode)
build supporting OpenSSL 3 providers, PKCS#11 and RFC 3161. On FreeBSD,
start with `pkg install osslsigncode python3`. Install the appropriate
OpenSSL provider and the hardware token vendor's PKCS#11 module separately.
Confirm the installed signing tool supports -provider and -pkcs11module.
The release host needs neither a Windows SDK nor Java.

Use the matching unsigned BitKeeper-Setup-ARCH.exe and
BitKeeper-Portable-ARCH.zip from one reviewed Windows run, without the
outer GitHub download wrappers. Check both SHA-256 values against the
reviewed desktop kit manifest obtained through a trusted channel. Confirm
the publisher certificate's SHA-256 fingerprint independently (64 hex
digits without separators). Use a public PEM certificate chain, signer
and timestamp trust anchors and a provider-backed non-exportable key.
Configure the provider's secure PIN prompt. Never include a PIN in the
URI, arguments, logs or environment. Keep real provider settings and
token identifiers off GitHub.

Example in a local POSIX shell with site-specific paths and public
parameters supplied locally. On Windows use the same Python arguments
with native paths. The working directory and output parent must be private.

```sh
python3 scripts/sign_windows.py --arch x86_64 --input unsigned --output candidate-x64 \
  --setup-hash "$SETUP_SHA256" --zip-hash "$ZIP_SHA256" \
  --provider "$PKCS11_PROVIDER" --module "$TOKEN_MODULE" \
  --key "$TOKEN_URI" --certs "$PUBLIC_CHAIN" --leaf "$LEAF_SHA256" \
  --ca "$CODE_ROOTS" --tsa-ca "$TSA_ROOTS" --timestamp "$HTTPS_TSA"
```

The signer checks the BKS1 payload and both inventories, signs each PE
once, rebuilds both inventories and signs the finished installer. It
requires successful signature verification for the specified leaf and
explicit confirmation of timestamp verification. Unrecognized verification
output stops the release. Move only the three candidate files to Windows.
Keep the unsigned artifacts separate.

### Independent Windows check for both signing methods

Use a reviewed checkout on a Windows machine with PowerShell 7.2+. Supply
the expected Windows certificate thumbprint independently (40 hex digits).
Verify the candidate hashes against the trusted signing host's record as
well. SHA256SUMS by itself cannot authenticate the ZIP or its scripts.

```powershell
.\scripts\verify-windows-release.ps1 -Directory .\candidate-x64 -Architecture x86_64 -Thumbprint $expectedThumbprint
```

This checks local hashes, the outer installer signature, the portable
inventory and each portable EXE/DLL through Windows Authenticode with
mandatory timestamps. It does not execute the files or require SignTool.
Run clean desktop validation separately before distributing any candidate.

Linux CI uses an ephemeral in-memory key with real osslsigncode against
all three preview architectures. No test-signed output is published.
The Windows negative test rejects untimestamped test candidates.
Live hardware, trusted timestamps and FreeBSD remain manual checks.

### Optional Microsoft SignTool backend

Run on a dedicated Windows signing workstation with PowerShell 7.2 or
newer and Microsoft Windows SDK SignTool. Use a reviewed checkout and
a Windows user certificate in CurrentUser\My with code-signing EKU,
a valid CA chain and a provider-backed private key. Use a non-exportable
key. No PFX, password or key material belongs in the checkout, workflow,
release directory or command line. The script does not import certificates,
alter trust, run the signed applications or upload anything.

Select one tested architecture and matching GUI stage (the directory with
payload.tsv) and CLI artifact (gui-bootstrap/sfx.bin) from the same
reviewed revision. Verify their provenance separately. Obtain the expected
SHA-256 digests of payload.tsv and sfx.bin from the trusted build record
or an independently reviewed build. Computing both values from an
unverified download cannot establish its origin. Extract both inputs
to a private local working directory and keep it unchanged during signing.

Example for x64. Set the PowerShell variables on the workstation. Supply
a trusted absolute SDK executable path, a certificate thumbprint without
spaces and your provider's public HTTPS RFC 3161 endpoint without query
parameters or credentials. Select an existing parent and a fresh output
directory outside the stage.

```powershell
$params = @{
    Stage = 'C:\release\gui'
    Stub = 'C:\release\cli\gui-bootstrap\sfx.bin'
    Architecture = 'x86_64'
    LedgerSha256 = $reviewedLedgerHash
    StubSha256 = $reviewedStubHash
    Thumbprint = $signingCertificateThumbprint
    TimestampUrl = $timestampService
    SignTool = $sdkSignToolPath
    Output = 'C:\release\candidate-x64'
}
.\scripts\sign-windows-release.ps1 @params
```

SignTool uses /sha1 only to select the certificate. File and RFC 3161
timestamp digests use SHA-256. See the [SignTool reference](https://learn.microsoft.com/windows/win32/seccrypto/signtool).
Verification requires the selected signer, a valid timestamp and successful
SignTool verification without warnings. If signing fails, resolve the
reported problem before retrying. Never distribute temporary files.

The candidate directory contains the signed setup EXE, portable ZIP with
signed EXEs and DLLs, and SHA256SUMS for both final files. Checksums alone
do not establish publisher identity. Repeat for i686 and aarch64 with
matching inputs and separate output folders. Validate the final files on
clean desktops, including install, upgrade, removal and portable relocation.
Preview validation kits contain different hashes and cannot certify signed
candidates. Publication remains a separate manual decision.

CI tests the shared packaging logic using disposable certificates. It
rejects input hash mismatches, a wrong signer and a missing timestamp. It checks both
output hashes. BK_SIGNING_POLICY_OK records these checks. CI does not
exercise a production provider or the live timestamp service.
