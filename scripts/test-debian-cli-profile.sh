#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Build real inert .deb payloads and native ELF fixtures; never install/execute.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
tree="$work/tree"
private="$tree/usr/lib/bitkeeper"
data="$tree/usr/share/bitkeeper"
notice="$tree/usr/share/doc/bitkeeper"
mkdir -p "$tree/DEBIAN" "$tree/usr/bin" "$private" "$data" "$notice"
printf 'int main(void){return 0;}\n' > "$work/main.c"
cc "$work/main.c" -o "$work/bk"
cp -p "$work/bk" "$private/bk"
ln -s ../lib/bitkeeper/bk "$tree/usr/bin/bk"
printf 'inert fixture\n' > "$data/bkhelp.txt"
printf 'notices\n' > "$notice/LICENSE"
printf 'notice\n' > "$notice/NOTICE"
package="$work/profile.deb"
check="$root/scripts/check-debian-cli-profile.sh"
count=0
build() {
    printf 'Package: %s\nVersion: %s\nArchitecture: %s\nMaintainer: Test <test@example.invalid>\nDescription: inert CLI profile fixture\n' \
        "$1" "$2" "$3" > "$tree/DEBIAN/control"
    [ -z "$4" ] || printf 'Depends: %s\n' "$4" >> "$tree/DEBIAN/control"
    if [ "$#" -ge 5 ]; then printf '%s\n' "$5" >> "$tree/DEBIAN/control"; fi
    dpkg-deb --build --root-owner-group "$tree" "$package" >/dev/null
}
pass() {
    sh "$check" "$package" amd64 >/dev/null
    count=$((count+1))
}
reject() {
    if sh "$check" "$package" amd64 > "$work/log" 2>&1; then
        echo 'Unexpected acceptance of inert CLI profile' >&2; exit 1
    fi
    count=$((count+1))
}
good() { build bitkeeper 7.3.3+nogui amd64 'tcl, libc6'; }
for deps in 'tcl' 'libc6,tcl (>= 8.6)' 'tcl:any, libssl3t64' 'tcl:native, libtkrzw1'; do
    build bitkeeper 7.3.3+nogui amd64 "$deps"; pass
done
for deps in '' 'tclx' 'tcl | other' 'other | tcl' 'tcl, tk' 'tcl, tk8.6' 'tcl, libtk8.6t64' 'tcl, tk-dev' 'tcl, wish' 'tcl, other | libtk8.6' ; do
    build bitkeeper 7.3.3+nogui amd64 "$deps"; reject
done
for field in Pre-Depends Recommends Suggests; do
    build bitkeeper 7.3.3+nogui amd64 tcl "$field: tk"; reject
done
build bitkeeper 7.3.3 amd64 tcl; reject
build other 7.3.3+nogui amd64 tcl; reject
build bitkeeper 7.3.3+nogui arm64 tcl; reject
mkdir "$private/runtime"; good; reject; rmdir "$private/runtime"
mkdir "$data/gui"; good; reject; rmdir "$data/gui"
ln -s "$work/missing" "$private/gui"; good; reject; rm "$private/gui"
rm "$tree/usr/bin/bk"; ln -s unrelated "$tree/usr/bin/bk"; good; reject
rm "$tree/usr/bin/bk"; ln -s ../lib/bitkeeper/bk "$tree/usr/bin/bk"
rm "$data/bkhelp.txt"; good; reject; printf 'inert fixture\n' > "$data/bkhelp.txt"
chmod g+w "$private/bk"; good; reject; chmod g-w "$private/bk"
printf 'non-ELF\n' > "$private/bk"; good; reject
cp -p "$work/bk" "$private/bk"
# An inert real shared library with a Tk-shaped SONAME establishes the
# direct dependency control without needing Tk or running the fixture.
printf 'int fixture_tk(void){return 0;}\n' > "$work/tk.c"
printf 'int fixture_tk(void); int main(void){return fixture_tk();}\n' > "$work/with-tk.c"
cc -shared -fPIC -Wl,-soname,libtk8.6.so.0 "$work/tk.c" -o "$work/libtk.so"
cc "$work/with-tk.c" "$work/libtk.so" -o "$private/bk"
good; reject
cp -p "$work/bk" "$private/bk"; good; pass
mv "$package" "$work/real.deb"
ln -s "$work/real.deb" "$package"; reject; rm "$package"; reject
printf 'PASS: %s real inert CLI-package profile cases\n' "$count"
