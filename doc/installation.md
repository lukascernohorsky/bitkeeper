# Installing BitKeeper

Choose the guide for the system where you will run BitKeeper.

| System | Ready to install | Build from source |
| --- | --- | --- |
| FreeBSD 15 | [AMD64 pkg](platforms/freebsd.md#install-a-prebuilt-package) | [Local package or staged tree](platforms/freebsd.md#build-locally) |
| Debian 13 | [AMD64 DEB](platforms/debian.md#install-the-amd64-package) | [Local package or staged tree](platforms/debian.md#build-from-a-checkout) |
| Windows | [GUI preview ZIP](platforms/windows.md#run-the-gui-preview) | [x64 with CI dependencies](platforms/windows.md#build-the-x64-cli-and-gui-from-source) |
| Other Unix systems | No verified package here | [Experimental user installation](platforms/other-unix.md) |

On Linux AMD64 you can also [cross-compile](platforms/cross.md) for Linux
ARM64 or FreeBSD AMD64. Start from the checkout below for either target.

## Choose a revision

The linked GitHub Actions downloads require sign-in and expire. They are
builds of `74f05bd8`. Check the architecture and dependencies before
installing. The Unix packages are unsigned. If you have an existing
installation, check `command -v bk` and its package owner first.

For current stable sources, clone master and enter the checkout. To match
the downloads exactly, also run the final command. Use a clean checkout
for each recipe. Package targets export committed files only.

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git switch --detach 74f05bd83ff89b6ccce2108f8ba225bad934917a
```

## Test without installing

Install the native build prerequisites in the linked guide and enter the checkout root.
Use a fresh checkout and run as a regular user. The example uses Debian's
GNU make. On FreeBSD use `gmake` for both commands and run
`export TCLSH=/usr/local/bin/tclsh8.6` before `./configure` if needed.

```sh
./configure --prefix=/usr/local --with-deps=system --disable-gui
make -j2
make install DESTDIR="$PWD/build/stage"
sh scripts/smoke-installed.sh "$PWD/build/stage/usr/local/bin/bk" cli
```

Look for `Installed interpreter smoke test passed.` The command lives under
`build/stage` and does not enter your shell's PATH. Keep the staged tree
together. A CLI-only build still needs Tcl. For a GUI build, omit
`--disable-gui`, use a matching Tk installation and run the smoke test
with `gui` on a working display.
