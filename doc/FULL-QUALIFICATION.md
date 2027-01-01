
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
