# DOC-08 — Backup, consistency checking and recovery

Operational planning guide for BitKeeper on a FreeBSD/ZFS server or a Linux
host. BitKeeper behavior was reviewed against stable source revision
`74f05bd83ff89b6ccce2108f8ba225bad934917a` (2026-12-19).
These are example procedures with non-production dataset and host names.
No backup or restoration of actual repositories has been performed.

## 1. What must be protected?

A complete recovery set includes:

- repository histories, root metadata, ChangeSet and administrative files;
- every required component of a nested product;
- required Binary Asset Management (BAM) data, including the independent
  server/pool if used;
- current worktree changes or pending deltas that must be preserved;
- configuration, triggers, access-control metadata, server setup and release
  artifacts/configuration needed for recovery.

A normal bk clone transfers completed changesets and is useful as a
synchronized copy. It does NOT preserve uncommitted edits/pending deltas,
arbitrary untracked files or every local setting. A sparse product clone is
not proof that all component histories exist. BAM payloads may be fetched
lazily from an external server. Do not rely on a Git export as a faithful
backup of a BitKeeper repository.

## 2. Backup policy

Maintain several independent copies, including one off-host/off-site and
one protected against accidental deletion or credential compromise. Choose
retention based on your RPO (acceptable lost work) and RTO (time to recover).
Example starting policy, not a required default:

| Tier | Frequency | Retention example |
| --- | --- | --- |
| ZFS local snapshots | hourly | 48 hours |
| Separate backup pool/server | daily | 30 days |
| Off-site protected copy | weekly | 12 weeks |
| Full restore drill | monthly and before upgrades | record result |

A snapshot in the same pool is not a separate backup. A mirror is not a
historical backup, since bad changes can replicate. Test the actual restore.

## 3. Quiesce writes before copying

For a project-wide consistency point:

1. Announce maintenance; prevent new write operations using the service and
   OS access controls. Pause CI, users and scheduled jobs.
2. Let active operations finish; record lock/merge state. Coordinate all
   product/component and BAM writes, including other clients of the BAM server.
3. As the unprivileged repository owner, inspect the current state from the
   root. For a nested product include every required component and its state.
4. Complete intended changesets or preserve their pending/uncommitted state
   for a specific recovery case. Do not commit unrelated work just to back up.
5. Take snapshots or archive the complete quiesced data and record timestamp,
   repository identities, selected release and dependencies before resuming.

Example inspection (the commands may consult configuration or remote parents;
run in the intended environment and redact sensitive output):

```sh
cd /srv/bitkeeper/repos/lab
bk version
bk repotype
bk id
bk id -r
bk status
bk pending
bk gfiles -c
bk gfiles -x
bk lock -l
```

The lock listing returns a nonzero status if locks exist. Do not interpret
that as corruption. Do not remove active locks. For a nested repository also
inspect `bk here`, `bk comps -m` and each required component. Repository locks
cover particular operations; do not assume one lock makes an entire
multi-dataset/BAM deployment quiescent.

## 4. Logical replica

After review, from a directory on an independent target filesystem:

```sh
bk clone /srv/bitkeeper/repos/lab lab-replica
cd lab-replica
bk id
bk status
```

For a nested product, explicitly request all components:

```sh
bk clone -sALL /srv/bitkeeper/repos/minix-product minix-replica
cd minix-replica
bk comps -h
bk comps -m
bk status
```

Use a new destination, never overwrite a production repository. For ongoing
replication, inspect `bk parent`, `bk changes -aR`, then pull into the
intended read-only-to-users backup clone under controlled credentials.
Keep snapshots of this replica and test historical recovery. Do not assume
that a partial clone or logical replica preserves uncommitted work.

## 5. ZFS snapshots and replication (FreeBSD host)

This illustration assumes all relevant files are in one dedicated source
dataset `tank/bitkeeper` with mountpoint `/srv/bitkeeper`. The destination
`backup/bk-replica` must not exist for the first full receive, and the backup
pool and parent filesystem must already exist. Substitute verified names.
If repositories/components/BAM are in child datasets or different pools,
enumerate them and coordinate their snapshots and replication; a single
non-recursive send does not cover them.

