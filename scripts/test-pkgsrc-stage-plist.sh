#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Ordinary inert staged-tree fixtures: no installed executable is run.
set -eu
[ "$#" -le 1 ] || exit 2
shell=${1:-sh}
case "$shell" in sh|dash|bash) ;; *) exit 2;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
probe="$root/scripts/check-pkgsrc-stage-plist.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
stage=$work/stage
mkdir -p "$stage/bin" "$stage/libexec/bitkeeper" "$stage/share/doc/bitkeeper/licenses/diffutils" \
    "$stage/share/doc/bitkeeper/licenses/patch" "$stage/share/empty"
ln -s ../libexec/bitkeeper/bk "$stage/bin/bk"
ln -s libexec "$stage/dirlink"
# This is a list of independent expected paths, not derived from find.
cat > "$work/good" <<'LIST'
@comment $NetBSD$
bin/bk
dirlink
libexec/bitkeeper/bk
share/doc/bitkeeper/LICENSE
share/doc/bitkeeper/NOTICE
share/doc/bitkeeper/licenses/diffutils/COPYING
share/doc/bitkeeper/licenses/patch/COPYING
@pkgdir share/empty
LIST
for p in libexec/bitkeeper/bk share/doc/bitkeeper/LICENSE share/doc/bitkeeper/NOTICE \
    share/doc/bitkeeper/licenses/diffutils/COPYING share/doc/bitkeeper/licenses/patch/COPYING; do
    printf 'inert fixture\n' > "$stage/$p"
done
run() { "$shell" "$probe" "$stage" "$1" > "$work/out" 2> "$work/err"; }
reject() {
    label=$1; plist=$2; expected=$3
    if run "$plist"; then echo "unexpected success: $label" >&2; exit 1; fi
    [ ! -s "$work/out" ]
    grep -F "$expected" "$work/err" >/dev/null || { cat "$work/err"; exit 1; }
    printf 'PASS %s\n' "$label"
}
run "$work/good"
grep -Fx BK_PKGSRC_STAGE_PLIST_MATCH "$work/out"
printf 'PASS exact independent PLIST and symlink leaves\n'
sed '/^dirlink$/d' "$work/good" > "$work/omitted"
reject omitted "$work/omitted" 'inventory mismatch: files'
cp "$work/good" "$work/extra"; echo bin/missing >> "$work/extra"
reject extra "$work/extra" 'inventory mismatch: files'
sed '/^@pkgdir/d' "$work/good" > "$work/empty"
reject empty-dir "$work/empty" 'inventory mismatch: dirs'
cp "$work/good" "$work/duplicate"; echo bin/bk >> "$work/duplicate"
reject duplicate "$work/duplicate" 'invalid, duplicate, or unsupported'
cp "$work/good" "$work/dupdir"; echo '@pkgdir share/empty' >> "$work/dupdir"
reject duplicate-dir "$work/dupdir" 'invalid, duplicate, or unsupported'
for bad in '/absolute' '../outside' 'bin//bk' 'bin/./bk' 'bin/bk/' '${PLIST.gui}bin/bk' '@exec echo harmless' '@pkgdir bin/bk' 'bin/bk/child'; do
    cp "$work/good" "$work/bad"; printf '%s\n' "$bad" >> "$work/bad"
    reject "grammar $bad" "$work/bad" 'invalid, duplicate, or unsupported'
done
printf 'additional fixture\n' > "$stage/bin/orphan"
reject extra-staged "$work/good" 'inventory mismatch: files'
rm "$stage/bin/orphan"
mkfifo "$stage/bin/pipe"
reject fifo "$work/good" 'unsupported staged entry'
rm "$stage/bin/pipe"
: > "$stage/bin/contains space"
reject unsupported-name "$work/good" 'unsupported staged entry'
rm "$stage/bin/contains space"
rm "$stage/libexec/bitkeeper/bk"
sed '/^libexec\/bitkeeper\/bk$/d' "$work/good" > "$work/no-private-bk"
# Keep empty private directory explicitly so the inventory matches first.
echo '@pkgdir libexec/bitkeeper' >> "$work/no-private-bk"
reject missing-required "$work/no-private-bk" 'missing CLI path: libexec/bitkeeper/bk'
echo BK_PKGSRC_STAGE_PLIST_FIXTURE_TESTS_OK
