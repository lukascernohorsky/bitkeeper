# BitKeeper testing packages for Arch Linux

The first target is generic x86_64 with system libraries and Tcl/Tk 8.6
or newer. The recipe uses the same committed core archive as Debian.
It builds locally without a remote packaging service. There is no
publication, signing or AUR submission step.

## Prepare a snapshot

Use a reviewed commit on Linux with Git, Bash, GNU coreutils, tar and
gzip. Run the following in a fresh checkout as an ordinary user.

```bash
set -eu
commit=$(git rev-parse HEAD)
input=$(sh scripts/package-arch.sh)
test "$input" = "build/arch/$commit"
cd "$input"
cat PKGBUILD
sha256sum bitkeeper-*-core.tar.gz
```

The generator reads the committed template and creates a PKGBUILD and
local source archive. It refuses to overwrite a previous result. Move the
old directory aside to repeat a build. Snapshot versions include the UTC
commit time and abbreviated revision. The recipe checks the full embedded
Git revision and source epoch. Review the selected commit before running
makepkg. A digest generated from the same checkout only verifies consistency.

The recipe generator requires a successful SHA-256 command and exactly 64
lowercase hexadecimal digits from the copied archive. Missing required or
unresolved template fields stop preparation before publishing the directory.
The offline `scripts/test-package-recipe-outputs.sh` exercises both actual
generators with a small local Git fixture, without building either package.

## Build in a disposable Arch environment

Install the tools in a fresh, fully updated Arch VM or container.

```bash
sudo pacman -Syu --needed base-devel git gperf groff ghostscript perl \
  openssl-3 pcre2 lz4 zlib tcl tk diffutils patch gzip \
  xorg-server-xvfb xorg-xauth ttf-dejavu
```

In the generated directory use an unprivileged account with default
makepkg paths and a generic x86_64 compiler configuration. Keep the
archive next to PKGBUILD. No network download is required by the recipe.
The current rolling Arch repository uses `openssl` 4.x by default. This
recipe explicitly depends on the system `openssl-3` compatibility package
and selects its development metadata in `/usr/lib/openssl-3/pkgconfig`.
Neither an OpenSSL 4.x fallback nor a bundled crypto library is used; the
built executable must link to the system `libcrypto.so.3`.

```bash
makepkg --printsrcinfo > .SRCINFO
makepkg --verifysource
makepkg --cleanbuild --clean --noconfirm --nosign
```

The build phase runs `make prepare-install` as the ordinary user, including
all native GUI, help and image generation. The check phase runs
`make test-build` and compares the prepared image against the built
executable, help and complete GUI inventories. The fakeroot package phase
runs `make install-prepared` only to copy this already verified image into
pkgdir and preserves notices. It does not rerun generators under fakeroot. For a clean Arch chroot, install devtools
and run `extra-x86_64-build` from the generated directory. Keep the
resulting .SRCINFO and local archive together when reviewing the recipe.
Review the full bundled license inventory before public distribution.

## Verify the installed package

Use only a disposable system without an existing BitKeeper installation.
Run from the root of the same checkout with the default package output
directory. Adjust the archive path for a separate chroot output location.

```bash
set -eu
set -- build/arch/"$(git rev-parse HEAD)"/bitkeeper-[0-9]*-x86_64.pkg.tar.zst
test "$#" -eq 1
test -f "$1"
pacman -Qip "$1"
pacman -Qlp "$1"
sudo pacman -U "$1"
pacman -Qk bitkeeper
BK_NONET=YES xvfb-run -a sh scripts/smoke-installed.sh /usr/bin/bk gui
sudo pacman -R bitkeeper
test ! -e /usr/bin/bk
test ! -L /usr/bin/bk
```

The Arch Linux package workflow runs on relevant pull requests and
supports manual dispatch once present on the default branch. It checks a
damaged archive, builds without signing and tests installation, Tcl/Tk,
repository operations and removal before retaining a testing artifact.
Review package metadata, including packager identity, before sharing
local results. Keep credentials and build logs out of the input directory.

