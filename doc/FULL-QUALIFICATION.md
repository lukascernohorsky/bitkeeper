
### Integrated defensive CI 29 follow-up (2027-01-01)

The actual four shard receipts for 96ffa3c report 219 of 382 tests
fully passing (18 more than CI 27), 20 partial, 16 skipped, five without
assertions, 122 failures and none missing. Ordinary CLI/GUI jobs all
passed. The observed remaining direct allocation stacks include lock
identifiers held by the lock CLI, resolve database ownership across two
direct nonlocal exits, and a port merge-count string. The production
owners now release these values after their last use, including ordinary
failure paths. The lock wait, unlock, identity and leave-locked semantics
are unchanged. Actual extracted source tests cover success/failure,
inert lock operations, both resolve nonlocal exits and count output,
with mandatory ASan/UBSan and leak checks in integrated CI. This remains
an unqualified candidate until full required tests pass.

### Integrated defensive CI 30 follow-up (2027-01-01)

The actual four shard receipts for 9d0eae0 report 238 of 382 tests
fully passing (19 more than CI 29), 23 partial, 16 skipped, five without
assertions, 100 failures and none missing. Ordinary CLI/GUI jobs all passed.
This follow-up releases metadata for successfully loaded paging regions
in ordinary unmap context, not in the fault handler; it also releases owned
trigger lists, push revision lists, csets range output, and uniqdb memory
hashes and directory strings at their existing cleanup boundaries.
No change is made to mapped data, trigger execution, network behavior or
database persistence. Extracted production cleanup tests cover 64 repetitions
of ordinary success and failure with inert dependencies; all integrated
sanitizer checks remain mandatory. Full qualification is still pending.

### Pending commit option ownership follow-up

Existing command-line validation exits now release saved argument and alias
lists, preserving diagnostics and return/exit statuses. Two early failures
after opening the in-memory pending-list stream also close that stream.
A fixture exercises actual option parsing and cleanup for 13 ordinary paths
over 32 repetitions, including accepted nested delegation with inert
dependencies; it fails on the previous source and passes normally and with
UBSan. Integrated sanitizer and leak checks remain required.

### Additional ordinary cleanup from CI 31

The first two completed defensive shards report 66/96 and 69/96 fully
passing with 16 and 20 failures respectively, plus partial and skipped
cases. The remaining two shards are not yet accounted for here. Both
completed shards passed the previous local map and exit ownership fixture
under ASan/UBSan with leak detection. The next local repair releases
temporary path arrays on repository-check failure, borrowed argument
containers from partition clone, owned polymap strings, inherited and
replaced progress tickers, and owned undo lists on existing exits.
Interrupted delta commands release their SCCS object. Existing rollback,
exit status and output policies are unchanged. Actual extracted cleanup
routines pass 64 repetitions normally and with UBSan; original partition
and interrupted-delta fixtures fail on owned allocations. The full
instrumented CLI suite remains required.

## CI #33 hidden per-process ownership receipts

The first two of four instrumented shards exposed ordinary cleanup
paths previously hidden by process stderr redirection. The Wish launcher
now frees its owned interpreter path before existing no-display and
argument-limit exits. Sort allocates after argument parsing and releases
its temporary arrays and blocks on file-open and allocation failures,
retaining normal sorting and existing failure status. The actual extracted
production ownership controls use inert local fixtures, without an actual
GUI or subprocess. The original source fails (134); corrected ordinary
and UBSan runs pass. Full CI #33 must still report all four shards; no
sanitation diagnostics are disabled or suppressed.

All four CI #33 shards are now accounted for: 382 tests, 211 PASS,
134 FAIL, 16 PARTIAL, 16 SKIP and 5 NO_ASSERTIONS. The ordinary CLI
and GUI qualification had three successful jobs. The stricter per-test
capture makes these counts non-comparable with the old stderr-only run.
Further ordinary resolver cleanup releases option-owned lists and databases
on existing early returns and cleanup jumps. The option state now remains
valid across a cleanup jump; the existing behavior and trigger gates are
unchanged. Actual isolated production-fragment controls pass 256 ordinary
and cleanup-jump invocations with both the normal compiler and UBSan;
the original source fails the ownership test. Full instrumented CI, including
address and leak diagnostics, remains required.

