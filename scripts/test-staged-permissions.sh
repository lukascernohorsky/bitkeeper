#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
umask 022
s="$work/stage"
mkdir "$s"
reject() {
    if sh "$root/scripts/check-staged-permissions.sh" "$s" usr >/dev/null 2>&1; then
        echo "FAIL: accepted $1" >&2
        exit 1
    fi
}
reject empty
mkdir -p "$s/usr/bin" "$s/usr/lib/bitkeeper" "$s/usr/share/doc/bitkeeper" "$s/usr/share/bitkeeper"
printf 'file fixture\n' > "$s/usr/lib/bitkeeper/bk"
chmod 0755 "$s/usr/lib/bitkeeper/bk"
ln -s ../lib/bitkeeper/bk "$s/usr/bin/bk"
for file in LICENSE NOTICE; do
    printf 'notice fixture\n' > "$s/usr/share/doc/bitkeeper/$file"
done
printf 'help fixture\n' > "$s/usr/share/bitkeeper/bkhelp.txt"
sh "$root/scripts/check-staged-permissions.sh" "$s" usr
gzip "$s/usr/share/doc/bitkeeper/LICENSE"
sh "$root/scripts/check-staged-permissions.sh" "$s" usr
printf 'not a gzip file
' > "$s/usr/share/doc/bitkeeper/LICENSE.gz"
reject invalid-compressed-notice
rm "$s/usr/share/doc/bitkeeper/LICENSE.gz"
printf 'notice fixture
' > "$s/usr/share/doc/bitkeeper/LICENSE"
chmod 0666 "$s/usr/share/bitkeeper/bkhelp.txt"
reject writable-file
chmod 0644 "$s/usr/share/bitkeeper/bkhelp.txt"
chmod 0775 "$s/usr/share/bitkeeper"
reject writable-directory
chmod 0755 "$s/usr/share/bitkeeper"
chmod 4755 "$s/usr/lib/bitkeeper/bk"
reject privileged-file
chmod 0755 "$s/usr/lib/bitkeeper/bk"
rm "$s/usr/share/doc/bitkeeper/NOTICE"
reject missing-notice
printf 'notice fixture\n' > "$s/usr/share/doc/bitkeeper/NOTICE"
rm "$s/usr/bin/bk"
ln -s ../lib/bitkeeper/other "$s/usr/bin/bk"
reject unexpected-layout
echo 'PASS: valid staged metadata and seven rejected incomplete or unsuitable layouts'
