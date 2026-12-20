# Distribution notice verification

Run from the root of a reviewed source checkout with Python 3.9 or later.

```sh
python3 scripts/test-notice-audit.py
sh scripts/vendor.sh fetch
python3 scripts/audit-notices.py > sources.json
python3 scripts/audit-notices.py --unix-stage build/stage > installed.json
```

The Unix check expects a fully bundled GUI build with prefix /usr and
libexecdir /usr/lib/bitkeeper, matching the bundled Debian CI job. For an
extracted full Windows GUI stage run the following command separately.

```sh
python3 scripts/audit-notices.py --windows-gui windows-stage > windows.json
```

Use --archives DIR for an existing verified cache. The audit verifies the
archive hash independently and streams tar members without extracting them.
It checks each locked component against vendor/notice-policy.tsv, then
compares required notice bytes with the selected staging tree. The project
license, NOTICE and both GNU COPYING files are checked separately. Windows
also checks the dependency lock. Do not apply a fully bundled profile to
a package using system libraries. Only consume JSON after a zero exit code.

Review review_candidates for other notice-like filenames. Document applicability
and any exceptions in vendor/LICENSES.md. When a version changes, review the
new archive, update the versioned policy, collection in scripts/build-deps.sh
and the Windows notice lists together. Do not remove required paths just
to make a build pass. The report records source evidence and file equality.
It cannot establish license compatibility, attribution within source files,
corresponding-source obligations or permission to publish binaries.
