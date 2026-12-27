#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Real installer preflight tests on inert disposable trees, no BK execution.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
private=/usr/lib/bitkeeper
data=/usr/share/bitkeeper
docs=/usr/share/doc/bitkeeper
manual=/usr/share/man/man1
install_image() {
    sh "$root/scripts/install.sh" "$1" "$2" /usr/bin "$private" "$3" \
        /usr/share/man "$docs" "$4"
}
for kind in old new; do
    img="$tmp/$kind"
    mkdir -p "$img/gui/images" "$img/www" "$img/man/man1"
    printf '#!/bin/sh\nexit 99\n# %s inert fixture\n' "$kind" > "$img/bk"
    chmod +x "$img/bk"
    printf 'help %s\n' "$kind" > "$img/bkhelp.txt"
    printf 'logo %s\n' "$kind" > "$img/gui/images/bklogo.gif"
    printf 'web %s\n' "$kind" > "$img/www/index.html"
    printf 'manual %s\n' "$kind" > "$img/man/man1/bk.1"
    printf 'reference %s\n' "$kind" > "$img/bk_refcard.pdf"
    ln -s bk "$img/helper-link"
done
snapshot() {
    (
        cd "$1"
        find . -print > "$tmp/list"
        sort "$tmp/list" > "$tmp/sorted"
        while IFS= read -r entry; do
            mode=$(ls -ld "$entry")
            mode=${mode%% *}
            if [ -L "$entry" ]; then
                link=$(readlink "$entry")
                printf 'link %s %s %s\n' "$mode" "$entry" "$link"
            elif [ -d "$entry" ]; then
                printf 'dir %s %s\n' "$mode" "$entry"
            elif [ -f "$entry" ]; then
                printf 'file %s ' "$mode"
                cksum "$entry"
            elif [ -p "$entry" ]; then
                printf 'fifo %s %s\n' "$mode" "$entry"
            else
                echo "unexpected fixture entry $entry" >&2; exit 1
            fi
        done < "$tmp/sorted"
    ) > "$2"
}
rejections=0
reject_unchanged() {
    input=$1; stage=$2; target_data=$3; layout=$4; expected=$5
    existing=no
    if [ -d "$stage" ]; then
        existing=yes
        snapshot "$stage" "$tmp/before"
    else
        test ! -e "$stage" && test ! -L "$stage" || exit 1
    fi
    snapshot "$input" "$tmp/input-before"
    if install_image "$input" "$stage" "$target_data" "$layout" > "$tmp/rejected" 2>&1; then
        echo "accepted conflicting installed layout: $expected" >&2; exit 1
    fi
    grep -F "$expected" "$tmp/rejected"
    if [ "$existing" = yes ]; then
        snapshot "$stage" "$tmp/after"
        cmp "$tmp/before" "$tmp/after"
    else
        test ! -e "$stage" && test ! -L "$stage" || exit 1
    fi
    snapshot "$input" "$tmp/input-after"
    cmp "$tmp/input-before" "$tmp/input-after"
    rejections=$((rejections + 1))
}
canonical="$tmp/canonical"
printf '%s\n' '../../share/bitkeeper' > "$canonical"
# Fresh, same-layout reinstall, explicit compatibility switch and
# relocation preserve the exact canonical descriptor and user data.
for layout in yes no; do
    stage="$tmp/stage-$layout"
    install_image "$tmp/old" "$stage" "$data" "$layout"
    cmp "$canonical" "$stage$private/.bk-data-path"
    printf 'keep custom user data\n' > "$stage$data/user-note"
    install_image "$tmp/new" "$stage" "$data" "$layout"
    cmp "$canonical" "$stage$private/.bk-data-path"
    cmp "$tmp/new/bk" "$stage$private/bk"
    test "$(readlink "$stage$private/helper-link")" = bk
    test "$(cat "$stage$data/user-note")" = 'keep custom user data'
    mv "$stage" "$stage relocated"
    stage="$stage relocated"
    install_image "$tmp/old" "$stage" "$data" no
    install_image "$tmp/new" "$stage" "$data" yes
    cmp "$canonical" "$stage$private/.bk-data-path"
    test "$(readlink "$stage$private/gui")" = ../../share/bitkeeper/gui
    test "$(cat "$stage$data/user-note")" = 'keep custom user data'