As the host administrator, after the quiesce procedure:

```sh
zfs list -r tank/bitkeeper
zfs get mountpoint tank/bitkeeper
zpool status tank
SNAP="bk-$(date -u +%Y%m%dT%H%M%SZ)"
zfs snapshot "tank/bitkeeper@$SNAP"
zfs list -t snapshot -r tank/bitkeeper
printf '%s\n' "$SNAP"
```

Record the exact SNAP value. For a full replication to a separate pool, use
an existing secure directory on the independent backup storage. Check free
space first. This file-based procedure separates send and receive so failures
are easier to detect (POSIX shell pipelines do not necessarily report the
sender's failure).

```sh
# FreeBSD example: set and verify this directory first.
umask 077
STREAM="/backup/streams/bitkeeper-$SNAP.zfs"
test ! -e "$STREAM" &&
    zfs send "tank/bitkeeper@$SNAP" > "$STREAM" &&
    sha256 -q "$STREAM" > "$STREAM.sha256"
```

Do not proceed if a command fails. Secure the stream and checksum; access to
the stream can reveal repository data. Verify the saved checksum against the
record before receiving:

```sh
test "$(sha256 -q "$STREAM")" = "$(cat "$STREAM.sha256")" &&
    zfs receive -u -x mountpoint backup/bk-replica < "$STREAM"
zfs list -t snapshot -r backup/bk-replica
```

The -u option avoids automatic mounting; excluding the source mountpoint
helps prevent shadowing a live path. Use a fresh destination and inspect its
properties. Do not use receive -F to force a conflicting replication: it can
discard data/snapshots. For another host, transfer the verified stream over
an authenticated encrypted channel to an independent storage account and
recheck its digest before receiving. Do not give the BitKeeper service account
unrestricted root/ZFS administration.

Incremental streams require the previous source snapshot and its corresponding
destination snapshot. Retain the common base; log every successful receive.

```sh
# Example only: replace these strings with actual recorded snapshot names.
PREV='bk-20261219T010000Z'
NEXT='bk-20261219T020000Z'
INC="/backup/streams/bitkeeper-$PREV-to-$NEXT.zfs"
test ! -e "$INC" &&
    zfs send -i "tank/bitkeeper@$PREV" "tank/bitkeeper@$NEXT" > "$INC" &&
    sha256 -q "$INC" > "$INC.sha256"
```

After verifying checksum and destination common base:

```sh
test "$(sha256 -q "$INC")" = "$(cat "$INC.sha256")" &&
    zfs receive -u -x mountpoint backup/bk-replica < "$INC"
zfs list -t snapshot -r backup/bk-replica
```

Store backup records securely. Check pool status and separately test restore.
See FreeBSD/OpenZFS manuals for encrypted datasets, recursive replication,
hold/resume behavior and version-dependent options. Do not automate snapshot
destruction until retention and replication dependencies have been reviewed.

## 6. File-level archive alternative

For a non-ZFS host, archive the complete quiesced repository directory,
including hidden directories, history and permissions. Do not archive only
the checked-out files. Ensure any separate BAM or component filesystem is
included independently. An example for one disposable repo:

```sh
umask 077
ARCHIVE="/backup/archives/lab-$(date -u +%Y%m%dT%H%M%SZ).tar.gz"
test ! -e "$ARCHIVE" &&
    tar -czf "$ARCHIVE" -C /srv/bitkeeper/repos lab &&
    tar -tzf "$ARCHIVE" > "$ARCHIVE.list"
```

Hash the archive using sha256 on FreeBSD or sha256sum on Linux and verify it
on the backup host. Test restoration into an empty isolated directory,
retaining ownership and permissions as needed. Do not extract untrusted
archives or overwrite the live tree. Preserve actual pending deltas carefully:
restoring the same pending delta into two independently committed histories
can associate that delta with different changesets.

## 7. BAM backup

BAM metadata may reference large payloads stored outside the checked-out
repository. Inventory the BAM server and all clients before making a backup.

```sh
bk bam server
bk bam check
```

The manual states that check may search a configured server for missing data
but cannot check remote corruption directly. Run checks on the actual server
and on an appropriately complete offline restore. For a test clone needing
all available content, review `bk help bam` and `bk bam pull`; it can contact
and populate from a server. Verify source and target URLs before transferring
data. Never run bam clean on a BAM server merely because files look unreferenced
locally: other clients may reference them.

Back up the complete server data, indices, repository mapping and config
together. A source tree with matching metadata but unavailable BAM payloads
does not satisfy the recovery requirement.

## 8. Restore into an isolated copy

Do not start with zfs rollback or replace the production mountpoint. Prefer
an isolated clone of the snapshot on the backup host:

```sh
# Set SNAP to a verified existing snapshot of the replica.
zfs clone -o mountpoint=/mnt/bk-restore \
    "backup/bk-replica@$SNAP" backup/bk-restore
zfs get mountpoint backup/bk-restore
```

Choose an unused target dataset and path, confirm the restore is isolated,
and ensure application ownership/permissions are correct. Do not point the
restored copy at live write-capable parents, triggers or BAM services. Use
an isolated jail/VM without production credentials.

As the appropriate non-root owner of the restore:

```sh
cd /mnt/bk-restore/repos/lab
bk version
bk repotype
bk id
bk id -r
bk status
bk pending
bk config -v
```

The exact root depends on the backed-up mountpoint. Compare recorded package
identity and expected changesets to the recovery record. In a nested
collection, verify every required component. A restored repository ID may
match the snapshot's original identity: do not run the live and restored
copies simultaneously as writable authorities.

## 9. Check integrity without making recovery worse

Always check a disposable writable restore, not the only copy of a damaged
production repository. The check manual states that autofix can be enabled by
configuration. Inspect effective settings, disable autofix using the documented
configuration mechanism and confirm the actual value at this build. Example:

```sh
BK_CONFIG='autofix:no!' bk config -v
BK_CONFIG='autofix:no!' bk repocheck
```

Do not treat this example as a guarantee of zero writes: verify configuration
and use the isolated copy. The repocheck command covers standalone and nested
repositories; inspect output and check all populated components. For detailed
standalone consistency/checksum review:

```sh
BK_CONFIG='autofix:no!' bk -r check -acv
```

Review return codes, errors and BAM availability; exercise read and clone of
the expected known tag. Do not ignore errors or automatically pass -f,
-ff, checksum -f, unlock -w, undo, stripdel or similar forced repair commands.
Some repair operations change history keys or remove information.
If a repair is required, preserve the original snapshot, keep one unmodified
copy, diagnose on another clone and compare the result against known-good
replicas. Contact maintainers with sanitized logs. Do not manually delete
SCCS, RESYNC or administration directories.

## 10. Promote and test recovery

Only after acceptance:

- verified source snapshot and checksums;
- expected product and component identities/history;
- complete required BAM payloads;
- consistency checks and functional clone/read/build/CI tests;
- tested permissions, SSH and repository paths;
- no unexpected pending state or production credential reuse;

pause service, preserve the pre-recovery state, explicitly switch to the
verified restore and prevent dual writers. Repoint clients and mirrors
through a reviewed procedure. Record elapsed recovery time, snapshot age,
test results and gaps. If not acceptable, keep the original and restore
another snapshot; do not erase evidence.

## References

[BitKeeper backup guidance](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-backups.1),
[check](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-check.1),
[repocheck](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-repocheck.1),
[BAM](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-bam.1),
[lock](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-lock.1),
[FreeBSD Handbook: ZFS](https://docs.freebsd.org/en/books/handbook/zfs/),
[OpenZFS send/receive](https://openzfs.github.io/openzfs-docs/Basic%20Concepts/Operations/Send%20and%20Receive.html),
[zfs clone](https://openzfs.github.io/openzfs-docs/man/master/8/zfs-clone.8.html).
The BitKeeper and ZFS examples are reviewed against reference documentation,
not a completed end-to-end backup, failover or recovery test.