## CI #34 comparable strict receipts

The four shard archives of CI #33 and #34 were verified against their GitHub
SHA-256 digests. All 382 strict test classifications are unchanged (211
PASS, 134 FAIL, 16 PARTIAL, 16 SKIP, 5 NO_ASSERTIONS, zero MISSING), and
all three ordinary CLI/GUI jobs passed. The number of per-process sanitizer
report files decreased from 2,466 to 1,829 (25.8%); summed direct leaked
objects decreased from 5,101 to 4,182 (18.0%). These are report and object
counts, not distinct defects. The sort and Wish launcher allocation groups
have disappeared, and direct allocations with resolve_main in the stack
fell from 419 to 170. Further ordinary pass4 rollback and check
initialization ownership guards are now tested: 256 pass4 scenarios and
416 check_main scenarios passed normally and with UBSan; original-source
controls failed. Earlier resolver and check cleanup fixtures continue to
pass. The remaining high-volume check_main cluster is not attributed to
these early-return fixes without further evidence. Full ASan/UBSan and
leak checks remain required.

## CI #35 comparable strict receipts

The four shard archives of CI #34 and #35 were verified against their GitHub
SHA-256 digests. Of 382 tests, 214 PASS, 129 FAIL, 18 PARTIAL, 16 SKIP and
5 NO_ASSERTIONS were recorded, with none missing. Three tests moved from
FAIL to PASS (cleanup, partial_check, commit); two moved from FAIL to PARTIAL
(heapfile, resolve-pass4). No classification regressed. All three ordinary
CLI/GUI jobs passed. Per-process sanitizer report files decreased from
1,829 to 1,806; directly leaked objects from 4,182 to 4,163; direct leaked
bytes were essentially unchanged (1,272,233 to 1,272,398). These counts
are not distinct defects. Direct objects in pass4_apply disappeared (15 to
zero); resolve_main decreased from 170 to 155. The large check_main group
remains and its exceptional termination path is not yet demonstrated.

The next ordinary resolver changes keep option ownership outside the existing
cleanup jump frame, removing the extra heap allocation on pre-jump exits,
and release the pass2 directory enumeration and active resolver record once
when control returns through the existing cleanup path. Status, trigger,
rollback and lock semantics are retained. The isolated production-fragment
controls passed normally and with UBSan (320 resolve_main and 256 pass2
scenarios along with the earlier controls); full instrumented qualification
of these two changes remains pending. No sanitizer checks are weakened.

## CI #36 comparable strict receipts and isolated quit correction

All four archives of CI #35 and #36 matched the published SHA-256 values.
All 382 test classifications, 2,020 assertions, 20 individual skips and
16 known failures are identical: 214 PASS, 129 FAIL, 18 PARTIAL, 16 SKIP,
5 NO_ASSERTIONS, none missing. Ordinary CLI/GUI jobs passed 3/3. Per-process
reports decreased from 1,806 to 1,799, but direct leaked objects increased
from 4,163 to 4,401 and indirect objects from 14,263 to 14,948. This is a
potential regression, not evidence that the repair eliminated all leaks.
The 13 direct pre-jump options objects disappeared; pass2 paired objects
changed from 59 to 58, while additional database/navigation ownership
reports occurred. These are counts, not distinct defects.

The ordinary interactive resolver quit path restores the checkout, then
exits directly, bypassing the resolver cleanup jump. For the active pass2
owner only, it now releases the invocation's existing owned objects after
restore and before the original unlock and exit(1). Non-pass2 quit behavior
is unchanged; no global exit or signal handler is changed. The actual
isolated production-fragment test passed 64 active/non-pass2 quit scenarios
with normal compilation and UBSan, retaining the previous 320 resolve_main,
256 pass4, 256 pass2 and earlier controls. The original source failed the
ownership assertion. The next CI isolates this correction; larger unrelated
ownership changes are held until comparable results are available.

