# Dependency license audit

The migration removes standalone LibTomCrypt and LibTomMath archives from the current lock. Keep the separate LibTomMath notice in the Tcl distribution. The older tables below refer to their recorded snapshots.

The entries below are chronological evidence, not a current release approval.
See the [stable snapshot review](#stable-snapshot-review-doc-04) at the end for
current scope, historical MSYS removal and the remaining distribution gates.

Scope: vendor/sources.lock at f3e8c6bb9060a6ad09b8dbb429348c07bfab3943 (blob 50129f487ec0c2c8f3afda4fe71d821aed334e9e).
The following records primary license files read from version-specific upstream repository refs, not a file-level audit of the release archives.

| Component | Version | Main license | Upstream evidence |
| --- | --- | --- | --- |
| libtommath | 1.3.0 | Unlicense | [LICENSE](https://github.com/libtom/libtommath/blob/v1.3.0/LICENSE) |
| libtomcrypt | 1.18.2 | Public domain dedication OR WTFPL-2.0 | [LICENSE](https://github.com/libtom/libtomcrypt/blob/v1.18.2/LICENSE) |
| lz4 | 1.11.1 | BSD-2-Clause (lib/); GPL-2.0-or-later elsewhere unless otherwise stated | [LICENSE](https://github.com/lz4/lz4/blob/v1.11.1/LICENSE), [lib/LICENSE](https://github.com/lz4/lz4/blob/v1.11.1/lib/LICENSE) |
| zlib | 1.4 | Zlib | [LICENSE](https://github.com/madler/zlib/blob/v1.4/LICENSE) |
| tcl | 9.1.0 | TCL | [license.terms](https://github.com/tcltk/tcl/blob/core-9-1-0/license.terms) |
| tk | 9.1.0 | TCL | [license.terms](https://github.com/tcltk/tk/blob/core-9-1-0/license.terms) |
| pcre2 | 10.49 | BSD-3-Clause WITH PCRE2-exception; JIT BSD-2-Clause; testdata public domain | [LICENCE.md](https://github.com/PCRE2Project/pcre2/blob/pcre2-10.49/LICENCE.md) |

LZ4 binary redistribution requires the library copyright and license notice. Tcl and Tk require retention of existing copyright notices and verbatim license terms; individual files may differ. zlib requires retention of its notice in source distributions and marking altered source versions. Preserve upstream notices rather than replacing them with this summary. The full source archives can contain components under different terms from the linked libraries.

## Closing audit checklist

- [x] Identify all seven main upstream licenses at pinned version refs.
- [x] Verify PCRE2 10.49 primary license and JIT terms at the pinned upstream tag.
- [ ] Compare PCRE2 release archive notices, including deps/sljit/LICENSE, with upstream evidence.
- [ ] Compare all seven SHA-256-verified release archives with upstream license evidence; inventory file-level exceptions and installed notices.
- [ ] Audit tracked third-party source, GNU diffutils/patch, WinCtl and 61 historical MSYS binaries; establish corresponding-source availability.
- [ ] Complete Debian DEP-5 and packaging metadata; see packaging/README.md and doc/build-portability.md.
- [ ] Map acceptance requirements to CI jobs/steps and close uncovered cases.
- [ ] Extend POSIX shell/GNU make audit beyond filename-based scan.
- [ ] Final validation and review PR without merge.

Baseline CI at f3e8c6bb9060a6ad09b8dbb429348c07bfab3943: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815833), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815863), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815812), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815773), [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815786): all successful. These results do not certify licensing compliance.

## Private dependency notice collection review

Reviewed scripts/build-deps.sh at 1bf6a74561d7e1d3084842143895001eaffac1b9, lines 155–169. It copies existing LICENSE, LICENSE.md, LICENSE.txt, LICENCE, COPYING, README, license.terms, lib/LICENSE and zlib.h into the component-specific licenses directory (slash replaced with underscore). This covers the six identified primary upstream notice paths, including LZ4's distinct library notice. However, the loop silently skips missing files and writes the completion/toolchain stamps without requiring any license file. A successful build therefore does not prove that the required notices exist. The list also does not establish coverage of nested third-party notices. scripts/install.sh lines 9–12 and 89–91 separately require and install project LICENSE and NOTICE; this is not evidence of private notice completeness. scripts/package-deb.sh lines 34–40 now preserves existing Debian copyright metadata and rejects empty metadata, but still generates provisional text if none exists.

- [x] Audit private dependency notice collection and identify missing mandatory-notice validation.
- [x] Require nonempty primary notices and test missing notices and propagation through both synthetic installation layouts (evidence below).

CI at 1bf6a74561d7e1d3084842143895001eaffac1b9: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549940), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549853), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549909), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549912), [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549885): all successful.

