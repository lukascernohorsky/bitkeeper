# Installing and building BitKeeper

This guide describes the stable source snapshot. See [build portability](build-portability.md) for historical CI evidence and limitations. A documented command is not certification of every OS release.

## Obtain the source

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git rev-parse HEAD
```

Record the revision when reporting build failures. Use a clean checkout for packaging. On Unix, choose absolute source, object and install paths without spaces or other special characters (configure accepts letters, digits, underscores, dots, slashes, plus and minus; avoid `..` path components).

## Choose Tcl/Tk and dependency providers

BitKeeper prefers compatible system Tcl/Tk 8.6 or later. Native configuration tests Tcl startup, version and autoloading, and looks for a version-matched Wish before trying generic `wish`. The Wish executable check alone does not establish GUI compatibility: select a matching Tcl/Tk pair and run the installed GUI test. The pinned private pair in [vendor/sources.lock](../vendor/sources.lock) is Tcl/Tk 9.1.0, not 8.5.

| Configure mode | Behavior |
| --- | --- |
| `--with-deps=auto` (default) | Prefer compatible system providers; use verified local archives for missing dependencies. |
| `--with-deps=system` | Require system providers; no automatic private fallback. |
| `--with-deps=bundled` | Build pinned private providers from verified local archives. |

To let configure choose, prepare the required archives while online if fallback must be available:

```sh
make fetch-deps
make check-deps
./configure --with-deps=auto
make config-summary
```

Use `gmake` on FreeBSD. For a known installed pair, set `TCLSH` and `WISH` to the actual versioned executables when running native `configure --with-deps=system`. Do not leave those overrides set when selecting a private runtime. Use a fresh build directory when changing providers. Tcl/Tk selection here is at build time. For installed Windows runtime selection, see the [Windows preview guide](windows-native-preview.md#tcltk-selection-on-windows).

### Cryptography and repository compatibility

Use a fresh build tree after upgrading. Unix builds use the target system's
OpenSSL 3.x libcrypto in all dependency modes. Install `libssl-dev` on Debian
or `openssl-devel` on Fedora. FreeBSD uses base headers and `-lcrypto`.
Other Unix targets need the correct target `libcrypto.pc`. For cross builds
supply target-only pkg-config metadata and a matching target toolchain.
Configure checks the headers and links a probe without running target code.

```sh
./configure --objectdir=/tmp/bk-crypto-objects --with-deps=system --disable-gui
make -C /tmp/bk-crypto-objects config-summary
make -C /tmp/bk-crypto-objects -j4
```

Use `gmake` on FreeBSD. Expect `LEGACY_DIGEST_PROVIDER=libcrypto`.
The explicit option `--with-legacy-digest=libcrypto` remains valid.
Remove the old `--with-tomcrypt`, `--with-tommath` and
`--with-legacy-digest=tomcrypt` options. Native Windows builds use CNG
(`bcrypt.dll`) and report `LEGACY_DIGEST_PROVIDER=cng`. Keep the matching
Tcl/Tk runtime files, including Tcl's own LibTomMath DLL where required.

Historical MD5 and SHA-1 fingerprints, BK64 encoding and root identifiers
remain part of repository compatibility. A policy that disables these
algorithms can prevent repository operations. The build does not enable
additional providers or change the machine's crypto policy.

## FreeBSD

The native test minimum is FreeBSD 15.2-RELEASE or a newer RELEASE, with GUI coverage subject to the portability notes. Historical 15.0 and 15.1 results are not qualification of 15.2. Install build prerequisites as administrator (example with Tcl/Tk 8.6):

```sh
pkg install git gmake gperf groff ghostscript10 bison flex pkgconf tcl86 tk86 pcre2 liblz4
```

As an ordinary user:

```sh
TCLSH=/usr/local/bin/tclsh8.6 WISH=/usr/local/bin/wish8.6 \
    ./configure --prefix=/usr/local --libexecdir=/usr/local/libexec/bitkeeper --with-deps=system
gmake -j4
gmake install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

For the Tcl/Tk 9.1 packages, verify that `tcl` and `tk` provide the matching versioned executables before using them:

