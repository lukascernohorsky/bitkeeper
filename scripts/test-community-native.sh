#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Only used in a fresh container with the read-only CI inputs mounted at /test.
set -eu
test -f /.dockerenv
test -d /test/input
test ! -e /usr/bin/bk
profile=${BK_COMMUNITY_PROFILE:-cli}
case "$1:$profile" in
    alpine:cli|alpine:cli-only|alpine:gui-native|gentoo:cli|gentoo:cli-only|portage:cli|portage:cli-only|gentoo:gui-native|portage:gui-native) ;;
    *) echo "Unsupported community package profile" >&2; exit 2 ;;
esac
export BK_COMMUNITY_PROFILE="$profile"
mkdir -p /out
case "$1" in
alpine)
    set -- tcl
    if [ "$profile" = cli ] || [ "$profile" = gui-native ]; then set -- "$@" tk; fi
    if [ "$profile" = gui-native ]; then
        # Alpine native X server and fonts are test-only.
        set -- "$@" xvfb-run font-dejavu
    fi
    apk add --no-cache build-base bash perl git pkgconf gperf groff ghostscript \
        bison flex file openssl-dev pcre2-dev lz4-dev zlib-dev tar xz coreutils \
        "$@" diffutils patch gzip findutils linux-headers
    if [ "$profile" = cli-only ]; then
        if apk info -e tk || command -v wish >/dev/null 2>&1; then exit 1; fi
    fi
    if [ "$profile" = gui-native ]; then
        command -v xvfb-run >/dev/null
        command -v Xvfb >/dev/null
        apk info -e tcl
        apk info -e tk
    fi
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
    apk info -e "$pkgname"
    if [ "$profile" = cli-only ]; then
        test "$pkgname" = bitkeeper-cli
        if apk info -e tk || command -v wish >/dev/null 2>&1; then exit 1; fi
        apk info -R "$pkgname" > /tmp/bitkeeper-cli-dependencies
        cat /tmp/bitkeeper-cli-dependencies
        grep -Fxq '!bitkeeper' /tmp/bitkeeper-cli-dependencies
        grep -Eq '^tcl(>=8\.6)?$' /tmp/bitkeeper-cli-dependencies
        if grep -Ei '(^tk([[:space:]<=>]|$)|^so:libtk)' /tmp/bitkeeper-cli-dependencies; then exit 1; fi
        sh /test/scripts/check-package-runtime-profile.sh cli /usr/lib/bitkeeper /usr/share/bitkeeper
    else
        test "$pkgname" = bitkeeper
        if [ "$profile" = gui-native ]; then
            apk info -R "$pkgname" > /tmp/bitkeeper-gui-dependencies
            cat /tmp/bitkeeper-gui-dependencies
            sh /test/scripts/check-alpine-gui-profile.sh /tmp/bitkeeper-gui-dependencies
            sh /test/scripts/check-package-runtime-profile.sh gui /usr/lib/bitkeeper /usr/share/bitkeeper
        fi
    fi
    su -s /bin/sh -c "BK_COMMUNITY_PROFILE=$profile sh /test/scripts/test-community-installed.sh alpine" bkci
    apk del --no-network "$pkgname"
    if [ "$profile" = cli-only ] || [ "$profile" = gui-native ]; then
        if apk info -e "$pkgname"; then exit 1; fi
        for path in /usr/lib/bitkeeper/bk /usr/lib/bitkeeper/gui /usr/share/bitkeeper/gui; do
            test ! -e "$path" && test ! -L "$path"
        done
        if [ "$profile" = gui-native ]; then
            echo 'PASS: native Alpine default GUI APK, repository and uninstall'
        else
            echo 'PASS: native Alpine CLI APK without Tk, local repository and uninstall'
        fi
    fi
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
    if [ "$profile" = cli-only ]; then
        mkdir -p /etc/portage/package.use
        printf '%s -tk\n' "$atom" > /etc/portage/package.use/bitkeeper-local
    fi
    emerge --oneshot --getbinpkg --onlydeps "$atom"
    if [ "$profile" = gui-native ]; then
        # Do not force the package's USE flag: qualify the default +tk
        # recipe. Xvfb and fonts are test-only, inside this container.
        mkdir -p /etc/portage/package.use
        printf '%s\n' 'x11-base/xorg-server xvfb' > /etc/portage/package.use/bitkeeper-gui-test
        emerge --oneshot --getbinpkg x11-misc/xvfb-run media-fonts/dejavu
        command -v xvfb-run >/dev/null
        command -v Xvfb >/dev/null
        portageq has_version / '>=dev-lang/tcl-8.6'
        portageq has_version / '>=dev-lang/tk-8.6'
    fi
    check_no_tk() {
        for pkg in /var/db/pkg/dev-lang/tk-*; do
            test ! -d "$pkg" || return 1
        done
        ! command -v wish >/dev/null 2>&1
    }
    if [ "$profile" = cli-only ]; then check_no_tk; fi
    export BK_NONET=YES PKGDIR=/var/tmp/bitkeeper-packages
    FEATURES="test" emerge --oneshot --buildpkgonly --usepkg=n "$atom"
    find "$PKGDIR/dev-vcs" -type f -name 'bitkeeper-*.gpkg.tar' -exec cp {} /out/ \;
    set -- /out/bitkeeper-*.gpkg.tar
    test "$#" -eq 1 && test -s "$1" || exit 1
    emerge --oneshot --usepkgonly --binpkg-respect-use=y "$atom"
    if [ "$profile" = cli-only ]; then
        check_no_tk
        set -- /var/db/pkg/dev-vcs/bitkeeper-*/USE
        test "$#" -eq 1 && test -f "$1"
        if grep -Eq '(^|[[:space:]])tk([[:space:]]|$)' "$1"; then exit 1; fi
        sh /test/scripts/check-package-runtime-profile.sh cli /usr/libexec/bitkeeper /usr/share/bitkeeper
    elif [ "$profile" = gui-native ]; then
        set -- /var/db/pkg/dev-vcs/bitkeeper-*
        test "$#" -eq 1 && test -d "$1"
        sh /test/scripts/check-gentoo-gui-profile.sh "$1"
        sh /test/scripts/check-package-runtime-profile.sh gui /usr/libexec/bitkeeper /usr/share/bitkeeper
    fi
    useradd -m bkci
    su -s /bin/sh -c "BK_COMMUNITY_PROFILE=$profile sh /test/scripts/test-community-installed.sh" bkci
    emerge --unmerge dev-vcs/bitkeeper
    if [ "$profile" = cli-only ] || [ "$profile" = gui-native ]; then
        for path in /usr/libexec/bitkeeper/bk /usr/libexec/bitkeeper/gui /usr/share/bitkeeper/gui; do
            test ! -e "$path" && test ! -L "$path"
        done
        if [ "$profile" = gui-native ]; then
            echo 'PASS: native Gentoo default GUI gpkg, repository and uninstall'
        else
            echo 'PASS: native Gentoo CLI gpkg without Tk, local repository and uninstall'
        fi
    fi
    ;;
*) exit 2 ;;
esac
test ! -e /usr/bin/bk
test ! -L /usr/bin/bk
cd /out
sha256sum bitkeeper-* > SHA256SUMS
