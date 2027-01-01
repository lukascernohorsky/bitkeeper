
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