### CI 37: ordinary resolver quit ownership and next query cleanup

The exact isolated resolver correction was qualified in CI 37 (run
53165047379). All three ordinary CLI/GUI lanes passed. The four
defensive lanes still failed; all eight compared CI 36/37 defensive
artifact ZIP SHA-256 values were independently verified. Among 382
tests, 218 PASS, 125 FAIL, 18 PARTIAL, 16 SKIP and 5 NO_ASSERTIONS were
recorded, with 2052 assertions, 20 skipped and 16 known failures.
Compared with CI 36, t.names, t.nested-break-me, t.nested-send and
t.resolve2 moved from FAIL to PASS; other rows were unchanged.

The actual sanitizer reports contained 1773 PID files (previously
1799), 4080 direct objects / 1262892 bytes and 12983 indirect objects /
8939883 bytes (previously 4401 / 1294909 and 14948 / 9891576).
The 57 paired pass2 resolver/MDBM/navigation ownership report group
was absent in CI 37; pass2 direct objects 182 to 41 and indirect
1897 to 432. These are reported allocations, not unique vulnerabilities.
All sanitizer gates remain enabled.

The next isolated ordinary log/prs and changes ownership work releases
only options and temporary query state owned by the existing caller.
The exact previously staged nonoverlapping paths were carried onto
the corrected resolver candidate; local actual source-host normal
and UBSan regressions passed 416 log/prs and 448 changes ordinary/usage
invocations, plus the existing grep ownership fixtures. This does not
claim a clean full defensive suite or release; CI must qualify the
combined candidate separately.

### CI 38: ordinary query cleanup and abort-local flags

The exact integrated CI 38 (run 53178299102) passed all three ordinary
CLI/GUI jobs, while the four defensive shards still failed. Checksums
of all eight CI 37/38 defensive ZIPs were verified. Of 382 test rows,
220 PASS (+2), 122 FAIL (-3), 19 PARTIAL (+1), 16 SKIP and 5 NO_ASSERTIONS.
The recorded assertions increased from 2052 to 2421; 20 skips and 18
known failures remain. t.att and t.prs changed FAIL to PASS,
t.changes2 FAIL to PARTIAL; other rows are unchanged. Sanitizer PID
reports decreased from 1773 to 1686, direct reported objects from
4080 to 3997 and indirect from 12983 to 12847. log_main direct/indirect
objects fell from 63/26 to 6/4, changes_main from 39/120 to 5/3.
These are reported allocations, not distinct defects.

A remaining ordinary abort command allocation was reported 23 times at
the entry's heap allocation of its three option bits. The real
bk_nested2root package root check may exit before the command's normal
cleanup. The flags now stay in automatic zero-initialized storage;
the synchronous patch operation borrows their address. Locking,
command status and actual repository/remote dispatch remain unchanged.
An isolated fixture extracts the actual entry and root check, without
filesystem deletion or network activity, and covers 128 calls:
no package root, quiet no RESYNC, decline, and inert option dispatch.
The previous code failed the ownership assertion; normal and UBSan
runs of the corrected entry pass. Full defensive qualification remains
required; no release promotion is claimed.

### Follow-up: local changes component path ownership

The CI 38 ownership report includes four direct objects allocated by
`key2path` at the ordinary component-exclusion check in `cset()`.
The parser returns an owned pathname, whereas `match_globs` returns a
borrowed matching pattern; the previous expression discarded the
pathname whether it matched or not. Release the pathname immediately
after the unchanged exclusion check, before either continuing or
recursing. No filter result, recursion rule, or database lifetime
has changed.

The isolated host fixture extracts the actual component filter,
`isKey`, `key2path`, and the ordinary glob matcher. It verifies
256 calls with no filter, one match, no match, or both matches,
checks restored source keys and exact allocation ownership, and
never accesses a repository or network. The original source fails
the ownership assertion; corrected normal and UBSan runs pass
alongside the previous grep, log/prs, changes and abort tests.
The full native CLI and hosted instrumented suite still require
qualification; this is not a release result.

### CI 39 and coordinated GUI fixes