```sh
# Administrator: pkg install tcl tk
pkg info tcl tk
TCLSH=/usr/local/bin/tclsh9.1 WISH=/usr/local/bin/wish9.1 \
    ./configure --prefix=/usr/local --libexecdir=/usr/local/libexec/bitkeeper --with-deps=system
gmake -j4
gmake install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

For a managed installation, use a clean checkout and run `gmake package-pkg` (default package dependencies: `tcl86`, `tk86`). With FreeBSD's 9.1 `tcl`/`tk` packages installed, use instead:

```sh
TCL_PACKAGE=tcl TK_PACKAGE=tk gmake package-pkg
```

Inspect the unsigned package in `build/packages`, then install the selected file with `pkg add /path/to/package.pkg` as administrator. These are local reference packages, not official FreeBSD packages. See [packaging](../packaging/README.md) for metadata limitations.

## Debian 13 and newer

The intended Debian package baseline is Debian 13 (trixie) and newer; validate each newer release separately. GNU groff 1.23 or newer is required. Debian amd64 and arm64 have documented CI coverage.

```sh
sudo apt update
sudo apt install git build-essential pkgconf file perl gperf groff ghostscript bison flex tcl tk \
    libpcre2-dev libssl-dev liblz4-dev zlib1g-dev
./configure --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/bin/bk" cli
```

For a local Debian package, also install dpkg-dev and the Build-Depends in [debian/control](../packaging/debian/control), then run `make package-deb` from a clean checkout. Inspect the package in `build/packages` and install the selected file with `sudo apt install /absolute/path/to/package.deb`. Remote publication is a later release step; local binary packaging does not establish distribution-ready metadata.

## Additional Linux package recipes

The following recipe tests passed in [the integration of `57904f16`](https://github.com/lukascernohorsky/bitkeeper/pull/207). They exercise specific CI environments, not every distribution version or derivative. Follow the matching recipe from the revision you intend to build. These are development snapshots and reference recipes, not packages published by the distributions or through OBS.

| Targets tested | Recipe | CI evidence |
| --- | --- | --- |
| Ubuntu 24.04 and 26.04 LTS | [Ubuntu DEB](../packaging/ubuntu/README.md) | [Build and installed smoke checks](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816894153) |
| Fedora 44, AlmaLinux 10, openSUSE Leap 16.0 and Tumbleweed | [RPM recipes](../packaging/rpm/README.md) | [Source and binary build, installed smoke checks](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893964) |
| Arch Linux x86_64 | [Arch PKGBUILD](../packaging/arch/README.md) | [Build, installation and removal](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816894101) |
| Alpine Linux and Gentoo | [Alpine APKBUILD](../packaging/alpine/README.md), [Gentoo ebuild](../packaging/gentoo/README.md) | [Native build, installation, smoke checks and removal](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893961) |

### Manual Fedora build (experimental)

The following manual build is separate from the Fedora 44 RPM recipe above. Check package availability for your Fedora release.

```sh
sudo dnf install git gcc make pkgconf-pkg-config file perl gperf groff ghostscript bison flex tcl tk \
    pcre2-devel openssl-devel lz4-devel zlib-devel
./configure --prefix=/usr/local --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

Verify package names and compatible versions for the chosen release. Refer to the recipe table above and the [support matrix](cs/DOC-55-SUPPORT-MATRIX.md) for precise CI coverage.

## Windows (native Setup and Portable previews)

Choose x86_64 for x64 Windows, i686 for 32-bit BitKeeper on x64 Windows, or aarch64 for Windows 11 ARM64. The [verified Windows run](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974) produced Setup and Portable previews on all three architectures. GitHub Actions wraps the downloads in an outer ZIP; unpack that first.

- **Setup:** run `BitKeeper-Setup-<arch>.exe` from a trusted build. After installation, open a new terminal and run `bk version` and `bk helptool`.
- **Portable:** extract all of `BitKeeper-Portable-<arch>.zip` and start `portable.exe` from the writable directory. Run the same checks in the terminal it opens. Keep the application and its sibling `.data` folder together when moving them.

These previews include a private Tcl/Tk runtime: no separate Tcl/Tk, MSYS2 or Visual C++ Redistributable is required for these packages. Managed installations can select a compatible system Tcl/Tk pair, falling back to the bundled pair; portable mode uses the bundled runtime. See [Windows preview](windows-native-preview.md) for precise runtime behavior, installer integration and clean-host checks. Hosted CI does not certify first installation on a clean desktop, native 32-bit Windows or x64 emulation on ARM64. These preview results do not establish production signing.

