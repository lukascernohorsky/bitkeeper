#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Shared native test steps, for both clean containers and ephemeral hosts.
# Build and installed smoke run as an ordinary user; no sudo in this script.
set -eu
export LC_ALL=C BK_NONET=YES
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
mode=${1:-}
case "$mode" in
    build)
        [ "$#" -eq 2 ] || exit 2
        test "$(id -u)" -ne 0
        test "$(git rev-parse HEAD)" = "$2"
        git rev-parse HEAD
        git rev-parse 'HEAD^{tree}'
        export DEB_BUILD_PROFILES=nogui
        dpkg-checkbuilddeps -Pnogui packaging/debian/control
        sh scripts/test-debian-cli-profile.sh
        make package-deb
        set -- build/packages/bitkeeper_*.deb
        test "$#" -eq 1 && test -f "$1"
        sh scripts/check-debian-cli-profile.sh "$1" amd64
        ;;
    absent)
        [ "$#" -eq 1 ] || exit 2
        # A failed or unavailable package database is not proof of absence.
        test "$(dpkg-query -W -f='${db:Status-Status}' dpkg)" = installed
        if status=$(dpkg-query -W -f='${db:Status-Status}' bitkeeper 2>/dev/null); then
            :
        else
            [ "$?" -eq 1 ] || exit 1
            status=
        fi
        case "$status" in ''|not-installed|config-files) ;; *)
            echo "Existing BitKeeper package state: $status" >&2; exit 1;;
        esac
        for path in /usr/bin/bk /usr/lib/bitkeeper/bk /usr/lib/bitkeeper/runtime \
            /usr/lib/bitkeeper/gui /usr/share/bitkeeper/gui; do
            test ! -e "$path" && test ! -L "$path"
        done
        ;;
    installed)
        [ "$#" -eq 1 ] || exit 2
        test "$(id -u)" -ne 0
        test "$(dpkg-query -W -f='${db:Status-Status}' bitkeeper)" = installed
        sh scripts/check-package-runtime-profile.sh cli /usr/lib/bitkeeper /usr/share/bitkeeper
        work=$(mktemp -d)
        bk=/usr/bin/bk
        cleanup() {
            result=$?
            trap - 0 HUP INT TERM
            if [ -d "$work/repository" ]; then
                (cd "$work/repository"; "$bk" uniq_server --quit >/dev/null 2>&1 || :)
            fi
            rm -rf "$work" || result=1
            exit "$result"
        }
        trap cleanup 0
        trap 'exit 1' HUP INT TERM
        HOME="$work" BK_TEST_HOME="$work" BK_HOST=bkci.example.test
        export HOME BK_TEST_HOME BK_HOST
        sh scripts/smoke-installed.sh "$bk" cli-only /usr/lib/bitkeeper /usr/share/bitkeeper
        cd "$work"
        "$bk" setup -Fcheckout=get repository
        cd repository
        printf 'local CLI package test\n' > tracked
        "$bk" new -q tracked
        "$bk" commit -qycli-package-test
        "$bk" changes > history
        grep -q cli-package-test history
        test "$("$bk" get -p -r1.1 tracked)" = 'local CLI package test'
        echo 'PASS: installed native CLI package, Tcl and local repository roundtrip'
        ;;
    *) echo "usage: $0 build EXPECTED_SHA | installed | absent" >&2; exit 2;;
esac
