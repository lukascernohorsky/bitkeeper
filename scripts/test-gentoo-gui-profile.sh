#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inert metadata fixtures; no package installation or GUI execution.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
check="$root/scripts/check-gentoo-gui-profile.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
mkdir "$tmp/valid"
printf '%s\n' 'abi_x86_64 tk' > "$tmp/valid/USE"
printf '%s\n' 'bitkeeper-local' > "$tmp/valid/repository"
printf '%s\n' 'dev-libs/openssl:0/3 >=dev-lang/tcl-8.6 tk? ( >=dev-lang/tk-8.6 )' > "$tmp/valid/RDEPEND"
sh "$check" "$tmp/valid"
reject() {
    if sh "$check" "$tmp/case" >/dev/null 2>&1; then
        echo "Unexpected acceptance: $1" >&2; exit 1
    fi
    echo "PASS: rejects $1"
    rm -rf "$tmp/case"
}
for use in 'abi_x86_64' '-tk' 'tk -tk' 'tk tk' 'tkfoo'; do
    cp -R "$tmp/valid" "$tmp/case"
    printf '%s\n' "$use" > "$tmp/case/USE"
    reject "USE $use"
done
for dep in 'dev-libs/openssl:0/3 >=dev-lang/tcl-8.6' \
    'dev-libs/openssl:0/3 >=dev-lang/tcl-8.5 >=dev-lang/tk-8.6' \
    'dev-libs/openssl:0/3 >=dev-lang/tcl-8.6 >=dev-lang/tk-8.5' \
    'dev-libs/openssl:0/4 >=dev-lang/tcl-8.6 >=dev-lang/tk-8.6' \
    'dev-libs/openssl:0/3 >=dev-lang/tcl-8.6 || ( >=dev-lang/tk-8.6 dev-lang/tk )' \
    'dev-libs/openssl:0/3 >=dev-lang/tcl-8.6 !tk? ( >=dev-lang/tk-8.6 )' \
    'dev-libs/openssl:0/3 >=dev-lang/tcl-8.6 optional? ( >=dev-lang/tk-8.6 )' \
    'dev-libs/openssl:0/3 >=dev-lang/tcl-8.6 >=dev-lang/tk-8.6-extra'; do
    cp -R "$tmp/valid" "$tmp/case"
    printf '%s\n' "$dep" > "$tmp/case/RDEPEND"
    reject "$dep"
done
for invalid in wrong-repo missing empty symlink; do
    cp -R "$tmp/valid" "$tmp/case"
    case "$invalid" in
        wrong-repo) printf '%s\n' gentoo > "$tmp/case/repository" ;;
        missing) rm "$tmp/case/USE" ;;
        empty) : > "$tmp/case/RDEPEND" ;;
        symlink) rm "$tmp/case/repository"; ln -s "$tmp/valid/repository" "$tmp/case/repository" ;;
    esac
    reject "$invalid"
done
echo 'PASS: default GUI Gentoo metadata fixtures'
