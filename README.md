# BitKeeper

BitKeeper is a distributed version control system. Work in a local repository,
record related edits as a changeset, and exchange changes with other repositories
using `bk pull` and `bk push`. Nested repositories let a product track a set of
independently versioned components.

## Install BitKeeper

The `master` branch tracks the current stable snapshot of this fork.
Use the instructions shipped with your checkout. The `build/deps` branch
contains ongoing development.

| Platform | Installation path |
| --- | --- |
| [FreeBSD 15](doc/installation.md#freebsd-15) | Build a local package with `gmake package-pkg` and install it with `pkg`. |
| [Debian 13 (trixie)](doc/installation.md#debian-13-trixie) | Build a local package with `make package-deb` and install it with APT. |
| [Windows](doc/installation.md#windows-preview) | Extract the native GUI preview ZIP for your architecture. |
| [Other systems](doc/installation.md#other-systems) | Check the toolchain requirements and test a staged build. |

The Unix packages are unsigned local builds. To try the CLI without changing
system directories, [stage a build](doc/installation.md#test-without-installing).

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
[third-party license inventory](vendor/LICENSES.md).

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