done
# A different data path is valid for a clean install and a same-path
# reinstall, but never silently replaces the existing descriptor.
other=/usr/share/other-bitkeeper
stage="$tmp/custom"
install_image "$tmp/old" "$stage" "$other" no
printf '%s\n' ../../share/other-bitkeeper > "$tmp/custom-canonical"
cmp "$tmp/custom-canonical" "$stage$private/.bk-data-path"
install_image "$tmp/new" "$stage" "$other" no
cmp "$tmp/custom-canonical" "$stage$private/.bk-data-path"
stage="$tmp/change-data"
install_image "$tmp/old" "$stage" "$data" no
printf 'keep user data\n' > "$stage$data/user-note"
reject_unchanged "$tmp/new" "$stage" "$other" no 'existing data descriptor differs'
test ! -e "$stage$other"
# Exact bytes matter: an alternate spelling or missing/extra newline is
# not the installer's canonical descriptor.
desc="$stage$private/.bk-data-path"
for form in different empty no-newline extra-newline dot absolute whitespace crlf; do
    case "$form" in
      different) printf '%s\n' ../../share/other-bitkeeper > "$desc";;
      empty) : > "$desc";;
      no-newline) printf '%s' ../../share/bitkeeper > "$desc";;
      extra-newline) printf '%s\n\n' ../../share/bitkeeper > "$desc";;
      dot) printf '%s\n' ../../share/./bitkeeper > "$desc";;
      absolute) printf '%s\n' /usr/share/bitkeeper > "$desc";;
      whitespace) printf ' %s\n' ../../share/bitkeeper > "$desc";;
      crlf) printf '%s\r\n' ../../share/bitkeeper > "$desc";;
    esac
    reject_unchanged "$tmp/new" "$stage" "$data" no 'existing data descriptor differs'
done
# A late descriptor refusal previously overwrote the new runtime/help.
# Reject malformed file types, including dangling links, before copying.
rm "$desc"; mkdir "$desc"
reject_unchanged "$tmp/new" "$stage" "$data" no 'invalid existing data descriptor file'
rmdir "$desc"; ln -s missing "$desc"
reject_unchanged "$tmp/new" "$stage" "$data" no 'invalid existing data descriptor file'
rm "$desc"
mkdir "$tmp/owner"; printf 'outside fixture owner\n' > "$tmp/owner/note"
snapshot "$tmp/owner" "$tmp/owner-before"
ln -s "$tmp/owner/note" "$desc"
reject_unchanged "$tmp/new" "$stage" "$data" no 'invalid existing data descriptor file'
snapshot "$tmp/owner" "$tmp/owner-after"
cmp "$tmp/owner-before" "$tmp/owner-after"
rm "$desc"; mkfifo "$desc"
reject_unchanged "$tmp/new" "$stage" "$data" no 'invalid existing data descriptor file'
rm "$desc"; cp "$canonical" "$desc"
# Ordinary known directory/file collisions previously failed during mkdir
# or copy, leaving a partially changed installation.
for entry in "$private/bk" "$data/bkhelp.txt"; do
    mv "$stage$entry" "$stage$entry.old"; mkdir "$stage$entry"
    reject_unchanged "$tmp/new" "$stage" "$data" no 'invalid existing payload file'
    rmdir "$stage$entry"; mv "$stage$entry.old" "$stage$entry"