Next: add a negative test for missing/empty mandatory notices and verify installed notice propagation; inspect nested SLJIT and Tcl/Tk notices. This inventory is not a complete DEP-5 or a release approval.

## Mandatory notice validation and PCRE2 evidence

At a60c165d5bc6f9cddc976d06fa0a47ca0d551910, scripts/build-deps.sh requires nonempty primary notices for all seven components before writing completion stamps and removes stale component notice copies before collecting current notices. PCRE2 10.49 uses LICENCE.md, not LICENCE; its pinned upstream file explicitly identifies BSD-3-Clause WITH PCRE2-exception, JIT BSD-2-Clause and public-domain testdata, and refers to a separate deps/sljit/LICENSE. The earlier e250122 build failed on the wrong filename; a60c165 corrected it. Successful bundled build jobs demonstrate the required primary paths exist in the extracted archives, not that every nested notice is collected.

- [x] Implement mandatory nonempty primary notice checks for all seven components.
- [x] Add negative tests and verify synthetic installation notice propagation.
- [ ] Verify actual packaged notice propagation and nested licenses.

CI at a60c165d5bc6f9cddc976d06fa0a47ca0d551910: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49254861562), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49254861585), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49254861581), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49254861542), [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49254861573): all successful.

## Regression evidence: mandatory notices and installation layouts

At f26dbc160eca17abd63727e45bf33e59166413c1, scripts/test-dependency-licenses.sh exercises the actual build-deps.sh with stubbed acquisition/compiler for LibTomMath: missing and empty LICENSE are rejected, valid content is copied, and completion/toolchain stamps are invalidated on subsequent failure. scripts/test-build.sh invokes this test and compares synthetic Tcl and library notices byte-for-byte after install.sh in both compatibility layouts. The [bundled Debian job](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49293706637/job/151667465457) logs both private-yes and private-no installs, Dependency license validation: OK and Offline build infrastructure tests passed. This does not establish completeness of actual release archive notices.

CI: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49293706637), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49293706567), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49293706541), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49293706573), [legacy](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49293706601): all successful.

Next: inspect actual archive nested notices (PCRE2 SLJIT first), then verify packaged notice contents and complete DEP-5. The direct upstream PCRE2 tag lookup of deps/sljit/LICENSE previously returned 404; use the pinned release archive or resolve its submodule revision instead.

## Combined nested notice audit

Recursive upstream trees at the seven pinned refs were inspected for named license/copying/notice files. Additional notices read at those refs:

