# DOC-07 — Nested repositories and components

Design and laboratory workflow for BitKeeper nested collections, with a
proposed MINIX 3 project layout. Command syntax is based on stable revision
`74f05bd83ff89b6ccce2108f8ba225bad934917a` (2026-12-19).
This example is independent of the actual MINIX source repository and does
not migrate any existing data. The complete lab has not been run.

## 1. Product versus component

A nested collection consists of a product repository recording a coherent
collection of component repository revisions. Components carry their own
file histories and changesets. A product changeset records the component
state alongside its own files. Reproducing a product revision requires
the relevant component histories and, where used, BAM content.

The original BitKeeper nested design note recommends keeping the product
small and moving substantive source into detachable components. This makes
components easier to reuse or detach into standalone clones. A nested product
is not simply a set of untracked directories or Git submodules.

```text
minix-product/                   Product: build orchestration, licenses,
|                               release metadata and policy
|-- kernel/                      Component: kernel
|-- boot/                        Component: bootloader and boot assets
|-- servers/                     Component: microkernel services
|-- userland/                    Component: imported/maintained userland
|-- tools/                       Component: build/host tooling
|-- tests/                       Component: integration tests
+-- docs/                        Component: user/developer documentation
```

This is a candidate design, not an assertion that MINIX already uses this
layout. Choose boundaries based on build dependencies, upstream attribution,
independent development, release compatibility and atomic integration needs.
Keep file paths and component names stable. If the current source layout
requires shared include paths or toolchain bootstrapping, adapt the build
or choose different boundaries before migration.

## 2. Create a disposable product

Run as a normal user in a POSIX shell:

```sh
LAB=$(mktemp -d)
cd "$LAB"
bk setup -P minix-product
cd minix-product
bk repotype
bk portal .
bk status
```

The expected repository type is product. The portal designation identifies
the authoritative attachment/port location; there should be only one portal
for a given family of clones. Use a disposable portal here. In production,
reserve portal administration for the integration maintainer.

Create sample components from the product root:

```sh
bk setup kernel
bk setup boot
bk setup userland
bk comps
bk here
bk status
```

Running setup inside a product normally creates a component. The -C option
can defer the creation's product commit when batching multiple operations;
this example uses the normal behavior. Check for pending work explicitly
and commit it if required. Do not mix the example with real projects.

Inspect repository roots and identities:

```sh
cd kernel
bk repotype
bk root
bk root -S
bk id
bk id -S
cd ..
bk comps -k
```

In a component, root normally identifies the overall product; -S selects
the component. The package identity differs from the identity of an individual
repository clone; record both when comparing recovery or migration results.

## 3. Record work in a component, then integrate

Create minimal demonstration data:

```sh
cd "$LAB/minix-product/kernel"
printf 'kernel example\n' > README.txt
bk new README.txt
bk pending -S
bk commit -S -y'Initialize kernel component'
cd ..
bk status
bk pending
bk commit -y'Integrate kernel component changeset'
bk changes
```

The regression suite demonstrates the -S component commit followed by a
commit in the product root. Review the actual pending changes before committing.
Do not assume component-local changes automatically constitute a new product
release.

Repeat in boot or userland as needed, and commit all desired product changes
only after reviewing and testing their compatible versions.

## 4. Attach an existing repository

The product portal can attach an already existing standalone repository.
For a separate lab example:

```sh
cd "$LAB"
bk setup tools-standalone
cd tools-standalone
printf 'Tooling example\n' > README.txt
bk new README.txt
bk commit -y'Initialize tooling'
cd "$LAB/minix-product"
bk attach "$LAB/tools-standalone" tools
bk comps
bk status
```

This clones the standalone repository into the product; verify the resulting
history and component name before using the product. Do not delete the source.
Use -C only when intentionally combining the attach event with other pending
product changes. The destination directory and source/target identities
matter; inspect `bk help attach` for current restrictions.

## 5. Component groups (aliases)

Create aliases in the authoritative portal for common developer workflows.

```sh
cd "$LAB/minix-product"
bk alias new BOOT ./kernel ./boot
bk alias new BUILD_OS ./kernel ./boot ./userland ./tools
bk alias
bk alias BOOT
bk comps -sBOOT
```

Alias names use letters, digits and underscores, beginning with a letter.
Path arguments are explicit (./component); plain identifiers can name other
aliases. The alias database is version-controlled; modifications normally
create a product changeset unless -C is used.