done
mv "$stage$data/www" "$stage$data/www.old"; printf 'not directory\n' > "$stage$data/www"
reject_unchanged "$tmp/new" "$stage" "$data" no 'invalid existing payload directory'
rm "$stage$data/www"; ln -s "$tmp/owner" "$stage$data/www"
reject_unchanged "$tmp/new" "$stage" "$data" no 'invalid existing payload directory'
rm "$stage$data/www"; mv "$stage$data/www.old" "$stage$data/www"
rm "$stage$private/helper-link"; ln -s "$tmp/owner/note" "$stage$private/helper-link"
reject_unchanged "$tmp/new" "$stage" "$data" no 'points elsewhere'
rm "$stage$private/helper-link"; printf 'existing regular file\n' > "$stage$private/helper-link"
reject_unchanged "$tmp/new" "$stage" "$data" no 'existing file or directory'
rm "$stage$private/helper-link"; ln -s bk "$stage$private/helper-link"
# All of these files are installed after the payload. Fail before copying
# rather than overwrite any existing runtime/help and fail later.
for pair in "$docs/LICENSE|existing notice" "$docs/NOTICE|existing notice" \
            "$docs/licenses/diffutils/COPYING|existing component notice" \
            "$manual/bk.1|existing manual page" "$docs/bk_refcard.pdf|existing reference documentation"; do
    entry=${pair%%|*}; label=${pair#*|}
    mv "$stage$entry" "$stage$entry.old"; mkdir "$stage$entry"
    reject_unchanged "$tmp/new" "$stage" "$data" no "invalid $label file"
    rmdir "$stage$entry"; ln -s "$tmp/owner/note" "$stage$entry"
    reject_unchanged "$tmp/new" "$stage" "$data" no "invalid $label file"
    rm "$stage$entry"; mv "$stage$entry.old" "$stage$entry"
done
snapshot "$tmp/owner" "$tmp/owner-after"
cmp "$tmp/owner-before" "$tmp/owner-after"
test "$(cat "$stage$data/user-note")" = 'keep user data'
test "$(cat "$stage$data/bkhelp.txt")" = 'help old'
# Existing valid system-style symlink ancestors remain supported; invalid
# ancestors must not create even unrelated earlier destination directories.
stage="$tmp/ancestor-link"
mkdir -p "$stage" "$tmp/real-usr"
ln -s "$tmp/real-usr" "$stage/usr"
install_image "$tmp/old" "$stage" "$data" yes
cmp "$canonical" "$tmp/real-usr/lib/bitkeeper/.bk-data-path"
install_image "$tmp/new" "$stage" "$data" yes
test "$(cat "$tmp/real-usr/share/bitkeeper/bkhelp.txt")" = 'help new'
for type in file dangling; do
    stage="$tmp/ancestor-$type"
    mkdir -p "$stage/usr/share"
    if [ "$type" = file ]; then
        printf 'owned existing file\n' > "$stage/usr/share/man"
    else
        ln -s missing "$stage/usr/share/man"
    fi
    reject_unchanged "$tmp/new" "$stage" "$data" yes 'invalid installation directory'
    test ! -e "$stage/usr/lib" && test ! -e "$stage/usr/bin" || exit 1
done
stage="$tmp/ancestor-notice"
mkdir -p "$stage$docs"; printf 'owned file\n' > "$stage$docs/licenses"
reject_unchanged "$tmp/new" "$stage" "$data" no 'invalid installation directory'
test ! -e "$stage/usr/lib"
# A malformed executable/image must not be copied as an ordinary file.
for kind in link directory fifo; do
    img="$tmp/bad-$kind"; cp -R -P "$tmp/new" "$img"
    case "$kind" in
      link) mv "$img/bk" "$img/bk-real"; ln -s bk-real "$img/bk";;
      directory) rm "$img/bk"; mkdir "$img/bk";;
      fifo) mkfifo "$img/special";;
    esac
    if [ "$kind" = fifo ]; then label='invalid staged payload entry'; else label='missing or invalid staged bk executable'; fi
    reject_unchanged "$img" "$tmp/not-created-$kind" "$data" no "$label"
done
test "$rejections" -eq 35
printf 'PASS: actual installer canonical descriptor, known destination preflight and %s incompatible cases rejected before any mutation\n' "$rejections"