### Native development build (Windows)

The [Windows toolchain workflow](../.github/workflows/windows-toolchain.yml) is the authoritative end-to-end recipe: prepare the hash-verified toolchain, GNU make, Tcl and target C-library inputs exactly as it specifies, including native Visual Studio tools for Tcl/Tk. Do not use the retired MSYS bootstrap. The following AMD64 example invokes the same scripts from the checkout using PowerShell 7, after preparing the named input directories and the generated helptxt file as in the workflow. Choose a fresh work directory; replace the example paths with your verified inputs.

```powershell
$work = 'C:\bk-work'
& scripts/build-windows-tcl.ps1 -Work "$work\tcl-native" -TomMathInput "$work\tcl-tommath"
& scripts/build-windows-cli.ps1 `
  -ToolchainBin "$work\llvm-mingw\bin" -Make "$work\make\make.exe" `
  -Tcl "$work\tcl-native\install\bin\tclsh91.exe" `
  -Deps "$work\windows-deps" -Output "$work\cli"
& scripts/build-windows-tcl.ps1 -WithTk -Work "$work\tcltk" -TomMathInput "$work\gui-deps"
& scripts/stage-windows-gui.ps1 -TclTkWork "$work\tcltk" -Output "$work\gui" `
  -Cli "$work\cli" -HelpFile "$work\gui-help\helptxt"
& scripts/test-windows-gui.ps1 -Stage "$work\gui" `
  -Tracer "$work\cli\runtime-trace-tools\trace.exe" -Work "$work\gui-test"
```

These are build entry points, not a standalone dependency bootstrap or a finished installer. For i686 and ARM64 follow the architecture-specific workflow arguments (including cross-only compilation where used) and test the resulting artifact on the matching target. The preview uses its staged private runtime.

## macOS (experimental)

macOS is not certified by the current CI matrix. With Apple's command line developer tools and [Homebrew](https://brew.sh/) already installed, try the following native system-library build. Verify formula availability and compatible versions on the chosen macOS and architecture. The `tcl-tk` formula provides Tcl/Tk 9; use the actual matching versioned executables (example 9.1).

```sh
brew install make groff gperf ghostscript bison flex pkgconf tcl-tk pcre2 openssl@3 lz4 zlib
export PATH="$(brew --prefix bison)/bin:$(brew --prefix flex)/bin:$PATH"
export PKG_CONFIG_PATH="$(brew --prefix zlib)/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
TCLSH="$(brew --prefix tcl-tk)/bin/tclsh9.1" WISH="$(brew --prefix tcl-tk)/bin/wish9.1" \
    ./configure --prefix=/usr/local --with-deps=system
gmake -j4
gmake install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

