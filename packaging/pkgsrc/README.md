# MINIX pkgsrc preparation (CLI system dependencies)
[Česká verze](README.cs.md)

This is the BitKeeper-side preparation for the shared
[MINIX pkgsrc overlay](https://github.com/lukascernohorsky/minix3_upgrade/pull/526).
The qualified source candidate used there is BitKeeper #303
`f8b8fb561873d1d4569e92e1b01e8d7176518a91`, not this unqualified
development candidate. The verified source archive is
`bitkeeper-f8b8fb561873-core.tar.gz` (9,312,296 bytes, SHA-256
`94306315f779fc2735aacb74d98cd75044b2a7fd5dad734f7c0958a2fa2fbe77`).
It was reproduced byte-for-byte twice with `make dist-core`. Keep that
pin and its distinfo until a newer candidate has its own measured archive
and relevant qualification.

## Configuration and dependencies

The exact native i386 prerequisite run
[52162122808](https://github.com/lukascernohorsky/minix3_upgrade/actions/runs/52162122808)
reported `Minix minix 3.4.0 ... i386`. It booted the installed SATA image
offline but the base Clang 3.6 rejected C17 and pkg-config/Tcl/bmake were
not found in PATH. This is not a BitKeeper build. Use an actual qualified
native GNU make, C toolchain, Tcl >=8.6, pkg-config, groff and the system
dependency development headers from the offline pkgsrc bundle. The shared
recipe still declares gperf, bison and flex provisionally. The current Tcl
command generator has a fallback when a compatible GNU gperf is absent;
the keyword lookup generator is entirely Tcl. The actual host-only
source-package build below passed without gperf, bison or flex. Do not
remove those provisional native dependencies until the native MINIX
package build verifies that the same paths work there.

The actual `doc/Makefile` runs groff and the Tcl reference-card generator;
its PDF rule uses the tracked, nonempty preformatted PDF when `ps2pdf`
is unavailable. Ghostscript is therefore optional for this source build.
The pkgsrc template still marks Perl as a provisional build tool; direct
Makefile inspection found the explicit Perl call in the Debian metadata
checker, not the native install entry point. Remove provisional tools
only after the actual native build proves they are unnecessary.

The CLI profile needs system OpenSSL 3.x libcrypto,
PCRE2, LZ4 and zlib; Tcl remains required for generator/runtime scripts.
Tk is a separate GUI profile, not a mandatory CLI dependency. Do not
bundle duplicate standalone TomCrypt/TomMath libraries.

The actual `src/mkconf.sh` now recognizes the native Minix spelling,
retains the existing compile/link time-field feature probe and selects
the ordinary non-Linux procfs regression path even when a /proc directory
exists. The path avoids assuming Linux diagnostic procfs layout, not
disabling ordinary repository behavior. Run the new compile/link-only
host model on a machine that has all four system development libraries:

    sh scripts/test-minix-platform-config.sh

All three OS spellings and the Linux reference were checked using the
actual configuration script, compiler and system library link probes.
No generated probe or BitKeeper executable is executed. This is
host-model portability evidence only; it does not qualify MINIX.

## Source and installed notice inventory

`source-notices.tsv` records SHA-256 of named tracked source evidence
from the exact #303 tree; these files were not changed by the Minix
configuration correction. Root LICENSE is Apache-2.0 and NOTICE records
BitMover attribution. The tracked GNU diffutils and patch directories
carry their individual COPYING texts (GPL-2.0-or-later evidence in their
source headers). The embedded GNU config.guess text in
`src/utils/bk_version` has its own license and stated exception; do not
assume the project root license covers it. Windows WinCtl has a separate
source notice and is not part of this Unix CLI installed profile. Other
source-level terms and complete corresponding-source obligations still
require review. See `vendor/LICENSES.md` and `vendor/NOTICE-AUDIT.md`.

The actual installer requires and copies the four project/GNU notices
before completing staging, with the following ordinary target paths
relative to PREFIX:

- `share/doc/bitkeeper/LICENSE`
- `share/doc/bitkeeper/NOTICE`
- `share/doc/bitkeeper/licenses/diffutils/COPYING`
- `share/doc/bitkeeper/licenses/patch/COPYING`

Compare these four files byte-for-byte with the exact source archive
during native staging.

The offline `sh scripts/test-pkgsrc-notices.sh` checks the seven source
checksums and four installed notice paths through the production installer
using a non-runnable inert CLI image (sh/dash/bash verified). It is part
of the ordinary offline build-infrastructure tests, not native PLIST evidence.
For system dependencies, record the actual
installed package origins, versions and their own notices; do not apply
the bundled GUI notice audit to the system CLI profile. The license of
the source archive and the licensing of the installed binary package
are separate review questions.

This is a named-notice inventory, not a final file-level license audit
or distribution approval. The shared pkgsrc recipe remains disabled until
a complete native MINIX PLIST, dependency package inventory and reviewed
license expression are available. Do not generate a native PLIST from
the Linux/FreeBSD GUI stage.

The named ledger is verified against an independent ordered list of
all seven required source paths and scopes, with strict three-column
SHA-256 rows and six inert rejection controls (duplicate, omission,
relabel, reordering, extra column and changed digest). This does not
turn source-level licenses into proof that the corresponding code is
linked into the installed package. The project build's own patch wrapper
invokes the system `patch` utility; keep the declared GNU diffutils and
patch dependencies until native command compatibility is verified.

For the system CLI profile, the installed compression wrapper scripts
fall back to `gzip` in PATH when no private GNU runtime is packaged.
Verify the actual native `gzip` executable and version before enabling
the package; if absent, add the pkgsrc gzip runtime dependency, not just
a build tool. Verify system tar, GNU diff/patch names and PATH in the
same offline guest. Do not infer a mandatory Git dependency from optional
import modes. Use the existing `cli-only` installed smoke with exact paths:

    sh scripts/smoke-installed.sh "$PREFIX/bin/bk" cli-only \
        "$PREFIX/libexec/bitkeeper" "$PREFIX/share/bitkeeper"

The CLI contrib Emacs integration is an ordinary installed contrib asset,
not evidence of an installed GUI tree. Tk and GUI assets remain a separate
profile; actual native MINIX PLIST is still outstanding.

## Offline system command compatibility check

Before enabling the shared native MINIX pkgsrc recipe, run the preflight
against the **trusted runtime PATH** in the offline guest (do not prepend
the BitKeeper build or installed private executable directory):

    sh scripts/check-pkgsrc-cli-tools.sh

This resolves the actual absolute `diff`, `patch`, `gzip` and `tar`
command paths, records their real first version line and requires GNU
diffutils and GNU patch under the names used by the CLI profile. The
ordinary generated text fixture verifies diff's status and unified
format, applies the patch to an isolated temporary file, exercises the
bare stdin/stdout gzip and gzip -d pair used by the wrappers, and checks
compressed tar creation, exact member listing and extraction. No
BitKeeper executable, user repository, network service or external
archive is used. A missing command or failed operation is a real
failure, not a skipped check. FreeBSD test hosts use the existing
actual 15.2-RELEASE-or-newer gate.

The success output includes the actual host, executable paths and
versions, and `BK_PKGSRC_CLI_TOOLS_OK`. Archive this alongside the
native package origin/version inventory (the script does not identify
pkgsrc package ownership or prove installed BitKeeper behavior). The
separate regression `sh scripts/test-pkgsrc-cli-tools.sh` uses installed
system commands and inert shell fixtures for missing tool, wrong
implementation and false-success rejection. Both were checked on a
Linux host with GNU diffutils 3.10, GNU patch 2.8, gzip 1.13 and GNU tar
1.35 under sh/dash/bash. This is host-only compatibility evidence; the
native MINIX package and offline dependency bootstrap are still pending.

## Local dependency package evidence

After the native offline bootstrap, record the actual selected dependency
paths and package database evidence with:

    sh scripts/check-pkgsrc-dependency-inventory.sh > dependency-inventory.tsv

Use the trusted guest PATH, local package database and pkg-config search
path. This is read-only. The first lines identify the host and pkg_info
version; the following eight-column table records the current CLI
runtime commands, build tools (Perl separately marked provisional), and
the four development modules. For commands it records the actual resolved
path; for libraries it resolves the selected module version and
`pcfiledir` and checks that the corresponding regular metadata file
exists. It checks the libcrypto module minimum (3.0). It uses the official
local [pkg_info](https://man.netbsd.org/pkg_info.1) file-ownership query
and confirms the exact installed package, origin and recorded LICENSE.
The pinned 2026Q4 pkgsrc source records PKGPATH and LICENSE in its
[build-info definitions](https://github.com/NetBSD/pkgsrc/blob/b2f8eccced0d3f2789c4c712c88322c0c80da70d/mk/bsd.pkg.mk).

Missing, ambiguous or stale ownership, an unexpected origin, missing
declared license or missing module metadata produce a nonzero result and
`BK_PKGSRC_DEPENDENCY_INVENTORY_REVIEW_REQUIRED`. An unregistered executable
may be a base-system tool, but this script does not infer that; resolve its
origin separately. A provisional Perl row is not a new unconditional
runtime dependency. A complete report ends in
`BK_PKGSRC_DEPENDENCY_METADATA_COMPLETE`. That marker is NOT a native
BitKeeper build, binary linkage check, PLIST, or completed license review.
Package-declared licenses and compiled-in notices remain separate evidence.

    sh scripts/test-pkgsrc-dependency-inventory.sh

The regression uses a real local pkg-config against isolated literal
metadata and an inert local package-database fixture. The checker ran
under sh, dash and bash: one complete 16-row inventory and fourteen
rejection cases in each shell. The actual Linux development environment
does not supply pkg_info, so the real native dependency inventory remains
unqualified. Do not update the #303 distfile pin from these tests.


## Offline bootstrap toolchain capability

The latest fully qualified i386 release CI #123 (19/19, stable/master
commit `3375d2bb66db34dcae26431893939b9b385214eb`) is the current
installation-image baseline. The previously recorded Clang 3.6 failure
and missing tools are evidence from the earlier native prerequisite run,
not a new test of that image. Repeat against the selected qualified
release image whenever either the guest or the offline toolchain changes.

Before building the package, run on the offline guest with a trusted
system/pkgsrc PATH:

    sh scripts/check-pkgsrc-bootstrap-toolchain.sh

The checker requires actual executable paths named `cc`, `gmake`,
`tclsh` and `pkg-config`, records their versions and checks:
a real native strict C17 compile and link (without executing its generated
program), GNU make evaluation and a normal local recipe, Tcl >=8.6
including the language features used by the build scripts, and pkg-config
version/flag selection from an isolated generated metadata fixture. It
does not install tools, modify package databases or access any network.
There is no C11 fallback and no substitution of BSD make for GNU make.
A missing tool, wrong mode or failed fixture is an explicit failure;
successful output ends in `BK_PKGSRC_BOOTSTRAP_TOOLCHAIN_OK`. On FreeBSD,
the existing 15.2-RELEASE-or-newer actual kernel/userland gate applies.
The command names must resolve to the tools actually selected for the
build, not unrelated host cross-tools.

    sh scripts/test-pkgsrc-bootstrap-toolchain.sh

The regression checks real host tools plus twelve inert rejection cases,
including a real C11 compile refusal, missing executables, unsuccessful
or empty tool outputs, and false-success metadata. GNU cc 14.2.0, GNU
Make 4.4.1, Tcl 8.6.16 and pkg-config 1.8.1 passed locally under sh, dash
and bash. This is only capability evidence. It does not qualify the
other build generators (groff, gperf, bison, flex), actual system
libcrypto/PCRE2/LZ4/zlib linkage, pkgsrc dependency ownership, installed
BitKeeper behavior or the native PLIST. Those remain independent
prerequisites. No MINIX or FreeBSD native run was performed for this
check, and it does not change the #303 distfile pin.


## Exact system library compile/link preflight

After the offline bootstrap, with the trusted native `cc`, `pkg-config`
and selected pkg-config search paths, run:

    sh scripts/check-pkgsrc-system-linkage.sh > system-linkage.tsv

This preflight runs the **actual production `src/mkconf.sh`** in a fresh
temporary working directory, without source-local configuration or
private build state. It uses strict C17 compile/link checks against
the real BitKeeper legacy digest source and OpenSSL 3.x, plus the
production PCRE2, LZ4 and zlib API probes. The exact selected
pkg-config compiler and linker flags for PCRE2, LZ4 and zlib are passed
explicitly, so broken flags cannot silently fall back to another
system library or bundled dependency. For non-FreeBSD hosts the
libcrypto module must satisfy 3.0 <= version < 4 and its exact emitted
configuration must match the selected metadata. On FreeBSD the
existing production choice uses base `-lcrypto` with the OpenSSL 3.x
header/API check, not an assumption of pkgsrc ownership. The actual
FreeBSD 15.2-RELEASE-or-newer kernel/userland gate still applies.

The native compiler is the `cc` selected from the trusted PATH; the
preflight deliberately does not inherit caller CFLAGS or arbitrary
dependency overrides. It does not execute any generated image, invoke
BitKeeper, install packages, fetch resources or evaluate the generated
make configuration. Every required configuration field must appear
exactly once with the expected system origin and flags. Success ends
with `BK_PKGSRC_SYSTEM_LINKAGE_OK` and records the actual host, compiler,
pkg-config path and selected flags. Failure is explicit and produces
no success marker. Archive the result alongside the separate package
origin/version inventory.

    sh scripts/test-pkgsrc-system-linkage.sh

The ordinary regression exercises the actual production compile/link
checks and rejects twelve metadata or compiler/linker failures on
non-FreeBSD hosts (eleven on FreeBSD, where base libcrypto is selected).
A normal local Linux environment lacked liblz4.pc, and the preflight
correctly failed. For the positive host-only reference, an existing
locally extracted Debian liblz4-dev 1.10.0-4 header and the matching
native host liblz4.so.1 runtime were selected with explicitly relocated
fixture metadata; the real libcrypto 3.5.10, PCRE2 10.46 and zlib 1.3.1
were selected normally. The production probes and rejection cases passed
under sh, dash and bash. This qualification is **not** evidence that the
package is installed in pkgsrc or that the native MINIX guest or FreeBSD
has those libraries. Complete native MINIX installation/PLIST and
FreeBSD qualification require the actual selected native libraries,
metadata and the full package build. Keep the #303 distfile pin until
requalified.


## Exact #321 source archive and host CLI staging evidence

A real local Linux x86_64 build used the exact #321 candidate
`1bd40034808ee8563e3f3a92008b3b13de5f6f47`
(tree `983e69692e56d1d36879db6dc3866635912559ac`). The production
`make dist-core` generated `bitkeeper-1bd40034808e-core.tar.gz`
twice, byte-for-byte identical (9,353,082 bytes, SHA-256
`b463105b14137887a7943439590fbe9a2ae07c712aff6459ce09e59288d6f4ca`).
The production source archive verifier confirmed exact revision and
epoch. This is a new measured source snapshot, not a released native
pkgsrc package or a replacement for the #303 pin.

After extracting that actual archive, the following commands succeeded
with the selected offline system development tools and libraries:

    export SOURCE_DATE_EPOCH=$(cat .bk-source-epoch)
    export BK_NONET=YES
    ./configure --with-deps=system --disable-gui --prefix=/usr/local
    make -j2 prepare-install
    make install-prepared DESTDIR="$stage"
    sh scripts/smoke-installed.sh "$stage/usr/local/bin/bk" cli-only \
        "$stage/usr/local/libexec/bitkeeper" "$stage/usr/local/share/bitkeeper"
    sh scripts/test-installed-relocation.sh "$stage" usr/local cli-only system

The actual build produced 405 object files and staged 562 regular files.
The installed ELF64 executable linked to system libcrypto, PCRE2, LZ4,
zlib and libc only, with no Tk. Tcl 8.6.16 interpreter smoke passed and
the installation contained no GUI assets/private Tk runtime. All four
installed source notices (project LICENSE/NOTICE, diffutils COPYING,
patch COPYING) matched their source files byte-for-byte. The existing
relocation test moved the installation twice, verified public and private
executables, two ordinary repository revisions and unchanged root key.
A separate local setup, commit, delta, revision retrieval and consistency
check also passed on the same candidate.

The host used already available native libraries, the previously
extracted Debian LZ4 development header and matching host runtime with
explicit relocated metadata, and the already extracted GNU groff 1.23.0
build tool. No packages were installed on the host. No gperf, bison or
flex executable was available, so this is concrete evidence that the
normal CLI build can proceed without them on this host. It is not proof
of that property on native MINIX or for other recipes or GUI builds.

A staged destination directory is not an assembled or installed .deb.
The local environment lacks the normal dpkg database/debhelper and
cannot qualify a Debian package here. Native MINIX pkgsrc bootstrap,
native dependency ownership, PLIST, complete package build/installation
and FreeBSD 15.2-or-newer qualification remain outstanding. The GUI
default is unchanged and the #303 native pkgsrc distfile pin remains
in place until appropriately qualified.

The general `make test-build` syntax check uses the interpreter declared by each script. Bash is not a BitKeeper runtime dependency. Dedicated Gentoo/Arch recipe tests use Bash; on a host without Bash their syntax is reported as not qualified, and `BK_REQUIRE_BASH_SYNTAX=yes` makes missing Bash a test failure when qualifying that scope.

## Selected installed files and library/header ownership

The ordinary dependency inventory records command and selected `.pc`
metadata owners. It now also rejects libcrypto 4.x (the supported series
is 3.x). After verifying the actual native compiler/linker choices, provide
an additional three-column, tab-separated list with no header:
`name`, absolute installed file path, expected pkgsrc origin. For example,
use the actual selected versioned library and development header paths,
not unverified linker aliases or the illustrative paths below:

```sh
printf 'crypto-library\t%s\tsecurity/openssl\n' /usr/pkg/lib/libcrypto.so.3 > selected-files.tsv
printf 'pcre-header\t%s\tdevel/pcre2\n' /usr/pkg/include/pcre2.h >> selected-files.tsv
sh scripts/check-pkgsrc-dependency-inventory.sh --selected-files selected-files.tsv > dependency-inventory.tsv
```

The script queries local installed ownership with `pkg_info -Fe`, checks
that each reported package is installed and records its declared origin
and license (`pkg_info -Q`). See the [pkg_info manual](https://man.netbsd.org/pkg_info.1).
A missing or mismatched file, unowned file, or leaf symlink is a review
failure, not proof of base-system or target ownership. Use distinct real
files and explicit expected origins. The successful selected-file marker
only covers the supplied inventory; it is not proof of its completeness,
runtime linkage, native package installation or PLIST. The fixture uses
inert files and a modeled local package database; no native MINIX pkgsrc
qualification or new source pin is implied.

## Match the selected library files to ELF identities

On a native ELF host, use the actual linker-selected, regular (not
symlink) library files and the real CLI ELF executable. The three
columns are the direct DT_NEEDED name, absolute installed file path
and expected pkgsrc origin. The exact four system providers are
libcrypto (SONAME libcrypto.so.3), PCRE2-8, LZ4 and zlib. Use the
actual versioned SONAMEs for the latter three.

```sh
sh scripts/check-pkgsrc-elf-map.sh "$(command -v readelf)" \
    /usr/pkg/libexec/bitkeeper/bk selected-libraries.tsv > qualified-libraries.tsv
sh scripts/check-pkgsrc-dependency-inventory.sh \
    --selected-files qualified-libraries.tsv > dependency-inventory.tsv
```

The first command requires an ELF interpreter and one direct dependency
per provider; rejects direct SSL or retired TomCrypt/TomMath dependencies,
ambiguous versions, incompatible ELF class/data encoding/machine,
missing or wrong SONAMEs, malformed maps and failed metadata readers.
It never executes or loads the inspected files. Its success marker is
`BK_PKGSRC_ELF_IDENTITIES_COMPLETE`; the output is a validated map for
the separate local package ownership inventory. Other direct dependencies
(e.g. libc) are not qualified by this check. Neither matching SONAMEs
nor pkg_info ownership proves runtime search-path resolution, transitive
dependencies, the complete PLIST, or native installation. Verify the
actual linker choices independently before supplying the map.

`sh scripts/test-pkgsrc-elf-map.sh` exercises real harmless ELF fixtures
and failing reader/architecture cases on an ELF host with a native C
compiler and readelf. The prior #321 Linux staged executable also
passed against the four local versioned library files. This is
host-only static evidence, **not** native MINIX/pkgsrc qualification
or a change to the #303 distfile pin.

## Compare the native staging tree with the expanded pkgsrc PLIST

After the actual CLI package build, use the staged absolute PREFIX
and an independently produced expanded pkgsrc PLIST:

    sh scripts/check-pkgsrc-stage-plist.sh "$DESTDIR$PREFIX" expanded-PLIST

This read-only audit compares every regular file and symlink leaf with
the supplied relative path inventory. It also compares every directory
with the parents inferred from the PLIST and explicit `@pkgdir` entries;
missing or undeclared empty directories are errors. It requires the public
and private bk paths and the four ordinary installed notices. It ignores
empty lines and `@comment`, and accepts only already expanded paths and
`@pkgdir`; unresolved conditional variables, shell commands, other
directives and unsupported filename characters fail explicitly. Use the
actual expanded packing list, not a Linux-derived generated list.
The audit reports counts and `BK_PKGSRC_STAGE_PLIST_MATCH` only after
all matches. It never follows symlinks, executes package hooks, extracts
a package or installs it. It does not validate file contents, permission
bits, symlink destinations, package metadata, runtime dependencies or
native functionality; use the other independent release gates for those.

The ordinary build suite now runs the inert fixture regressions via
`sh scripts/test-pkgsrc-stage-plist.sh`. A separate host-only census
of the prior #321 Linux CLI staging also matched all 577 regular
file/symlink entries; omitting the public bk entry failed. This checks the
inventory mechanism, not the completeness of a native MINIX PLIST.
The #303 distfile pin stays unchanged until native qualification.
