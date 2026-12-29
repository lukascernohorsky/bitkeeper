# Snapshot identity and checksums

Run from the root of the reviewed checkout. The committed packaging/VERSION
sets the upstream version. The UTC commit time and abbreviated Git revision
identify a snapshot. Git itself formats the committed UTC timestamp; no
OS-specific date(1) options are required. Debian and Arch use +git, RPM uses .git and FreeBSD
uses .g. Distribution revisions and explicit local PACKAGE_VERSION overrides
remain separate. Equal timestamps do not define chronological order.

    archive=$(sh scripts/dist.sh core)
    sh scripts/release-manifest.sh "$archive" > release.tsv

Use a fresh input directory per revision and platform. Pass only reviewed
files from the same commit, after signing where applicable. Use separate
manifests for identical basenames on different systems. The first four TSV
rows give the format, full revision, epoch and canonical snapshot version.
The table contains sorted basenames, byte counts and SHA-256 digests.
For Debian/Ubuntu include all emitted `.deb` and `.ddeb` binaries and the
corresponding `.changes` and `.buildinfo` records; include the `.dsc` and
source archives for a source package. The manifest covers every explicitly
selected file; it does not infer a complete distribution-specific inventory.
For pkgsrc include the actual BitKeeper binary package, conventionally
`bitkeeper-<version>.tgz` (see the [pkgsrc guide](https://netbsd.org/docs/pkgsrc/pkgsrc.html)).
The same offline manifest verifier accepts that filename; a checksum does
not qualify native package metadata, PLIST, installation or ABI.
Run the native package metadata checker first. A failed or malformed byte-count
provider is rejected rather than being hidden by normalizing its output.
Both scripts support the system `sha256sum` (GNU), `sha256 -q` (BSD),
or `shasum -a 256` (including macOS). If none is installed, both fail
without reporting a manifest or successful verification.
No host paths, build user, key material or environment dump is recorded.
The revision identifies the selected checkout. It cannot prove the origin
of arbitrary binaries. Transfer the manifest through a trusted channel.

    sh scripts/release-manifest.sh candidates/* > check.tsv
    cmp release.tsv check.tsv

Keep manifests outside the candidate directory. No signing or upload occurs.

When inspecting downloaded packages without the source checkout, use the
standalone verifier and the expected full Git revision from a trusted source:

    sh scripts/verify-release-manifest.sh release.tsv EXPECTED_FULL_SHA candidates/*

It compares the exact selected artifact inventory, sizes and SHA-256 digests
against the manifest, without extracting or executing the files. A valid
manifest is not a signature and does not by itself establish the origin of
the packages or the trustworthiness of the revision.

## Source input consistency

Arch, RPM, Debian source and binary, FreeBSD, Alpine and Gentoo packaging
validate the actual local source archive copy before packaging (and before
extraction by the Debian and FreeBSD binary builders):

    sh scripts/verify-source-archive.sh ARCHIVE FULL_GIT_SHA SHORT_REV EPOCH

The helper checks gzip integrity, successful tar listing, exactly one
revision and epoch entry under the expected snapshot directory, and exact
metadata bytes including the final newline. The caller still selects a
committed snapshot and generates its package recipe/checksum separately.
This check is not a signature, complete source-tree comparison or native
package qualification. The standalone `sh scripts/test-source-archive.sh`
uses inert local archives and does not build or execute BitKeeper.

The local Linux recipe generators use `scripts/package-publish-dir.sh`
with GNU coreutils `mv -nT` to publish the complete staged directory at
the exact output path. A stale or competing output is not replaced or
used as a parent for a nested input directory, and a skipped move cannot
be reported as a successful publication. Keep the staging and output
under the same local build directory; shared/network filesystems are not
qualified by this check. `sh scripts/test-package-publish-dir.sh` exercises
only temporary inert directory fixtures, including competing publishers.


The direct archive builder also validates its generated archive before
publication. An identical existing snapshot is reused; a different file,
directory or symlink at the expected archive path is rejected. A short-lived
per-output directory lock coordinates publishers using the same local build
directory; it is not a distributed lock. After an interrupted process,
remove a remaining lock only after confirming no publisher is active.

For a full archive, `BK_VENDOR_ARCHIVES` selects an absolute local cache.
The builder copies the specified dependency archives and verifies the private
copies against the pinned metadata, not a separate cache. Standard output
contains only the resulting archive path, with verification messages on
standard error. `sh scripts/test-dist-outputs.sh` exercises both actual
archive modes on an inert local Git fixture, without fetching or building
BitKeeper.

## Complete workflow qualification inventory

Before declaring a candidate stable, verify the reviewed workflow source
inventory and the independently collected job evidence:

```sh
sh scripts/check-workflow-inventory.sh "$PWD" packaging/qualification/workflow-source.tsv
tclsh scripts/check-workflow-evidence.tcl \
    packaging/qualification/workflow-matrix.tsv "$(git rev-parse HEAD)" EVIDENCE.tsv
```

The current inventory covers 21 workflow definitions, 83 candidate job
variants and one historical-reference variant. The twelve Tcl-only CLI
package lanes (Alpine, Arch, Debian 13, Ubuntu 24.04 and 26.04, Gentoo, two FreeBSD
Tcl series, and four RPM targets) are distinct required candidate entries.
The RPM workflow selects one target per dispatch or test-branch push:
one green RPM job
cannot qualify all four targets. Each candidate entry needs the exact
candidate checkout and distinct run/job identity. Earlier draft results
are useful diagnostics but cannot qualify a newer commit. A missing,
failed, skipped, cancelled or wrong-checkout entry does not qualify.

The focused snapshot-manifest workflow can be run on a
`tests/bitkeeper-qualification-inventory-*` branch and automatically
checks the reviewed inventory, its synthetic ledger controls, the offline
FreeBSD package and common Unix runtime fixtures, and source artifact
consistency. It neither runs the full package matrix nor
promotes the candidate. A valid local matrix or manifest alone is not a
successful complete CI run; verify the real remote job results and
artifacts independently before selecting a stable commit.