## Derivative validation

| System | Build environment | Verification |
| --- | --- | --- |
| EndeavourOS | Start with the generic Arch artifact on an updated VM. | Check dependency resolution, installation, CLI, GUI, and removal. Rebuild locally on a mismatch. |
| Manjaro | Regenerate from the same commit in a clean VM on the intended Manjaro branch. Use its own package repositories. | Record the branch and library versions. Run the complete installation test with the native result. |
| CachyOS | Start with the generic x86_64 artifact. Keep any CPU-specific local rebuild separate. | Verify on the intended CPU and repository set. Record any custom compiler flags. |

Each derivative needs its own test result. Avoid mixing repositories,
disabling package verification or using partial upgrades to force a build.
The current CI only covers Arch Linux x86_64. Integration with OBS is deferred.

The opt-in `tests/bitkeeper-arch-gui-*` workflow qualifies the regular
GUI package using the actual committed source archive and an unprivileged
makepkg build. It verifies the native OS and checkout, the mandatory
Tcl/Tk >= 8.6 and OpenSSL 3 compatibility package in the actual
`.PKGINFO`, the complete installed tree (`pacman -Qkk`), absence of a
private runtime, and installed Diff and Check In in a local repository.
A private copy of the pacman configuration removes only `NoExtract`
omissions for this test; package verification and signature settings
are unchanged. Removal of the GUI and executable paths is checked.
`sh scripts/test-arch-gui-profile.sh` exercises the metadata check with
inert fixtures; it is not evidence of a native package build.

References
- https://man.archlinux.org/man/makepkg.8.en
- https://man.archlinux.org/man/PKGBUILD.5.en
- https://wiki.archlinux.org/title/DeveloperWiki:Building_in_a_clean_chroot

## Optional command-line-only package

The default recipe and GUI package remain `bitkeeper`. To prepare the
independent `bitkeeper-cli` package from the same committed source archive:

```sh
input=$(sh scripts/package-arch.sh cli)
cd "$input"  # build/arch-cli/<full commit>
makepkg --printsrcinfo > .SRCINFO
makepkg --verifysource
makepkg --cleanbuild --clean --noconfirm --nosign
```

In a clean Arch VM/container install the system build tools above but omit
`tk`, `xorg-server-xvfb`, `xorg-xauth` and `ttf-dejavu`. Tcl >= 8.6 and the
system `openssl-3` compatibility package remain required. The CLI recipe
uses `--disable-gui --with-tcl=system`, preserves the same verified
unprivileged prepared-image/copy-only fakeroot installation path, and
ensures that neither GUI assets nor a private runtime are staged.
The CLI conflicts with `bitkeeper` because they own the same CLI paths;
install only one variant. This is an unsigned local test package, not an
AUR publication. In a disposable Arch installation, install the resulting
`bitkeeper-cli-*.pkg.tar.zst` with pacman and check the local CLI:

```sh
sh scripts/check-package-runtime-profile.sh cli /usr/lib/bitkeeper /usr/share/bitkeeper
BK_NONET=YES sh scripts/smoke-installed.sh /usr/bin/bk cli-only /usr/lib/bitkeeper /usr/share/bitkeeper
```

The `Native Arch CLI package` workflow checks both generated metadata
profiles, verifies the source archive, builds and installs only the CLI
package, confirms real Tcl and no Tk/Wish, exercises a local repository
and uninstalls it. Native qualification requires a successful actual run.

Native CI #1 built the CLI and its metadata and verified the prepared
image, but the minimal container omitted `/usr/share/doc` and
`/usr/share/man` during installation, so `pacman -Qkk` rejected it. The
full-install test now uses a private pacman configuration with only
`NoExtract` omissions removed (see the [pacman.conf manual](https://man.archlinux.org/man/core/pacman/pacman.conf.5.en));
all package integrity, signature settings and repositories are retained.
It still requires the complete `-Qkk` check, not a skipped warning.