Check [Homebrew Tcl/Tk](https://formulae.brew.sh/formula/tcl-tk) for the actual series. This recipe is a starting point for testing, not a validated macOS build or signed package. Do not install into system directories before a successful staged build and GUI test.

## Offline and CLI-only builds

On Unix, fetch the pinned archives explicitly while online. A core source archive does not include them; a full source archive (`make dist-full`) includes the verified archives. Offline does not remove compiler or platform prerequisites. In addition to the native build tools above, private Tk 9.1 on X11 requires X11/Xft and HarfBuzz development headers. Install them before disconnecting.

```sh
# Debian 13 (X11 private GUI prerequisites)
sudo apt install libx11-dev libxft-dev libharfbuzz-dev
# Fedora equivalent (on Fedora only)
# sudo dnf install libX11-devel libXft-devel harfbuzz-devel
# FreeBSD equivalent (as administrator, on FreeBSD only)
# pkg install libX11 libXft harfbuzz
```

Use the platform's additional X11 prerequisites if requested by Tk's configure. Fetch and check while online, then build with no network access:

```sh
make fetch-deps
make check-deps
./configure --with-deps=bundled
make -j4
make install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

Substitute `gmake` on FreeBSD. The default prefix here is `/usr/local`. Use `--disable-gui` at configure time for a CLI-only build; native Tcl generators remain necessary, but GUI libraries are not required for that configuration.
Use a fresh `DESTDIR` or installation prefix when changing from a GUI build to a CLI-only build. Direct `make install` refuses existing GUI data, compatibility links or private Wish/Tk assets before modifying the installation; it also rejects invalid GUI/runtime directories. It does not silently delete existing files. A compatible CLI-only-to-GUI addition and normal same-profile reinstallation remain supported. Use the package manager's upgrade/removal procedure for a managed installation, or review the old installation explicitly before migrating. An existing `.bk-data-path` descriptor must be a regular file, not a symlink, containing exactly the installer-calculated relative data path followed by one newline. Direct installation refuses a different or malformed descriptor, directory-chain conflicts, incompatible top-level payload types and conflicting manual/notice/reference file types before changing anything. Valid directory ancestors may be ordinary system symlinks to directories. This is a preflight for these known conditions, not an atomic rollback guarantee for later disk or I/O failures. Use a fresh `DESTDIR` for each native package build. Bundled does not imply a fully static executable or absence of platform runtime dependencies. See [vendor instructions](../vendor/README.md).

## Verify and install

`DESTDIR` creates a staged filesystem tree; it does not install BitKeeper in the running system. On Unix, test that staged CLI and GUI before installation. In a working graphical session run the GUI test directly; for an X11 headless environment use Xvfb (on Debian install `xvfb` and `xauth`). Adjust the path to the configured prefix.

```sh
BK="$PWD/pkgroot/usr/local/bin/bk"
sh scripts/smoke-installed.sh "$BK" cli
xvfb-run -a sh scripts/smoke-installed.sh "$BK" gui
```

The GUI smoke checks Tcl/Tk and executes GUI repository tests. On native macOS/other graphical desktops, use `sh scripts/smoke-installed.sh "$BK" gui` instead of Xvfb where appropriate. For an explicitly CLI-only build, run `sh scripts/smoke-installed.sh "$BK" cli-only` instead. It verifies the ordinary Tcl/CLI smoke checks and rejects GUI assets or a private Tk runtime in the installed image. It does not require the system Tk package to be absent. The existing `cli` mode also works on GUI-capable installations; it does not assert a CLI-only layout.

Prefer a managed package with a recipe validated for the target system. For a manual Unix installation, build and test using a dedicated `/usr/local` prefix first; then, if no package manager owns those paths, run `sudo make install` (FreeBSD: `gmake install` as administrator). Do not use this command on a build configured for `/usr` to overwrite distribution-managed paths. Verify with `command -v bk`, `bk version` and `bk helptool` in a graphical session.

Use `make config-summary` to inspect dependency providers and `make test-build` for offline build checks. Run `make test-regression REGRESSION_JOBS=2` as a non-root user with resolvable hostname and local SSH/network prerequisites. Use `gmake` on FreeBSD.

If configure fails, check dependency versions and compiler diagnostics rather than forcing incompatible libraries. If a staged executable cannot find data, retain the private runtime and relative compatibility links. Report the revision, OS, architecture, configure arguments and complete failing command.

See [packaging](../packaging/README.md) for package metadata and licensing limitations. The project is Apache-2.0; third-party components have separate terms.

## Desktop appearance

See [adaptive native GUI appearance and legacy fallback](gui-native-appearance.md)
for optional desktop preferences and current qualification.

## Create a repository

Use `bk setup directory` from a terminal or `bk setuptool directory` to open
the graphical setup wizard. When standard input, output and error are
terminals, successful CLI setup reports
`setup: repository successfully created: /full/repository/path` on stderr.
The receipt is emitted after the initial commit and any requested component
attachment have completed, and refers to the newly created repository (not
its product). A failed setup does not print it. Captured/redirected output,
`bk setup -p`, help and the graphical wizard retain their existing behavior.
Scripts that run with a terminal may set `BK_NOTTY=1` to omit the receipt.

The graphical wizard accepts a typed or explicitly supplied destination and
shows its absolute preview without rewriting it. Browse selects an existing
folder; append a new repository name if needed. Only an appropriate empty
current directory outside existing repositories is offered automatically.
For example, `/home/cerluk/Projekty/bkTest` and `/home/Projekty/bkTest` are
separate destinations. A nonexistent destination is valid: setup attempts
to create missing directories. The preview distinguishes a missing target,
an existing directory, a non-directory component, and paths that cannot be
verified; it shows the nearest existing directory when known. A possibly
unwritable directory is advisory only. Native setup attempts to create the
requested path; if that fails, it reports the actual attempted directory
component where available and the original system error. It does not
assume that every inaccessible path is nonexistent. The wizard reports the actual child exit
status and diagnostic (including permission errors), and ordinary output
from a successful creation is not classified as an error.

## `bk setup` waits for the uniqdb lock

When creating a repository, `bk setup` now uses the same hostname check as
`sane` and `commit` before probing or initializing the destination or
creating its first delta, which would otherwise start the uniq daemon.
A disallowed short/localhost name fails before setup writes repository or
uniqdb state. This is a preventive fix, not automatic recovery of a lock
left by a previous version. The hostname rules are unchanged (including
valid explicit `BK_HOST` and existing warning-only cases); the read-only
`bk setup -p` and help remain usable during hostname troubleshooting.

The uniq daemon must hold the legacy uniqdb lock while it uses the database.
The current owner record contains only a PID, hostname and time. If the
warning shows different `real` (current) and `host` (recorded) names,
including a short name and its apparent fully qualified counterpart, a
local process lookup cannot establish whether the recorded owner is gone.
Hostnames can change with DNS and hostname configuration, and `/tmp` can be
shared with another machine or jail. The diagnostic deliberately does not
use a foreign/ambiguous hostname to decide that an owner PID no longer
exists. Lock acquisition, stale-lock checks and retry times are unchanged.

To investigate on FreeBSD, use the same `bk` binary (for example `./src/bk`
from a source tree). Substitute the **actual lock path and recorded PID**
from the warning in the last two commands:

```sh
./src/bk gethost -r
hostname
hostname -s
ps -p RECORDED_PID -o pid,command
ls -l ACTUAL_LOCK_PATH
cat ACTUAL_LOCK_PATH
df -T /tmp
mount -p
```

A short hostname may be printed by `bk gethost -r` with a nonzero exit
status. Check with the machine/jail administrator whether the directory
containing the lock and the uniqdb are private or shared, whether the
recorded hostname denotes this machine, and whether any BitKeeper process
in the owning environment is active. The recorded PID must be checked in
that environment, not merely in another host/jail's process list. Do not
remove locks or database files based on a missing local PID or matching
hostname prefix. If the owner is alive, let it finish; request manual
recovery only after exclusive ownership and process termination have been
established. Correct inconsistent hostname/DNS configuration to reduce
future changes in the canonical name.

### Future local uniqdb lock identity (design only)

The legacy `PID HOST TIME` record and its hard-link acquisition must remain
unchanged until all interoperating clients can understand a new protocol.
Do not append fields: the legacy parser expects exactly two spaces. A v2
identity sidecar can initially add **diagnostic evidence only**, with a
version marker, machine identity, boot identity, process-visibility
namespace, PID/start generation and a binding to the precise legacy record.
Publish it only after successful legacy acquisition in an independently
verified private owner-controlled directory; verify the exact record and
file identity, ownership, regular-file type and sidecar provenance. Missing,
changed, unknown or ambiguous metadata is not evidence that a lock is stale.
A crash before sidecar publication therefore leaves a legacy lock, not a
lock that can be automatically removed.

A future local-only v2 acquisition gate should use a kernel-maintained
per-user lock held by the daemon for its full lifetime. It may make automatic
stale reclamation of a v2 record possible only after independently proving
that all participants obey the gate, that the storage and PID namespace are
not shared with other participants, and that the exact owner process is
absent or has a different start generation within the proven same identity.
A host identifier alone, an address, a boot timestamp, a short name, or a
reusable jail/namespace/PID number is not adequate. Linux boot ID and PID
namespace identity and FreeBSD host/jail facilities need separately validated
platform adapters; unavailable or uncertain evidence must fail closed.
Reboot/PID-reuse, cloned machine IDs, jail visibility, simultaneous contenders,
legacy writers, interrupted sidecar creation and replacement races must be
covered before changing any stale decisions. Old readers do not honor a new
gate, so a sidecar cannot authorize automatic legacy-lock unlinking in mixed
versions. Retaining the legacy gate and explicit opt-in after migration is
required; remove neither gate while a participant may still rely on it.