Exact CI 39 (53186555035) passed the three ordinary CLI/GUI jobs.
Four defensive jobs still failed. Independently verified SHA-256 of
eight CI38/39 artifacts yielded 221 PASS (+1), 121 FAIL (-1),
19 PARTIAL, 16 SKIP and 5 NO_ASSERTIONS out of 382 rows. t.abort
changed from FAIL to PASS, with three new recorded assertions.
PID reports fell 1686 to 1662; direct objects 3997 to 3970 and
indirect 12847 to 12836. The targeted abort_main direct count
decreased 25 to 2; 23 reported objects of that site no longer appear.
These are reported allocations, not distinct defects.

The previously staged ordinary key2path component filter correction
remains independent. The master GUI hotfix source and tests were
applied without replacing integrated-only Citool icon and isolated
test-home corrections. The headless Diff Tool and GUI lifecycle
models passed on the combined tree. The GUI lane now additionally
requires actual Tk empty-panel/resize and lifecycle tests; no GUI
test is replaced or disabled.

### Integrated CI #40 (qualified GUI synchronization)

The 382 existing defensive rows are preserved. Compared with CI #39,
222 PASS (+1), 119 FAIL (-2), 20 PARTIAL (+1), 16 SKIP and 5 NO_ASSERTIONS;
2479 assertions (+55), 20 skips, 19 known failures. `t.nested-changes`
now passes and `t.nested-changes-inc-exc` has 11 assertions and one known
failure. The remaining rows are identical. All eight comparison archives
were verified by SHA-256. Per-process sanitizer reports 1662→1661; direct
objects 3970→3970, bytes 1255333→1257047; indirect objects 12836→12847,
bytes 8924866→8938520. Direct stacks involving `key2path` decrease from
10 to 6 objects (four targeted objects removed); these are reported
objects, not distinct defects, and the total is not an overall reduction.
The ordinary GUI and object lanes passed. The in-tree lane failed at
`test-build`, before the historical regression receipt. Its existing inert
GUI smoke isolation fixture lacked the new clean-repository public command
responses and the Diff Tool close driver marker. The exact old fixture
fails locally on the integrated smoke script; the updated fixture checks
both the required ordinary command environment and success/failure
cleanup, with all original private lock/database ownership assertions
intact. Further startup coverage from master must be synchronized after
qualification and this fixture extended accordingly. Full sanitizer and
ordinary qualification are not yet green; master/stable not promoted from
this integration branch.

### Integrated CI #47: compatibility argument lifetime and help search

Exact run 53268743976 at `cc5088e0e5dadc0fe2939c8e640c6aeb5ebd902b`
passed the three ordinary CLI/GUI jobs. All four defensive jobs remain
unqualified: 227 PASS, 114 FAIL, 20 PARTIAL, 16 SKIP and 5 NO_ASSERTIONS
(no missing rows). Independently verified four archives contain 1477
LeakSanitizer process reports, 65 fewer than CI #45 (1542); CI #46 did not
execute the suite, so its counts cannot be compared. Five other sanitizer
reports are separate from the leak count, four of which concern the normal
help-search cases. Counts refer to process reports, not distinct defects.

The ordinary help-search check now respects whole-word boundaries and
unsigned character classification, backed by normal successful short and
long search output tests. The SCCS compatibility commands `deledit`,
`delget` and `val` retain their exact delegated options, caller argument
strings and return status. Their temporary owned pointer vectors are
released on command return and by the existing main cleanup on a delegated
`bk_exit`; no repository/authorization checks or command semantics change.
`debugargs` releases each temporary quoted display string after printing,
without altering its output or behavior. The exact CI artifacts showed 24
LSan process reports for each of the three SCCS wrappers and 25 for
`debugargs`; their removal must be confirmed by the next hosted run.

Actual wrapper and command-cleanup function fragments were exercised in
3456 inert argument dispatches (normal returns, ordinary allocation failure
and modeled existing command exit), 128 local diagnostic output calls and
64 positive ordinary help-search repetitions. Corrected normal and UBSan
runs passed. Local ASan/LSan could not finish because LeakSanitizer's
process inspection is blocked under ptrace; no sanitizer was disabled.
Hosted defensive fixtures explicitly require ASan, UBSan and LeakSanitizer
with the normal verification paths maintained. No network, malformed
repository or exploitation test was run locally, and no release promotion
is asserted.