- PCRE2: [SLJIT BSD-2-Clause](https://github.com/zherczeg/sljit/blob/de0259c7aaf36aa40cba8014f3fad3edde9307f9/LICENSE), pinned by the PCRE2 gitlink; cmake/COPYING-CMAKE-SCRIPTS (BSD-3-Clause terms).
- LZ4: contrib/djgpp/LICENSE (BSD-2-Clause); examples/COPYING, programs/COPYING, tests/data/COPYING (GPL-2.0-or-later).
- zlib: contrib/dotzlib/LICENSE_1_0.txt (BSL-1.0), contrib/minizip/LICENSE.Info-Zip (Info-ZIP).
- Tcl: compat/zlib/LICENSE (Zlib), compat/zlib/contrib/dotzlib/LICENSE_1_0.txt (BSL-1.0), compat/zlib/contrib/minizip/LICENSE.Info-Zip (Info-ZIP), libtommath/LICENSE (Unlicense), tests/unicodeTestVectors/license.txt (Unicode-3.0), tests/zipfiles/LICENSE-libzip (BSD-3-Clause), utf8proc/LICENSE.md (MIT and Unicode data terms).
- Tk: unix/bidi/LICENSE_SHEENBIDI (Apache-2.0).

The build now requires these named notices in the extracted archives and compares each copied notice byte-for-byte before writing completion stamps. Archive differences must be investigated, not silently ignored. This is not a file-header audit or proof of corresponding source for MSYS. DEP-5 and MSYS remain open. Previous SLJIT validation: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49303696150) at 7d4721303bc32a4c419611ac169f88da0dfcaf14, successful.

## Verified archive checks and revised Windows scope

At 1b2ccb3c94299029b01aec6c6f5fd016cd2b71c4, all five workflows passed: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49309646778), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49309646696), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49309646899), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49309646641), [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49309646703). The mandatory 24 named notice paths are validated in bundled builds; this is not a full file-level copyright audit.

Tracked source evidence: src/gnu/diffutils/diff.c grants GPL-2.0-or-later (FSF); src/gnu/patch/patch.c grants GPL-2.0-or-later (Larry Wall and FSF); src/win32/pub/winctl/LICENSE grants GPL-2.0-or-later (David J. Biesack, 1999). Both GNU directories retain COPYING. These findings do not establish every file's terms. Complete remaining non-MSYS source inventory and DEP-5 before release approval.

Historical MSYS is now a removal target, not a cleared license inventory. src/win32/Makefile explicitly copies MSYS into ../gnu and the installed BINDIR/gnu, and invokes legacy bk here/get population for MSYS and WIN32_DLL. The tree also contains bkscc.dll, BkShellX.dll and BkShellX64.dll outside MSYS; audit these separately. No binary removal until replacements are verified.

- [ ] W01: trace MSYS build, test and runtime consumers, including scripts and Windows installer.
- [ ] W02: measure direct/transitive dependency inventory; eliminate unused components and duplication without changing repository compatibility.
- [ ] W03: replace required internal shell operations with portable Tcl/C; preserve GNU make and Unix POSIX shell support.
- [ ] W04: modernize Win32 platform layer and remove legacy remote population dependencies.
- [ ] W05: native AMD64 build using standalone LLVM-MinGW or GCC/MinGW-w64, without mandatory MSYS2; Tcl >=8.6 including 9.x, Tk GUI only.
- [ ] W06: Linux-to-Windows cross build.
- [ ] W07: clean Windows CMD/PowerShell CLI and GUI regression tests, inspect imported DLLs; no mandatory MSYS/Cygwin/WSL runtime.
- [ ] W08: remove historical binaries after verified replacements; audit other tracked Windows DLLs.
- [ ] W09: native installer, then ARM64 support and final cross-platform validation.

Next: finish non-MSYS file-level license inventory and DEP-5; do not spend time reconstructing MSYS source if removal is feasible. Preserve all existing acceptance requirements. No new mandatory Python, Perl, Bash, CMake or Ninja for BitKeeper's own build; document upstream exceptions.

## Tracked GNU notice installation

Install scripts now require nonempty tracked GNU diffutils and patch COPYING files before staging, and preserve them separately under the documentation directory. Offline tests compare both installation layouts byte-for-byte and reject missing/empty GNU notices before staging. CI pending; this is notice preservation, not complete DEP-5 or file-level clearance.

## W01/W02 initial Windows build findings

At a709691872f6ce81593ef8bc875b5f74a228d1b2, all five workflows passed, including [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49357987387) and [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49357987518). These validate the GNU notice change, not Windows.