Reserved aliases:

| Alias | Meaning |
| --- | --- |
| PRODUCT | Product only |
| ALL | All components plus product; requires availability |
| HERE | Locally populated selection |
| THERE | Source-side populated selection |

For a release mirror use ALL with verification, not THERE or an arbitrary
developer alias.

## 6. Selective clone and populate

```sh
cd "$LAB"
bk clone -sBOOT minix-product boot-dev
cd boot-dev
bk here
bk comps -h
bk comps -m
bk here check
```

The worktree contains the selected populated components, not every component
in the product definition. A missing component is not automatically data loss.
Inspect the aliases and available source locations.

```sh
bk populate ./userland
bk comps -h
bk here
```

The -@ URL option can designate a known source location if the normal one is
unavailable:

```sh
bk populate -@"$LAB/minix-product" ./tools
bk comps -h
```

Only after confirming no local-only work and that a complete matching copy
exists elsewhere, remove an explicitly populated component from a disposable
clone:

```sh
bk status
bk pending
bk unpopulate ./userland
bk comps -m
```

BitKeeper checks whether local work would be lost and whether another source
contains the component. Never force unpopulate simply to save disk space.
A component implied by an alias may not be individually removable; read the
here manual and adjust the selection deliberately. Do not remove directories
with rm instead of managing the set through BitKeeper.

## 7. Detach and reuse a component

Detach creates a standalone clone of a component; it is not equivalent to
removing that component from the product.

```sh
cd "$LAB/minix-product"
bk detach kernel "$LAB/kernel-standalone"
cd "$LAB/kernel-standalone"
bk repotype
bk changes
```

Keep the original product unchanged. Verify the detached repository and
identity/history before any plan to reattach or distribute it. Attachment to
a different product has integration and identity implications; never assume
a standalone copy can be freely synchronized with arbitrary product history.

## 8. Gate, portal and integration policy

- Portal: one authoritative place for external attaches and component porting.
- Gate: a collection whose recorded changesets and populated components are
  treated as durable development inputs. History-removal operations are
  restricted.
- Developer clone: temporary working collection, possibly sparse; not a backup.
- Release mirror: full population, durable storage, verified BAM content and
  recorded product release identity.

When setting up a real integration repository, evaluate `bk gate .` and
`bk portal .` only with the maintainer's approval. Query status without the
dot. Never mark multiple unrelated clones as portals or remove gate protection
as a routine workaround. In a sparse clone, accepting a push/pull does not
prove that all component data exists on the receiving side.

## 9. Product release and reproducibility

Before labeling a release:

1. Finish component commits and integrate the intended product changeset.
2. Use a complete collection, inspect `bk comps -m`, aliases and pending state.
3. Validate component compatibility, build and run integration tests.
4. Check repository consistency on a disposable complete copy, and verify
   BAM data where applicable.
5. Tag the reviewed product changeset and preserve the exact release metadata
   and artifact checksums. Treat release tags as immutable by team policy.

Example release lab, from the product root after successful review:

```sh
cd "$LAB/minix-product"
bk status
bk pending
bk comps -m
bk tag MINIX_Test_1
cd "$LAB"
bk clone -sALL -rMINIX_Test_1 minix-product release-test
cd release-test
bk comps -h
bk comps -m
bk changes
```

ASSERT: all required components are available before accepting the source
snapshot; the tag alone is not proof of a complete source artifact.

## 10. Adopt for MINIX 3

Use a separate test migration, not the live minix3_upgrade repository. Record
source Git revisions and provenance, choose whether to preserve full imported
history or import a reviewed baseline, and verify licenses, build, boot and
regressions against the original state. Importing/migrating history is a
separate DOC-09 task; this document does not promise lossless Git conversion.

Suggested acceptance: component-only builds where supported, full product
build, clean full release clone, sparse clone then populate, component
checkout/commit and product integration, pull/push through SSH, isolated
backup/restore, and MINIX boot/regression checks.

## References

[setup](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-setup.1),
[attach](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-attach.1),
[detach](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-detach.1),
[alias](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-alias.1),
[here/populate](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-here.1),
[gate](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-gate.1),
[portal](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-portal.1),
[nested setup test](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/src/t/t.nested-setup),
[nested population test](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/src/t/t.nested-populate),
[original design note](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/README.nested).