## CI #48 – ordinary argument and parent-list ownership

The integrated base `8d2ea5dd80fcd51f58c215028d559a2389696ece` passed
all three ordinary CLI/GUI jobs. Its four instrumented shards recorded
227 PASS, 114 FAIL, 20 PARTIAL, 16 SKIP and five NO_ASSERTIONS (382 tests).
The archives contain 1,381 per-process LeakSanitizer reports versus
1,477 in CI #47, zero non-leak ASan reports, and one LeakSanitizer
infrastructure failure (ptrace). These are not distinct defects.
The large check_main direct-allocation groups remain unattributed to
ordinary return paths.

The existing daemon argument builder owns the generated copies but not
the two borrowed prefix strings. Ordinary shutdown or failure to create
the optional stop socket now frees only those copies. No signal,
transport, dispatch, or argument-selection semantics are changed.
Check's successfully collected parent strings and containing list now
have a single release helper on both early and normal return. No repair
or integrity control is changed.

The local extracted-source fixtures exercise ordinary options and
allocation ownership without launching processes, accessing repositories
or making network connections: 544 check prefix/continuation invocations
(the continuation models the scan boundary) and 384 forwarded-argument
invocations covering both cleanup call sites, using the actual option
parser. Both normal and UBSan runs passed, together with the existing
ordinary cleanup fixture controls. Full instrumented CI is still
required; asynchronous exits and the high-volume integrity-test
allocation cluster have not been attributed to these changes. No
sanitizer checks or failure classifications are weakened.

## CI #49 – ordinary revision-read resource cleanup