Windows build entry src/win32/Makefile invokes svcmgr, MSYS staging, WIN32_DLL population, WinCtl and Blat. msysver.sh relies on a preinstalled bk, historical ChangeSet metadata, POSIX utilities and /r/build or /c/build cache; the install target stages MSYS again. Blat Makefile overrides CC with g++, links ws2_32 and uses cp/rm. WinCtl Makefile has inconsistent WinCtl/Winctl.exe targets. These are build blockers for a standalone native toolchain. The current change replaces six literal recursive make invocations with GNU MAKE, preserving flags and jobserver and quoting recursive installation arguments. No historical binaries removed. Windows execution remains unverified. Next: trace runtime shell callers and replace legacy population with a verified local staging path; review Blat/WinCtl necessity before porting them. Non-MSYS file-level license inventory and DEP-5 remain open.


## W01/W02: command generators and legacy mail helper

Verified HEAD b37d1aaa1c05aef39b6c61a68d4e67d2a9fe7b5a: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49474331542), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49474331529), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49474331504), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49474331621), [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49474331510) all passed. src/cmd.tcl no longer invokes cmp. src/kw2val.tcl always emitted a linear lookup table with size_t, but still probed gperf; remove that unused subprocess and test with empty PATH via src/t/t.tcl-migration. Before/after for these two generators: mandatory external cmp 1 -> 0; unused kw2val gperf probe 1 -> 0; optional cmd.tcl gperf generation remains. No claim about total runtime dependencies or Windows validation.

Blat audit: src/win32/pub/blat/Makefile builds blat.cpp, blatcgi.cpp and GENSOCK/gensock.cpp with g++ and ws2_32; its Apache-2.0 header covers the Makefile, not the third-party source. Source headers identify legacy CGI contributions and GENSOCK revisions, but the inspected headers do not establish redistribution terms. README, COPYING and LICENSE at the Blat directory root returned 404 at this HEAD. Do not assign a license or remove Blat before checking actual mail callers and replacement behavior. packaging/debian/copyright is not present at this HEAD; full DEP-5 and remaining non-MSYS file-level inventory are still open. Full repository tree enumeration at the branch SHA is not provided by the available connector (code search indexes the default branch); exact-path reads are used for evidence. 

Windows target: standalone LLVM-MinGW preferred, GCC/MinGW-w64 alternative, GNU make + Tcl >=8.6 including 9.x, no mandatory MSYS2/Cygwin/WSL/POSIX shell for native build or installed runtime; Tk only for GUI. Keep system/private variants and record upstream build-tool exceptions. Test native CMD and PowerShell, clean build and runtime environment, DLL imports and AMD64 before ARM64. Do not redistribute historical MSYS binaries as approved. No deletion until replacements verified.

Next: trace Blat and other runtime shell calls, audit remaining source notices, then remove another demonstrated unnecessary dependency. CI for this change pending.


## W01/W03: Windows mail adapter and Blat license correction

Verified HEAD 1616ef154e9ee806af8f1686d99629fe3a92a5e2: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49483537922), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49483537863), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49483537856), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49483537973), [legacy](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49483537895) all successful. The unused kw2val gperf probe is verified removed.

Blat has a tracked license at src/win32/pub/blat/Readme.txt:333–356 (case-sensitive path). It describes a public-domain dedication but also restricts unsolicited commercial email, specifies a monetary condition and acknowledges third-party copyrights. Do not classify it as unconditional public domain, Apache-2.0 or a cleared redistributable component. src/port/mail.c confirms actual Windows SMTP fallback order: bk_mail.bat, mapisend.exe, blat.exe; src/mail.c also supports a BitKeeper mail proxy. Blat is therefore not a core CLI dependency, but removing it would affect existing local SMTP configurations. Keep its source and legacy installation until replacement is verified.

