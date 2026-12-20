# BitKeeper

BitKeeper is a distributed version control system. Work in a local repository,
record related edits as a changeset, and exchange changes with other repositories
using `bk pull` and `bk push`. Nested repositories let a product track a set of
independently versioned components.

## Install BitKeeper

The `master` branch tracks the current stable snapshot of this fork.
Use the instructions shipped with your checkout. The `build/deps` branch
contains ongoing development.

| Platform | Installation and build guide |
| --- | --- |
| [FreeBSD 15](doc/platforms/freebsd.md) | Install a CI package or build a local pkg with Tcl/Tk 8.6 or 9.1. |
| [Debian 13](doc/platforms/debian.md) | Install the AMD64 package, build a DEB or test a staged tree. |
| [Windows](doc/platforms/windows.md) | Run the x64, x86 or ARM64 GUI preview or build on x64. |
| [Other Unix systems](doc/platforms/other-unix.md) | Try a user installation on macOS, other BSDs, Ubuntu or Fedora. |
| [Cross compilation](doc/platforms/cross.md) | Build for Linux ARM64 or FreeBSD AMD64 on Linux AMD64. |

See the [installation overview](doc/installation.md) for snapshot selection
and a CLI test without system changes. Unix CI packages are unsigned.

For a comparison of native packages, Windows previews and support limits,
see the [platform installation guide](doc/installation-guide.md). The
platform pages above describe the stable snapshot identified in each guide.

## First steps

After installation, run these commands from a terminal. In the Windows
preview directory, replace `bk` with `.\bk.exe` in PowerShell.

```sh
bk version
bk help bk
bk helptopics
```

To create a repository, choose a new directory in a writable location.
Run `bk help setup` to review the configuration options first.

```sh
bk setup my-project
cd my-project
bk status
```

Use `bk help commit` to learn how to record changes. With Tk and a graphical
display available, `bk helptool` opens the help browser.

## Documentation and development

- [Documentation map](doc/documentation-status.md) distinguishes current instructions from historical material.
- [User guide](doc/user-guide.md), [server administration](doc/server-administration.md) and [backup and recovery](doc/backup-recovery.md) cover daily tasks.
- [Development guide](doc/development-guide.md) covers build architecture, dependency policy and CI review.
- [Build from source and run regressions](doc/building.md) covers dependency selection, independent builds and tests.
- [Package recipes](packaging/README.md) describe staging, package metadata and reproducibility.
- [External sources](vendor/README.md) explains how to verify archives for offline builds.
- [Portability notes](doc/build-portability.md) record cross builds and earlier migration steps.
- [Development notes](src/Notes/README.md) and [nested repository lessons](README.nested) provide design background.
- [Historical release notes](RELEASE-NOTES.md) describe earlier upstream versions.

[Report an issue](https://github.com/lukascernohorsky/bitkeeper/issues)
with your OS, architecture, revision, reproduction steps and expected result.
Keep related changes in one pull request and explain why they belong together,
how you tested them and which platforms remain untested.

## License

See the [Apache 2.0 license](LICENSE), [notices](NOTICE) and
[third-party license inventory](vendor/LICENSES.md). Preserve the project
NOTICE and the separate notices and license texts for bundled components.
Review unresolved distribution questions in the inventory before release.

## Project history

BitKeeper is the original distributed source control system.  Well,
sort of.  Larry wrote a semi-distributed source-control system back at
Sun (productized as Teamware) and Rick had a research system of sorts,
but for better or worse, BitKeeper was the first widely used distributed
source-control system.

The BitKeeper history needs to be written up but the short version
is that it happened because Larry wanted to help Linux not turn into
a bunch of splintered factions like 386BSD, FreeBSD, NetBSD, OpenBSD,
DragonFlyBSD, etc.  He saw that the problem was one of tooling. He built
a team and built BitKeeper so the kernel guys would have a reasonable
tool and no need to split up the team (the problem was that Linus refused
to use any source management system: "they all suck!" which wasn't bad
for him but really sucked for the downstream people who had to merge
everything by hand each time Linus released).

It took a couple years. Then the PowerPC people led by Cort Dougan took
a chance on early BK. A couple years later Linus moved to it and most of
the developers followed.  They stayed in it for three more years before
moving to Git because BitKeeper wasn't open source.