The four exact shard archives from run 53290885399, commit
`f317b2161343a7da7f5a60875d7d5cb03597fde7`, match the published
SHA-256 digests. The three ordinary CLI/GUI jobs passed. The strict
classification is 236 PASS (+9), 103 FAIL (-11), 22 PARTIAL (+2),
16 SKIP and five NO_ASSERTIONS, none missing (382 total). There are
1,311 actual LeakSanitizer leak reports (CI #48: 1,381), one non-leak
LeakSanitizer infrastructure report and no separate ASan reports. These
counts are per-process files, not counts of distinct defects. Six of the
reports contain `get_main`; the high-volume integrity-test cluster is not
attributed to this ordinary cleanup change.

Ordinary fatal I/O or missing BAM data now releases the current SCCS
object, iterator, optional name cache, retained project, queued file/key
lists and progress ticker at their existing cleanup boundaries. Failed
fetches retain their error status and diagnostic and do not retry or
enter the recursive read path; normal results and previously accumulated
errors are preserved. No fetch, validation, authorization or repository
integrity behavior changes. Actual production continuation fixtures
exercise 1,024 ordinary local cases with inert fetch/iterator dependencies,
including 384 exact fetch-failure diagnostic lines, both normal and UBSan
builds, and all prior output-ownership fixtures. Hosted ASan/UBSan and
LeakSanitizer checks remain mandatory; full qualification is still open.

The local system-dependency CLI build (locked bundled LZ4 1.11.1 because
host headers were absent) compiled and linked the actual `bk`. Isolated
ordinary repositories with networking disabled passed setup/new/commit
and byte-identical `get -p` for both text and a 128 KiB local BAM revision.
The complete offline `make test-build` passed. The local mandatory
ASan/UBSan+LSan invocation was blocked by the host's ptrace restriction
(LSan fatal infrastructure diagnostic); no checks were disabled. The
instrumented hosted CI is the remaining proof of leak reduction.

## CI #50 – ordinary support/bug recipient lifecycle

The integrated candidate `ad5c34564d1e79e68e46be15180b833b046d3dce`
passed all three ordinary jobs. Four strict shards retain 236 PASS,
103 FAIL, 22 PARTIAL, 16 SKIP and five NO_ASSERTIONS (382, none missing).
There are 1,304 actual LeakSanitizer leak reports (CI #49: 1,311), one
separate LeakSanitizer infrastructure report and no separate ASan reports.
The six earlier `get_main` reports are absent. These are counts of
per-process report files, not counts of distinct defects. Thirty-two
reports contain the support/bug entry's recipient allocation.

The recipient vector is now acquired only on the existing explicit send
choice. Ordinary GUI launch/return, text cancellation, EOF and editing
without sending no longer allocate a never-used list; the actual send
choice, recipient, transport, draft handling and existing status policy
remain unchanged. The actual command-entry fixture covers 896 ordinary
cases (normal and UBSan), with all editor, GUI, and mail effects replaced
by inert local counters. No external mail or network is accessed. Full
hosted ASan/UBSan and LeakSanitizer checks remain mandatory.

The local merged CLI built and linked with the project's verified LZ4
1.11.1 (host headers were absent), retaining native libcrypto and no
Tcl/Tk/X11 dependencies in the CLI. The actual `bk sendbug -T` and
`bk support -T` both produced `No message sent.` and status 0 on explicit
quit and on EOF, in a private temporary home with an inert editor and
networking disabled. No message was sent. The merged `make test-build`
passed. Mandatory local ASan/UBSan+LSan was blocked by the host ptrace
restriction, not disabled. The true merge also retains qualified master
`85a5235cccc4d22e175e1dbb9a2e96f386a49e05` (native color roles), without
altering the integrated runner, workflow, or native crypto closure.

## CI #51 – ordinary local read-only query ownership

The exact integrated run for `77c7de7386b3fd17f398050592afadee18602029`
passed all three ordinary jobs; the four strict shards remain 236 PASS,
103 FAIL, 22 PARTIAL, 16 SKIP and five NO_ASSERTIONS (382, none missing).
The four verified archives contain 1,271 actual LeakSanitizer leak reports
(CI #50: 1,304), one separate infrastructure report and no separate ASan
reports. The earlier support/bug recipient allocation group is absent.
These are counts of per-process report files, not counts of distinct defects.
Four logs each contain the local `what_main` and `key2rev_main` owners.

The existing `what` nonfile/empty-file return now closes the zero-sized
mapping object and preserves the historical diagnostic and status. The
ordinary `key2rev` open failure releases its owned path; a lookup miss
releases the SCCS object before the unchanged exit. Existing read-only
output, validation and status semantics are unaffected. The production
mapping open/close bodies run over genuine ordinary local regular, empty,
missing and directory fixtures, while the actual `key2rev` command body
uses a counted local graph owner with ordinary hit/miss/open-failure
results. The original CLI read fixture remains mandatory and now adds 448
cases (normal and UBSan) with exact output and status checks. Hosted ASan,
UBSan and LeakSanitizer checks remain mandatory. No malformed repository,
remote access or exploit reproduction is used.

The local integrated CLI compiled and linked with the native libcrypto
provider and verified pinned LZ4 1.11.1. In a valid private repository with
networking disabled, actual `bk what` returned the expected ordinary
identification string, retained the historical empty-file status 1, and
`bk key2rev` returned `1.1` for the file's genuine key and status 1 for a
legitimate committed key of another file. Empty standard input with an
absent filename retained its existing success/empty-output status; the
actual open-failure cleanup is covered by the counted fixture. Complete
`make test-build` passed. The local mandatory ASan/UBSan+LSan attempt was
blocked by the host's ptrace restriction, not disabled. Full hosted
instrumented qualification remains required.

## CI #52 – ordinary local revision-comparison ownership

All four exact archives of run 53314388607 at integrated commit
`20863c395e98c4038f3d184230e237a2bbdba908` match their published SHA-256
digests. The three ordinary jobs passed. The strict classification is
unchanged: 236 PASS, 103 FAIL, 22 PARTIAL, 16 SKIP and five NO_ASSERTIONS
(382, none missing). There are 1,265 actual LeakSanitizer leak reports
(CI #51: 1,271), one infrastructure report and no separate ASan reports.
The earlier `what_main` and `key2rev_main` report groups are absent. These
counts are per-process files, not counts of distinct defects. Eleven
files contain the generated `range_urlArg` allocation; five contain the
configured push-parent count in `repogca` (overlapping reports), and two
contain the diff comment buffer allocation.

The generated comparison baseline revision now has an explicit caller
owner in diff, range, log/prs and sccslog. Its storage remains alive for
range processing and is released on the existing normal and applicable
early exits, including range resolution failure. An owned configured
push-parent list used only for counting is released after that count;
explicit caller URLs are still borrowed and parent selection unchanged.
The ordinary diff-comment callback transfers the allocated formatting
buffer to its existing list or frees it when filtered, preserving exact
comment output including auto-merge filtering. No authorization, revision
selection, connection, parsing or output policy is changed.

Locally, the actual owner/parent prefix fixture passed 1,472 counted
ordinary cases; actual comment collection passed 128 ranges; the existing
actual log/prs entry fixture now covers 512 invocations including local
baseline success and both failure ownership outcomes. Normal and UBSan
runs passed. The actual native-libcrypto CLI built with verified LZ4
1.11.1. In two valid private repositories joined by a local filesystem
clone, with networking disabled, real `bk diffs -L`, `bk diffs -H`,
`bk range -L`, `bk prs -L`, `bk log -L` and `bk sccslog -L` preserved the
ordinary revision, added line and comment output. No malformed repository
or exploitation test and no external contact is used. Hosted ASan/UBSan
and LeakSanitizer checks remain mandatory.

A second actual local-repository check compared implicit configured and
explicit local-parent `bk diffs -L` output byte for byte, and exercised
repository-wide diff, range, prs, log and sccslog with no file argument.
All completed with the expected added line/revision/comment. Complete
`make test-build` passed. The CLI's ELF dependencies remain pcre2, zlib,
libcrypto and libc, with no GUI or legacy crypto dependencies. A mandatory
local ASan/UBSan+LSan attempt reported the host ptrace infrastructure
restriction; checks were not disabled. Hosted strict qualification is
still open.

## CI #53 – ordinary command option lifetime

All four defensive archives of run 53323406152 at exact integrated commit
`76f0544660110ff4500aba3d4c5a6cc1dc459ddb` and tree
`50190a5e92d73cd74a73497fd76592810234906c` match their published SHA-256
digests. Ordinary qualification passed 3/3. Strict qualification is still
open: 240 PASS, 98 FAIL, 23 PARTIAL, 16 SKIP and five NO_ASSERTIONS (382,
none missing), versus 236/103/22/16/5 in CI #52. There are 1,252 actual
LeakSanitizer process reports (previously 1,265), one infrastructure log,
and no separate ASan reports. No report contains the prior corrected
range baseline, parent list or formatted comment allocation functions.
Process reports are not counts of distinct defects.

Four remaining reports contain an owned temporary grep argument, and nine
contain the names command's allocated options container. The grep command
now releases the owned revision and range strings before its existing
preflight exits, preserving all diagnostics and statuses. The synchronous
names command uses a zero-initialized automatic options object, whose
address never escapes the invocation; normal owned subresources still
follow their existing cleanup and rollback. No selection, rename,
authorization, or output rules change.

Actual uninstrumented native-libcrypto CLI built before and after the
change against verified LZ4 1.11.1. Ten ordinary local command scenarios
(six grep including revision, repeated revision/range, annotation,
no-match status, and four names with list/verbose/quiet) preserved all
30 stdout/stderr/status files byte for byte, and both working files
remained unchanged. The two modified production objects were also built
with UBSan, linked with the actual CLI and verified to reference UBSan
handlers; the same command scenarios and their expected outputs passed.
The existing actual query-ownership fixture passed normal and UBSan;
`make test-build` passed (210 PASS records). New ordinary CLI assertions
are included in `t.grep` and `t.names`; full hosted suite qualification
remains required. Strict ASan/UBSan and LeakSanitizer gates are unchanged.
No external contact or malformed repository fixture is used.