This change adds optional native bk_mail.exe before the existing batch adapter, with the same actual argument order (subject, comma-separated recipients, message file); fixes the reversed order in bkmsg.doc; adds an isolated no-network fixture to t.win32 with success and failure cases. Windows-specific tests remain unverified until a Windows runner executes them; Linux/FreeBSD CI does not validate this branch of C code. No historical binary removal, no claimed licensing clearance. Next: execute the native adapter test on Windows; inventory remaining Windows build/runtime shell calls and other bundled source notices.


## W04: VCS-independent Windows integration staging

Verified HEAD 24132b8c032d1322b97d6b3014d242703edafc56: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49490364108), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49490364117), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49490364138), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49490367442), [legacy](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49490364096) all successful. Native Windows mail adapter still lacks Windows execution evidence.

Build input must be a complete source tree independent of Git, BitKeeper or a release archive. VCS metadata and source export may be optional release/development operations, never prerequisites for compiling a populated tree. Confirmed five local Windows integration files at this HEAD: dll/scc/lib/bkscc.dll, dll/shellx/bin/shellx, dll/shellx/bin/bkshellx_cmd.sh, dll/shellx/lib/BkShellX.dll and dll/shellx/lib/BkShellX64.dll under src/win32. Replace automatic WIN32_DLL population and bk gfiles icon discovery with src/win32/stage-dll.tcl; no VCS/network calls for this target. It validates nonempty inputs and icons before copying, using Tcl file operations. Local fixture test with Tcl 8.6.16 and empty PATH passed binary copying, spaces in paths, missing/empty DLL and missing icon rejection before destination creation; scripts/test-build.sh now includes equivalent checks. This is staging validation, not Windows execution or binary license/provenance approval. MSYS staging still calls msysver.sh and historical bk commands; other Windows installer steps remain.

Next: replace MSYS staging's VCS-dependent enumeration without approving or removing historical binaries; then native runtime/build replacement and actual Windows testing. Non-MSYS file-level license audit and DEP-5 remain open.


## W01: automated source inventory (parallel native migration)

Verified 7323f29eabcaab8f21c0dbfdb1c24c4abc0c5b4d: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49499191525), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49499191526), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49499191538), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49499191624), [legacy](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49499191589) all successful.

The connector cannot enumerate the complete tree at a pinned branch SHA. Instead scripts/audit-windows.tcl reads the actual source tree, including hidden files, skipping VCS metadata (.git, .bk, SCCS) and never following symlinks. It emits TSV rows for EXE/DLL files with byte sizes and CRC32 (not a cryptographic digest), optional SHA-256 via a sha256sum-compatible provider in CI, notice candidates and heuristic references to Windows shell environments, selected VCS commands and external execution. Text scan skips files with NUL in their first 8192 bytes and limits excerpts to 320 characters; UTF-16 and indirect/dynamic calls require further inspection. Matches are candidates, not a complete dependency graph or license conclusions. No VCS, network or external commands required for the basic scanner. Local Tcl 8.6.16 fixture run passed empty PATH, binary CRC32, external SHA-256 comparison, paths containing spaces, hidden entries, notice/reference detection, symlink and VCS directory exclusion. CI fixture is in scripts/test-windows-inventory.sh.

.github/workflows/windows-inventory.yml runs only on build/deps, in addition to the five existing workflows, and uploads windows-source-inventory (TSV and exact source SHA). CI and actual counts are pending. Historical MSYS stays reference-only and is not approved for redistribution; no binaries removed. Instead of spending effort modernizing the old MSYS build, develop the standalone native toolchain in parallel, retaining the old path until verified replacements exist. Next: read the actual inventory artifact, classify build/test/runtime references and create a native compiler/toolchain probe without VCS or POSIX shell dependence. Full non-MSYS file-level license audit and DEP-5 remain open.

## Windows distribution notice propagation

