# DOC-05 — BitKeeper user guide

Practical CLI workflow for the modernized BitKeeper fork. Reviewed against the
manuals and regression tests in stable source revision
`74f05bd83ff89b6ccce2108f8ba225bad934917a` (2026-12-19).
This is a documentation draft, not a new release or a runtime test report.
Examples use a POSIX shell on FreeBSD or Linux. Windows users can use the
corresponding native commands from their installed portable runtime; the
shell setup and file commands must be adapted to PowerShell.

## 1. Before you start

Install a trusted build or local distribution package, as described in the
[installation guide](https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/installation-guide.md).
Check the executable and built-in help:

```sh
command -v bk
bk version
bk help setup
bk help commit
```

Use a normal, non-root account. Work in a disposable directory until the
workflow is understood. Avoid storing secrets, keys and generated build output
in a repository.

## 2. Understand the repository model

BitKeeper uses file deltas and changesets. A file can be writable and modified,
checked in but not yet part of a changeset (pending), or committed. Push and
clone transfer completed changesets, not uncommitted changes. There is no
requirement to map this two-step model to Git's staging area.

The root contains repository metadata, including BitKeeper administrative
files, hidden metadata and SCCS history files. Do not edit them directly or
copy individual history files between repositories.

| Task | BitKeeper | Rough Git equivalent |
| --- | --- | --- |
| Create repository | bk setup | git init |
| Copy repository | bk clone | git clone |
| Register new file | bk new | git add (not identical) |
| Make a controlled file writable | bk edit | no direct equivalent |
| Record a file revision | bk delta | no exact equivalent |
| Group pending deltas | bk commit | git commit |
| Review state | bk status; bk pending; bk gfiles -c | git status |
| Compare contents | bk diff | git diff |
| Changeset history | bk changes | git log |
| Transfer work | bk pull; bk push | git pull; git push |
| Label a changeset | bk tag; bk tags | git tag |

A separate clone is a convenient isolated development line. It is not a
named Git branch; do not assume Git refs, index semantics, or merge commands
apply unchanged.

## 3. Create and commit a small project

```sh
LAB=$(mktemp -d)
cd "$LAB"
bk setup example
cd example
printf '# Example\n' > README.md
bk new README.md
bk pending
bk commit -y'Initial project'
bk status
bk changes
```

Setup or file check-in may request configuration/comments interactively.
Complete these prompts with test values. The effective checkout mode may
remove the work file, retain a read-only file, or leave it writable. To read
the latest contents even if the work file is absent, use `bk cat README.md`.
The original source is not lost merely because it was checked in.

## 4. Modify, inspect and commit

```sh
bk edit README.md
printf '\nDevelopment notes.\n' >> README.md
bk diff README.md
bk delta -y'Add development notes' README.md
bk pending
bk commit -y'Document development workflow'
bk changes
```

- Always use `bk edit` rather than making a read-only file writable with chmod.
- `bk delta` records a file revision; `bk commit` records the logical group of
  pending deltas. Review `bk pending` before committing.
- Without file arguments some commands expand to files in the current
  directory. Use explicit filenames when learning the CLI.
- `bk commit` without a trailing dash searches for pending deltas in the
  repository. Do not accidentally include unrelated work.
- Check effective checkout/configuration with `bk config -v`. The available
  checkout modes are described by `bk help config-etc`.

Useful inspection commands:

```sh
bk status
bk pending
bk gfiles -c
bk gfiles -x
bk changes
bk diff README.md
```

`gfiles -c` lists modified controlled files; `gfiles -x` lists files without
history (subject to command selections). Empty pending output does not prove
that there are no modified or untracked working files.

## 5. Rename and remove controlled files

In the disposable repository, use BitKeeper-aware operations rather than
a normal filesystem rename or deletion:

```sh
bk mv README.md PROJECT.md
bk pending
bk commit -y'Rename project documentation'
```

To remove a deliberately obsolete controlled file, use `bk rm FILE`, then
inspect pending changes and commit. Do not force removal of a modified file.
Historical data remains subject to BitKeeper's revision model. Keep a backup
before operations that modify or rewrite history.

## 6. Work in parallel with a clone

Continue from the lab above:

```sh
cd "$LAB"
bk clone example developer
cd developer
bk parent
bk edit PROJECT.md
printf '\nDeveloper change.\n' >> PROJECT.md
bk delta -y'Add developer change' PROJECT.md
bk pending
bk commit -y'Improve documentation'
bk changes -aL
bk push
```

The parent is the source repository recorded by cloning. Inspect it before
sending work; explicit remote URLs can override it for one operation.
If the parent has new changes, push can refuse until your clone has pulled
and reconciled them.

```sh
bk changes -aR
bk pull
bk status
bk changes -aL
```

Use `bk push` only after review, successful tests and authorization. The
example writes only to the local lab parent.

## 7. Conflict resolution

When pull cannot merge automatically, do not delete the RESYNC directory or
lock files. Inspect `bk status`, `bk conflicts -v` and the pull diagnostics.
Use `bk resolve` interactively, review merged contents and test the result.
Check `bk help resolve` before selecting a noninteractive or GUI option.
For example:

```sh
bk conflicts -v
bk resolve
bk status
bk pending
```

Run these commands only when an actual merge is awaiting resolution. A failed
merge is not necessarily an applied changeset. Do not commit unrelated work
until the merge state is understood. See `bk help abort` and `bk help unpull`
for distinct historical recovery operations; read their limitations and
preserve a snapshot before using either. Never apply them blindly to a shared
repository.

## 8. Tag a release and reproduce it

From a clean lab repository with all intended work committed:

```sh
cd "$LAB/example"
bk status
bk pending
bk tag Release_1
bk tags
cd "$LAB"
bk clone -rRelease_1 example release-test
cd release-test
bk changes
bk cat PROJECT.md
```

A tag can be moved by reusing its name, so publish a policy that release tags
are not reassigned. Record the changeset identity, release configuration,
and artifact checksums independently. A tag in a partial nested collection
does not ensure that all component data is available.

## 9. Undoing uncommitted edits

`bk unedit FILE` discards the checkout and all unrecorded changes to that
file. Copy valuable work somewhere outside the repository first. It is not
a general undo command for committed history. Before considering a revert of
published changes, make a reviewed corrective changeset in a clone instead
of rewriting the shared history.

Use `bk help clean`, `bk help unedit` and `bk help undo` to distinguish these
operations. Treat destructive commands and forced flags as administrative
tools, not routine development steps.

## 10. GUI and troubleshooting

The Tcl/Tk frontend provides help and interactive check-in tools:

```sh
bk helptool
bk citool
```

Use in a graphical session with a verified, matched Tcl/Tk runtime. For
portable Windows, keep the full archive structure together. A successful
CLI check does not validate Tk or a graphical installer.

If a command fails, record version, OS, repository type, working directory,
exact command, parent URL (redact credentials), config and complete error.
Do not publish private repository contents or credentials in issue reports.

## References and validation scope

Read the corresponding in-tree manuals at the reviewed revision:
[setup](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-setup.1),
[new](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-new.1),
[delta](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-delta.1),
[commit](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-commit.1),
[clone](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-clone.1),
[tag](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-tag.1)
and the [pull/push regression](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/src/t/t.pull-push).
Commands were checked against documentation/test sources; this complete
tutorial was not executed against a built BitKeeper binary.
