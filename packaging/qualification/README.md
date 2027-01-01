# Native Linux package qualification evidence

[Česky](README.cs.md)

Snapshot checked on 2026-12-29. The links below point to completed native
package jobs on **different development snapshots**, not to a complete
qualification of a single current release candidate. Each cell records the
exact tested checkout (short SHA; full SHA below). As of this check, master
and stable remain `31a94a6108ddc2aa95f56c71899ccbfd50a50d92`; the latest
stacked draft is [#330](https://github.com/lukascernohorsky/bitkeeper/pull/330).
No release promotion follows from this historical record.

| Platform | CLI without Tk | Default GUI |
|---|---|---|
| Debian 13 | [52589800936/162728047632](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52589800936/job/162728047632) `67d802dc50aa` | [52525671676/162506042062](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52525671676/job/162506042062) `7174d0d41e53` |
| Ubuntu 24.04 | [52589800936/162728046943](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52589800936/job/162728046943) `67d802dc50aa` | [52525671676/162506041875](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52525671676/job/162506041875) `7174d0d41e53` |
| Ubuntu 26.04 | [52589800936/162728047544](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52589800936/job/162728047544) `67d802dc50aa` | [52525671676/162506041466](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52525671676/job/162506041466) `7174d0d41e53` |
| Fedora 44 | [52402091150/162092835451](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52402091150/job/162092835451) `a4e0a7a31850` | [52534120406/162534849416](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406/job/162534849416) `ea100b44d904` |
| AlmaLinux 10 | [52435421860/162205170989](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52435421860/job/162205170989) `bdc1484b00b4` | [52534120406/162534849633](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406/job/162534849633) `ea100b44d904` |
| openSUSE Leap 16.0 | [52427145051/162177357958](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52427145051/job/162177357958) `a777ce70b348` | [52534120406/162534849759](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406/job/162534849759) `ea100b44d904` |
| openSUSE Tumbleweed | [52443598791/162232394422](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52443598791/job/162232394422) `8b9ca61a19a7` | [52534120406/162534849793](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406/job/162534849793) `ea100b44d904` |
| Arch Linux | [52451438744/162258256996](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52451438744/job/162258256996) `da30ef207c0a` | [52544353745/162570063006](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52544353745/job/162570063006) `61c99fbe29b0` |
| Gentoo | [52410502292/162121086583](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52410502292/job/162121086583) `cc6bb1d26b02` | [52556858259/162613483285](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52556858259/job/162613483285) `2e4f479ae36d` |

There are nine successful CLI lanes and nine successful GUI lanes.
The native jobs cover source/package creation, staged and installed
runtime selection, a local repository round trip, and removal. The GUI
jobs additionally exercise native Tk Diff and Check In in isolated test
displays. They are testing artifacts, not signed distribution releases.
The rolling Tumbleweed CLI result is for VERSION_ID=20261227, not every
future rolling snapshot; Arch and Gentoo evidence likewise belongs to
the environment actually used.

Debian 13, Ubuntu 24.04 and Ubuntu 26.04 passed together in run 52589800936 (3/3), on checkout `67d802dc50aa171c4fd680af1d98ee8fade4e6d5` with the same tree `41006d1255b4ff4cc7694e9517241b365b892e39` as #330 (`13186fc2043b3041cb3d5ca00975186eef57f67f`). Logs confirm the native release and system Tcl versions 8.6.16, 8.6.14 and 8.6.17 respectively; all three actual CLI package-without-Tk, local repository and uninstall tests passed. This is not a new GUI run or complete CI.

## Gaps

- Alpine 3.23 CLI: [run 52418770570](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52418770570) stopped before native build when the image registry rate-limited the pull. The GUI recipe and local checks are prepared by #328, but its native job has not run. Neither Alpine profile is qualified.
- Native FreeBSD requires at least 15.2-RELEASE. Local metadata and host-mode tests are not a native FreeBSD result.
- Native MINIX/pkgsrc package installation remains pending the actual toolchain/bootstrap prerequisites.
- Windows, macOS, signing, production publication and the complete legacy regression matrix are outside this Linux-package table.

For release gating use the exact current checkout and the reviewed
[workflow matrix](workflow-matrix.tsv) and [workflow source hashes](workflow-source.tsv).
Do not file the earlier passing jobs as evidence for a newer commit. A
green package lane is not the complete release gate.

## Exact tested revisions

| CI run | Full checkout SHA |
|---|---|
| [52589800936](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52589800936) | `67d802dc50aa171c4fd680af1d98ee8fade4e6d5` |
| [52513640532](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52513640532) | `2cea8a35989fbf836f1c0a52690d8a449a23d208` |
| [52402091150](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52402091150) | `a4e0a7a318503949b4a129d57cd460b3d4a6e3e8` |
| [52410502292](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52410502292) | `cc6bb1d26b024523a717e746386e4ae8ea3ba103` |
| [52427145051](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52427145051) | `a777ce70b348a288d1a5433d15b5478176967a1e` |
| [52435421860](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52435421860) | `bdc1484b00b44084ba6e0e5da3f01ff9ee248f1c` |
| [52443598791](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52443598791) | `8b9ca61a19a7ed3f30415d5891ca957c13dde305` |
| [52451438744](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52451438744) | `da30ef207c0a33bf86d3cb5da94b28fffb1f099b` |
| [52525671676](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52525671676) | `7174d0d41e531b65e579263894d5206a543e8c18` |
| [52534120406](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406) | `ea100b44d9041a5bedf4e46f59122a3e569781a8` |
| [52544353745](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52544353745) | `61c99fbe29b0a9935a06b54e63d62ade28fc7473` |
| [52556858259](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52556858259) | `2e4f479ae36d070481570aaa13c8c40c15f14432` |


## Current Debian CLI follow-up (2026-12-30)

[Run 52696441759](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52696441759)
tested proof checkout `d575747d0d88e26eb1283c09544a6aaa28f6c3c2`,
tree `ca552d62e923c6f1fba105d8eac27436e23b2032`, identical to #337.
Debian 13 [job 163085283102](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52696441759/job/163085283102)
passed actual CLI package build, install, local repository and uninstall.
Ubuntu 24.04 and 26.04 stopped during container initialization because
the registry reported a data limit; no native build ran on those lanes.
No retry of those image pulls is implied. The new reviewed workflow
matrix records a separately required Ubuntu 24.04 host-runner lane
(`ubuntu24-host`, default). Its package
qualification is distinct from the strict Tk-free container environment;
Debian 13 and Ubuntu 26.04 container requirements remain. Do not copy
historical PASS records into the new candidate evidence ledger.

[Run 52704070181](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52704070181),
[job 163110158616](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52704070181/job/163110158616),
then passed the native Ubuntu 24.04 host lane (1/1 executed jobs; the
container lane was skipped). Checkout
`95fa489e4bb33b5163c357a08cc2ef4ca692db66` and tree
`7cc16b62dad98edc99140c6057c0fe305b5a13f8` match the code of #338
(`1993f33c82753562c0cf66bdd03580e578d85e37` before this documentation update).
The actual .deb, debug-symbol .ddeb, .changes and .buildinfo were built;
prepublication CLI package checks, dpkg installation, Tcl and local
repository round trip, and uninstall passed. No mandatory or recommended Tk
package dependency, private GUI payload or direct Tk ELF dependency was
present. This is not a claim that the host itself had no Tk.
[Retained artifact](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52704070181/artifacts/18221756831)
(4,612,813 bytes; GitHub-reported archive SHA-256
`bad58d29b3929ed1c4bd43b0c22265da27be8736d36067f3f804693d32104691`).
The archive digest is reported by GitHub, not independently rehashed here.
Ubuntu 26.04 still lacks a native result for the new packaging changes;
the historical #330 result is distinct. No complete release qualification
or stable promotion is implied.

## Integrated regression and defensive qualification (2026-12-30)

All 101 open PR heads were verified as ancestors of the reviewed #338
checkout `1a6bd47bc327a16e5d979f9df833bc44cab0a5ea`; no duplicate
merges or PR closures are needed for qualification. The new opt-in
`integrated-qualification.yml` workflow on
`tests/bitkeeper-integrated-qualification-*` runs four separate native
Ubuntu 24.04 lanes: complete in-tree CLI, complete object-tree CLI,
the exact GUI script inventory using an isolated Xvfb per script, and
the complete CLI suite with actual ASan/UBSan instrumentation and
ELF hardening/dependency evidence. The test namespace has loopback only
and no default route; the local SSH fixture uses an ephemeral account
and keys. If isolation is not available, execution fails rather than
falling back to the host network. Missing old reference installations
in offline 6.0/7.1 exercises are reported as skipped, never fetched.
Per-script positive assertions, failed, missing, partial and skipped
cases remain distinct. This is not a full release/platform qualification,
a penetration test, or a request to promote stable.

The initial [integrated run](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52711650711)
established the isolated loopback namespace, but the local SSH public-key
preflight was refused before regression execution. The next candidate
configures an explicit disposable account and strict public-key-only
listener, verifies the effective sshd policy, captures server diagnostics,
and waits only for the listener before one authentication attempt. Password
and root login remain disabled; no real user credential is involved.

Integrated qualification follow-up: the production CRC32C bulk reads use
fixed-width copies (unchanged checksum polynomial and byte order). The native
known-answer suite covers 12,384 ordinary offset/length/seed combinations and
split updates, including UBSan. The popen/system regression additionally checks
a valid long private shell path. The historical Ruby tag-archive fixture uses
`File.exist?`, and the integrated runner installs Ruby and retains failed
archive-test output. Hosted regression qualification is still required.

[Integrated CI #6](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52733161760)
passed both CLI layouts (321 PASS, 40 PARTIAL, 16 SKIP, 5 NO_ASSERTIONS,
no FAIL/MISSING each) and the GUI lane (28 PASS, one platform skip).
The instrumented CLI lane progressed past CRC32C but reported undefined
signed left shift in the production DATA growth calculation. Use unsigned
32-bit literals for the existing 2 GiB and 3 GiB capacity steps, retaining
the established growth policy. The native DATA fixture observes 21
capacity choices without allocating gigabytes, checks repeated resize
and performs an ordinary real-buffer append across a growth boundary.
It runs in both normal and UBSan modes, without disabling instrumentation.
The defensive lane and the explicitly uncovered regression cases remain
unqualified until their actual checks complete.

[CI #7](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52743119707)
passed three non-instrumented lanes. The instrumented lane reported an
empty data append and an unnecessary temporary allocation in BK_TMP setup.
Empty append retains the trailing NUL invariant; environment setup uses the
existing copy-owning safe_putenv directly. New hosted qualification remains
pending, with no change to sanitizer settings.

[Integrated CI #8](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52751970283)
again passed both normal CLI layouts and GUI. Instrumented execution
reported an empty internal stdio buffer copied on the first fread in an
ordinary repository setup. The read loop now skips a zero-byte copy and
retains its buffered read and partial-item return semantics. A host unit
uses the actual fread with deterministic refills; native normal and UBSan
checks exercise fresh streams, ordinary successive reads and partial EOF.
The same report identified leaked ownership in the shell-split and pipeline
test helpers, the pipeline PID list, scat result/path, grep argument list,
and the copied extension path. Release those allocations on their
existing normal paths. Further leaks, including the fast-import lifetime,
are still under qualification and have not been suppressed.

The shell selector now returns an owned path consistently, whether the
existing choice is the configured shell, the PATH lookup, or the default.
The ordinary shell commands release this path after the existing child
operation or argument-count rejection. The defensive host check calls the
actual selector with inert lookup fixtures and tests independent copies,
selection precedence and fallback without launching any shell process.

[Integrated CI #9](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52763120788)
passed both CLI layouts and GUI. Instrumented execution identified native
little-endian heap word loads at byte offsets, signed array-header exponent
packing, and unreleased temporary port-file line lists. The x86 heap read
uses an inline fixed-width copy; array header bit packing uses unsigned
arithmetic; and the parsed port-file list is released after its existing use.
No format, socket policy or sanitizer setting is changed. The host checks
use real heap and array operations with ordinary values, including all
representable header exponents without large allocations. Additional leak
reports, including fast-import, remain unqualified.

Integrated run 10 passed the native build and prior UBSan checks, but LeakSanitizer still reported ordinary repository setup, commit and service cleanup leaks. The next candidate frees unused non-nested commit arguments, the temporary configuration database and owned service paths. A complete instrumented qualification remains required.

Integrated run 11 completed the instrumented build and ELF hardening checks,
but the regression job reached the runner's 120-minute deadline. Its test
results were not exported. The next qualification uses four independent
instrumented CLI lanes, each with a deterministic disjoint quarter of the
same pre-build, checksum-bound test inventory. Normal CLI and GUI lanes are
unchanged in scope. All four partitions are required; a missing, failed,
timed-out or cancelled partition is not a successful qualification. Each
CLI regression has a separate 90-minute execution bound so the checker and
artifact export can retain completed and interrupted results. Progress counts
are diagnostic only; the actual assertion evidence and exit status determine
the result. Sanitizer and local-isolation requirements are unchanged.

The completed CI #12 sanitizer shards exposed additional ordinary-owned
storage retained by a repository check without idcache changes, the
pending-component scan, temporary SCCS names, a saved working directory
and trigger environment bookkeeping. Release these objects after their
last use, preserving normal cache writes, existing error paths and
trigger behaviour. The trigger environment fixture exercises the exact
bookkeeping helpers with a copying environment adapter and ordinary
saved/replaced values (no trigger execution). Normal and UBSan runs
passed under sh, dash and bash; local LeakSanitizer could not run because
of the host's tracing restriction. Hosted qualification explicitly
keeps address, undefined behaviour and leak detection enabled. Completed
shards report remaining memory errors, and a timed-out shard retained
its incomplete results; neither is full qualification.

Integrated run 13 passed ordinary CLI (both layouts) and GUI, and the
instrumented lanes recorded 74 complete passes, 3 partial, 16 skips,
5 without assertions, 282 failures and 2 missing tests (382 selected).
The next candidate releases owned repository-log paths, alias comment
file names, commit tag lists and undo bookkeeping at their existing
cleanup paths. The cached display name and local account name have
independent ownership, and cache reset releases both without changing
name selection or normalization. The ordinary cache fixture checks
64 repeated lookup/reset cycles with a local deterministic account
adapter and tracked allocations. All instrumented lanes remain
required; the results do not establish full qualification.

Completed instrumented lanes of CI #14 passed the new user-cache
ownership fixture, but still reported ordinary leaks. The next candidate
releases rename bookkeeping, saved rset argument vectors, temporary
changeset weave arrays, clone-check lists on existing failure exits,
and the Git export progress format string. Existing return values,
repository restoration, lock handling, output and protocol behaviour
are unchanged. The production progress helper is tested locally for
exact output, quiet operation and zero outstanding format allocations
over repeated ordinary calls; the prior helper fails this ownership
check. Full qualification still requires every selected lane.

CI #15 shard 0 improved from 18 to 26 complete passes, with ordinary
CLI/GUI green. Remaining allocation reports include parent revisions
used by diffs and nested repository lists. Release the two owned parent
revision strings independently of borrowed revision pointers after the
diff finishes, release complete HERE lists when replacing them, and
close file-count bookkeeping on each ordinary exit. The isolated host
fixture executes the actual diff path with both ordinary and merge
parents, a failed diff, a missing parent and borrowed revisions; it
checks that the original result and zero outstanding allocations agree.
The remaining instrumented lanes still determine qualification.

CI #16's completed instrumented shards still reported allocation retention.
The symmetric-difference compression helper allocated a temporary serial
array and copied its contents without releasing it; it now releases the
array after the copy, without taking ownership of the caller's duplicate
array or changing the graph output. Converted pfile include/exclude vectors
are also released after joining their borrowed revision strings. Further
ordinary cleanup covers discarded init-file symbols, gone-file vector and
empty-input database, log begin/end descriptors, the lock PID filename
(borrowed from the existing argument vector), the component path after
formatting server info, and the temporary BAM command string after the
existing pipe creation. Callback and command behavior, protocol, locking
and sanitizer policy are unchanged. The actual extracted compression
helper is tested for empty and populated results, retained original data,
independently owned temporary storage, borrowed duplicates and repeated
compression. Hosted ASan/UBSan and leak detection remain mandatory; these
repairs do not constitute a clean full regression result.

CI #17's completed shard 0 shows fewer repeated allocation reports through
`_growArray_int` (49 in the prior report, 15 in the current one), and the
new graph compression fixture passed under hosted ASan/UBSan. Additional
ordinary ownership reports remain, including the authors mapping in Git
export, repeated consolidated log section headers, and temporary parsed
repository descriptions. The next candidate frees the authors mapping
and replaced option values, retains the previously emitted header while
freeing an unneeded duplicate, and releases owned temporary repository
strings and parsed records after their established final use. The normal
consolidated log fixture uses the actual function with isolated in-memory
ordinary data, checks the exact 80/81-byte header-selection boundary,
repeated identical headers, preserved comment text and 64 repetitions.
It checks allocation ownership as well as output, without any real remote
communication. Protocol, connection routing, locking and sanitizer
configuration remain unchanged. Full instrumented qualification remains
mandatory.

CI #18's completed instrumented shards still report ordinary allocation
ownership at the BAM pull URL, and temporary filenames in rclone, cset
include/exclude commit, and component port/pull. BAM's configured server
helper returns owned storage when called without an output buffer, as does
the explicit duplicated URL. Release that URL and the owned key list on
every existing return after acquisition. Keep read/write pipe handling,
server-selection, lock operations, commands and status mapping unchanged.
Release each locally allocated temporary filename after its existing
unlink, including normal completion and the already handled failure
paths; the global tempfile inventory keeps its own duplicate.

The source-extracted BAM pull test uses inert adapters for all process,
server and lock operations and ordinary local temporary streams. It
checks eight existing outcomes in 16 repetitions, expected status and
operation counts, and zero remaining owned temporary strings/lists.
The old implementation fails the ownership assertion. Hosted ASan/UBSan
and leak detection remain mandatory; ordinary CLI and GUI success
alone does not qualify the integrated candidate.

Completed instrumented shards of CI #19 still report owned revision
strings after ordinary synthetic pfile cleanup, conflict filename
vectors, and comment file lists. Release the revision strings before
the existing dummy pfile path, also on the existing temporary-name
failure and delta loop exit. Conflict and comment lists are released
after their last use, including ordinary empty/error exits. The source
fixture runs the actual clean and pfile cleanup functions with inert
adapters across 224 normal check-only and ordinary cleanup cases,
preserving result codes, operation counts and copied revision lifetime.
Its original-source allocation check fails; normal and UBSan runs
pass. Full instrumented qualification remains required.

Completed instrumented shards of CI #20 still report ordinary merge
and database extraction allocations. Merge options have call-local
lifetime. Release all three hash merge input hashes, including preceding
inputs on an ordinary subsequent open failure. The common dbexplode
cleanup closes the loaded database and frees its synthesized output
directory name, preserving borrowed input names. After the final
diff-merge output, release the algorithm name vectors and heap-owned
split regions, preserving the stack-owned first region and borrowed
algorithm names. No commands, output, lock operations or status mapping
change. The source-extracted ordinary fixture covers 224 cases with inert
adapters, including open failure, implicit directory, repeated cleanup
and split region ownership. The original dbexplode ownership check
fails; the corrected normal and UBSan runs pass. The full instrumented
qualification remains mandatory.

CI #21 completed defensive shards still report ordinary command-owned
argument vectors, revision maps, collapsed changeset lists and bisection
arrays. Release these only after their existing last use, including the
common bisection cleanup. Do not free borrowed message arguments. This
changes no command, output, repository operation, locking or return status.
The local source-extracted message/rollback fixture checks 160 ordinary
cases using inert adapters, without repository or network operations;
normal and UBSan controls pass. Full instrumented qualification remains
required.

CI #22 identifies ordinary command-owned export options, grep revision
and range strings, and the heap-statistics deduplication hash. The
export option structure is invocation-local; patch and plain export
share vector cleanup, preserving borrowed aliases. Grep releases
replaced option strings and releases the retained strings on the
existing successful or failed query paths. Heap statistics release the
local hash after its last lookup. Command, filtering, output, locking
and return semantics remain unchanged. The source-extracted grep
fixture exercises 224 ordinary cases with inert command/regex adapters;
the original ownership assertion fails and normal/UBSan controls pass.
The full instrumented qualification remains required.

CI #23 reported an ordinary 128-byte temporary allocation in shellSplit
on a pipeline used by undo. During buffer growth shellSplit now releases
the replaced buffer after copying the existing bytes and restoring the
write offset, retaining all token/output semantics. The source-extracted
ordinary fixture verifies 480 cases (plain and quoted long ASCII tokens,
no process launch) and the original ownership check fails. The corrected
normal/UBSan runs pass and the production translation unit compiles.
Full instrumented qualification remains required.

CI #24 reports a seven-byte allocation retained after ordinary `get -Gsubdir`
(`t.get`, `get_main`). The original parsed `-G` argument remains owned by
argv and is now borrowed for the output directory, independently of the
per-file output buffer. This preserves the final option, directory selection
and existing output/error semantics without another allocation. The actual
option and directory-selection snippets are exercised over 256 ordinary
cases; the previous ownership check fails, normal and UBSan runs pass, and
the actual `get.c` object builds. The existing native `t.get` cases are
retained and a separate/repeated `-G` case is added. Full qualification
remains mandatory; local full build lacked the LZ4 development headers.


CI #25 completed ordinary CLI/GUI qualification (3/3 jobs), but the four
instrumented shards remain red (126 pass, 9 partial, 16 skipped, 5 without
assertions, 224 failures, 2 missing). The repeated ASan reports point to a
common SCCS working-file path lookup. Keep directory-component checks
within the actual string and avoid the fixed-size temporary path copy;
apply the same pointer-bounds rule to adjacent SCCS path conversions.
The native fixture exercises ordinary local working-file and physical
pfile lookups, nested directories, and repeated conversions. Its normal
and UBSan runs passed; remote ASan/LSan and full CLI qualification remain
required. Do not treat repeated reports as distinct defects.