The Windows CLI and GUI previews now carry all named static-dependency notices collected by the existing verified source build, the exact source manifest/toolchain key, project LICENSE/NOTICE and tracked GNU COPYING texts. The GUI adds the ten named Tcl/Tk primary/nested archive notices already identified in the combined audit. The SHA-256 ledger and mandatory path validation are checked in downloaded artifacts, with a negative missing/modified LZ4 notice fixture in the relocated GUI. Pending CI confirmation. This is a notice propagation gate, not a file-level copyright audit, proof of corresponding source for other legacy binaries, or authorization to redistribute the Microsoft VC runtime. Historical MSYS remains a removal target; DEP-5 distribution review remains separate.

## Tcl external LibTomMath source build

At Tcl core-9-1-0, libtommath/tommath_private.h and tommath.h explicitly carry SPDX-License-Identifier: Unlicense; libtommath/LICENSE permits source and binary modification and redistribution. Tcl generic/tclTomMathDecls.h carries Kevin B. Kenny's copyright and refers to Tcl license.terms. Those terms apply to Tcl integration files unless explicitly disclaimed and require preservation of notices and verbatim terms. Use the upstream external build mode, exact archived source and export definitions; no source or license modifications. Preserve both license texts already distributed with the GUI. LLVM-MinGW UCRT compiler/runtime redistribution and any static runtime notices require separate release review; this is not blanket licensing clearance. See doc/build-portability.md W07c-03a-01 for build evidence and pending CI.

## Local Clang IEEE 754 compatibility patch

vendor/patches/tcl-libtommath-clang-ieee754.patch applies a narrowly scoped preprocessor guard to Tcl's bundled LibTomMath bn_mp_set_double.c (SPDX Unlicense). Existing algorithm, public API and exports are unchanged. The patch identifies the modification, retains the original license and is tracked in this repository; its SHA-256 is checked with the archive and DLL provenance. Preserve Tcl license.terms and LibTomMath LICENSE in distribution as before. No new copyleft or relicensing obligation is identified from this patch. Compiler runtime licensing review remains open.

## Tcl bundled zlib native linker compatibility

The Windows Tcl build removes the single historical explicit image-base option from the freshly verified upstream zlib win32/Makefile.msc, marking that build-only alteration in the extracted file. This addresses ARM64 LNK1355 and avoids the AMD64 low-base warning; the modern linker chooses its default base and the resulting DLL must retain ASLR and relocations. No zlib C source, API, exports or license terms are altered. Original copyright and zlib notices are retained in the source and staged distribution. See doc/build-portability.md W07c-03a-03. Native CI verification pending.

## Windows GUI redistributable prerequisite inventory

The GUI distribution carries a direct/delay PE import ledger identifying the separate Microsoft Visual C++ v14 prerequisite. No Microsoft DLL or redistributable installer is added to the archive. The existing official Microsoft prerequisite links and first-install gate remain in doc/windows-native-preview.md. This records deployment requirements, not Microsoft redistribution permission or a complete license clearance. Source-built Tcl/Tk, zlib and LibTomMath notices remain unchanged; static compiler runtime licensing review is open.


## Stable snapshot review (DOC-04)

Reviewed stable commit `74f05bd83ff89b6ccce2108f8ba225bad934917a` (2026-12-19 review).
The pinned `vendor/sources.lock` blob is still `50129f487ec0c2c8f3afda4fe71d821aed334e9e`.
The seven primary license files linked in the opening table were re-read at
those version-specific upstream refs; the table still matches that evidence.
The previously inconsistent abbreviated license names in vendor/README.md have
been corrected. No license grant, copyright attribution, patches, or source
manifest has been changed. Upstream Git license files are not proof that all
files in the pinned archives have been audited.

### Historical MSYS and remaining Windows binaries

The complete Git tree at the stable commit was enumerated (2,090 file entries,
100 directories; not truncated). No tracked `.../msys/...` path or MSYS EXE/DLL
from the retired runtime remains in this snapshot. Only the historical MSYS
notes remain by name. This supersedes historical descriptions of the 61 MSYS
binaries for the current snapshot; it does not clear historical releases or
copies outside this tree. The stable Windows Makefile and native preview
instructions no longer stage the bundled MSYS runtime.

