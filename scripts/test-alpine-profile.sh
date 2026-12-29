#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Real recipe rendering from a committed inert source archive, and actual
# profile function execution with inert configure/make/stage fixtures.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
repo="$tmp/repo"
mkdir -p "$repo/scripts" "$repo/packaging/alpine"
for script in package-community.sh dist.sh snapshot-version.sh verify-source-archive.sh package-publish-dir.sh check-package-runtime-profile.sh; do
    cp "$root/scripts/$script" "$repo/scripts/"
done
cp "$root/packaging/VERSION" "$repo/packaging/"
cp "$root/packaging/alpine/APKBUILD.in" "$repo/packaging/alpine/"
cd "$repo"
git init -q
git add scripts packaging
git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm fixture
commit=$(git rev-parse HEAD)
for target in alpine alpine-cli; do
    out=$(sh scripts/package-community.sh "$target")
    test "$out" = "build/$target/$commit"
    if sh scripts/package-community.sh "$target"; then echo 'duplicate output published' >&2; exit 1; fi
    (
        cd "$out"
        srcdir=$PWD/src
        mkdir "$srcdir"
        . ./APKBUILD
        printf '%s\n' "$sha512sums" | sha512sum -c -
        test "$(printf '%s\n' "$source" | wc -w)" -eq 1
        if [ "$target" = alpine-cli ]; then
            test "$pkgname" = bitkeeper-cli
            test "$depends" = '!bitkeeper tcl>=8.6 diffutils patch gzip'
            profile=cli
        else
            test "$pkgname" = bitkeeper
            test "$depends" = 'tcl>=8.6 tk>=8.6 diffutils patch gzip'
            profile=gui
        fi
        tar -xzf "$source" -C "$srcdir"
        cd "$builddir"
        default_prepare() { test -f .bk-source-revision; }
        prepare
        cat > configure <<'CONFIG'
#!/bin/sh
set -eu
printf '%s\n' "$@" > configure-arguments
CONFIG
        chmod +x configure
        build
        printf '%s\n' --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system > expected
        if [ "$profile" = cli ]; then printf '%s\n' --disable-gui --with-tcl=system >> expected; fi
        cmp expected configure-arguments
        make() {
            if [ "$#" -eq 1 ] && [ "$1" = test-build ]; then return 0; fi
            test "$#" -eq 2 && test "$1" = install && test "$2" = "DESTDIR=$pkgdir" || return 1
            mkdir -p "$pkgdir/usr/bin" "$pkgdir/usr/lib/bitkeeper" "$pkgdir/usr/share/bitkeeper"
            printf 'inert fixture\n' > "$pkgdir/usr/lib/bitkeeper/bk"
            chmod +x "$pkgdir/usr/lib/bitkeeper/bk"
            if [ "$stage" != no-entry ]; then
                ln -s ../lib/bitkeeper/bk "$pkgdir/usr/bin/bk"
            fi
            printf 'inert help\n' > "$pkgdir/usr/share/bitkeeper/bkhelp.txt"
            if [ "$stage" = gui ]; then
                mkdir -p "$pkgdir/usr/share/bitkeeper/gui/lib" "$pkgdir/usr/share/bitkeeper/gui/images"
                printf 'inert\n' > "$pkgdir/usr/share/bitkeeper/gui/lib/citool"
                printf 'inert\n' > "$pkgdir/usr/share/bitkeeper/gui/images/bklogo.gif"
                ln -s ../../share/bitkeeper/gui "$pkgdir/usr/lib/bitkeeper/gui"
            elif [ "$stage" = runtime ]; then
                mkdir "$pkgdir/usr/lib/bitkeeper/runtime"
            fi
        }
        check
        for stage in gui cli runtime no-entry; do
            pkgdir="$tmp/stage-$target-$stage"
            if [ "$stage" = "$profile" ]; then
                (package)
            else
                if (package); then echo "Invalid stage accepted: $profile/$stage" >&2; exit 1; fi
            fi
        done
        echo "PASS: actual rendered $target recipe, checksum, configure and four stage profiles"
    )
done
