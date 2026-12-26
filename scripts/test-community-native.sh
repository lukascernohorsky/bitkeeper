#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Only used in a fresh container with the read-only CI inputs mounted at /test.
set -eu
test -f /.dockerenv
test -d /test/input
test ! -e /usr/bin/bk
mkdir -p /out
case "$1" in
alpine)
    apk add --no-cache build-base bash perl git pkgconf gperf groff ghostscript \
        bison flex file openssl-dev pcre2-dev lz4-dev zlib-dev tar xz coreutils \
        tcl tk diffutils patch gzip findutils linux-headers
    adduser -D bkci
    cp -R /test/input /home/bkci/port
    chown -R bkci:bkci /home/bkci/port
    su -s /bin/sh -c 'cd /home/bkci/port && sh -eu' bkci <<'BUILD'
startdir=$PWD
srcdir=$PWD/src
pkgdir=$PWD/stage
mkdir "$srcdir" "$pkgdir"
. ./APKBUILD
printf '%s\n' "$sha512sums" | sha512sum -c -
set -- bitkeeper-*-core.tar.gz
test "$#" -eq 1
tar -xzf "$1" -C "$srcdir"
cd "$builddir"
# There are no patches in this local recipe. The build remains offline.
default_prepare() { test -f .bk-source-revision; }
export MAKEFLAGS=-j2 BK_NONET=YES
prepare
build
check
package
test ! -e "$pkgdir/usr/share/licenses/bitkeeper/libtommath"
test ! -e "$pkgdir/usr/share/licenses/bitkeeper/libtomcrypt"
BUILD
    cd /home/bkci/port
    srcdir=$PWD/src
    . ./APKBUILD
    chown -R root:root stage
    file="/out/$pkgname-$pkgver-r$pkgrel.apk"
    apk mkpkg --files "$PWD/stage" --output "$file" \
        --info "name:$pkgname" --info "version:$pkgver-r$pkgrel" \
        --info "arch:$arch" --info "license:$license" --info "url:$url" \
        --info "description:$pkgdesc" --info "depends:$depends libcrypto3 lz4-libs pcre2 zlib"
    apk add --no-network --allow-untrusted "$file"
    apk info -e bitkeeper
    su -s /bin/sh -c 'sh /test/scripts/test-community-installed.sh' bkci
    apk del --no-network bitkeeper
    ;;
gentoo)
    # Load Portage settings in Bash, including the stage's compiler PATH.
    exec /bin/bash -e /test/scripts/test-community-native.sh portage
    ;;
portage)
    set +e
    . /etc/profile
    set -eu
    test -f /var/db/repos/gentoo/profiles/repo_name
    mkdir -p /etc/portage/repos.conf
    cp -R /test/input/overlay /var/db/repos/bitkeeper-local
    cat >/etc/portage/repos.conf/bitkeeper-local.conf <<'REPO'
[bitkeeper-local]
location = /var/db/repos/bitkeeper-local
auto-sync = no
REPO
    distdir=$(portageq envvar DISTDIR)
    test -n "$distdir"
    mkdir -p "$distdir"
    cp /test/input/distfiles/* "$distdir/"
    export MAKEOPTS=-j2
    atom=dev-vcs/bitkeeper::bitkeeper-local
    mkdir -p /etc/portage/package.accept_keywords
    echo "$atom ~amd64" >> /etc/portage/package.accept_keywords/bitkeeper-local
    emerge --oneshot --getbinpkg --onlydeps "$atom"
    export BK_NONET=YES PKGDIR=/var/tmp/bitkeeper-packages
    FEATURES="test" emerge --oneshot --buildpkgonly --usepkg=n "$atom"
    find "$PKGDIR/dev-vcs" -type f -name 'bitkeeper-*.gpkg.tar' -exec cp {} /out/ \;
    set -- /out/bitkeeper-*.gpkg.tar
    test "$#" -eq 1 && test -s "$1" || exit 1
    emerge --oneshot --usepkgonly "$atom"
    useradd -m bkci
    su -s /bin/sh -c 'sh /test/scripts/test-community-installed.sh' bkci
    emerge --unmerge dev-vcs/bitkeeper
    ;;
*) exit 2 ;;
esac
test ! -e /usr/bin/bk
test ! -L /usr/bin/bk
cd /out
sha256sum bitkeeper-* > SHA256SUMS