The following tracked files with `.exe` or `.dll` extensions remain. They
are not established as redistributable merely because they are present in Git:

| Tracked file | Bytes | Review status |
| --- | ---: | --- |
| `src/win32/dll/scc/lib/bkscc.dll` | 73728 | Source/provenance and artifact inclusion unresolved |
| `src/win32/dll/shellx/lib/BkShellX.dll` | 452608 | Source/provenance and artifact inclusion unresolved |
| `src/win32/dll/shellx/lib/BkShellX64.dll` | 509952 | Source/provenance and artifact inclusion unresolved |
| `src/win32/dll/shellx/src/zip.exe` | 135168 | Identify exact origin, version, source and terms |

This is an extension-based tracked-file inventory, not a binary format scan
or a list of binaries delivered by CI. Review extensionless files and actual
artifact inventories separately. `scripts/dist.sh core` exports the committed
tree, so exclusions or corresponding-source obligations must be resolved even
for a source release; copying less into the binary installer is not enough.
Do not reintroduce the old MSYS runtime or certify these remaining binaries
without review.

### Release evidence still required

| Scope | Existing evidence | Outstanding review |
| --- | --- | --- |
| Project files | Root LICENSE/NOTICE; Apache-2.0 project headers | File-level attribution and exceptions (including imported code; do not assume one license across the tree) |
| GNU diffutils and patch | GPL-2.0-or-later in inspected entry-point headers; separate COPYING files | Complete file-level inventory and corresponding build/source evidence |
| WinCtl | `src/win32/pub/winctl/LICENSE` (GPL-2.0-or-later) | Check file exceptions and delivery scope |
| Blat | `src/win32/pub/blat/Readme.txt` with additional conditions and third-party acknowledgments | Resolve redistribution conditions and actual delivered files; do not label it unconditional public domain |
| Seven pinned archives | Primary/named nested notice validation and previous fixture/CI evidence | Inspect exact SHA-256-verified release archives and packaged notices; check exceptions and source distribution obligations |
| Windows toolchain/runtime | Native preview notice manifest and separate Microsoft redistributable prerequisite | Review compiler/runtime terms and actual static/dynamic imports; no Microsoft runtime redistribution assumed |
| Debian and FreeBSD | Reference recipes and generated local package metadata | Complete copyright/maintainer/release metadata, distribution policy review and installation tests |

The current `scripts/build-deps.sh` validates named primary/nested notice
paths before its completion stamps and compares copied notices. The Unix
install script checks and preserves project LICENSE/NOTICE and tracked GNU
COPYING texts. Native Windows notice code records required paths and hashes.
These checks validate presence/propagation, not completeness. The original
file-level audit and distribution checks remain open.

### Debian DEP-5 worklist (not an installable copyright file)

Use the official [machine-readable copyright format 1.0](https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/).
At the reviewed revision, `packaging/debian/copyright` and the release
changelog are absent and `debian/control` has a placeholder maintainer.
The local package script's generated copyright fallback is provisional;
it must not be used as evidence of distribution readiness.

1. Enumerate files of the exact source archive to be uploaded, including
   tracked third-party code and binaries. Review actual headers, license and
   notice files, and patch provenance; inventory any different terms separately
   (including MPL-covered files if identified, not presumed).
2. Record matching paths, actual holders/years, license terms and evidence
   location. Group only files with the same verified terms. Record any
   exclusions, corresponding source and provenance decisions.
3. Prepare the real `packaging/debian/copyright` with reviewed Files,
   Copyright and License stanzas and required license texts or appropriate
   policy-compliant references; validate coverage of the exact source tree.
4. Replace placeholder maintainer and add approved release changelog, run
   lintian on source/binary packages, inspect installed notices and record
   clean-platform installation/upgrade/removal results.
5. Approve metadata and exact source/binary content before enabling OBS or
   other public distribution. A successful build, a passing notice fixture,
   or this documentary review is not sufficient release approval.
