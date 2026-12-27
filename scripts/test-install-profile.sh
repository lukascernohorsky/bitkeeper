#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Exercise the real installer on inert files only; never execute staged bk.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
private=/usr/lib/bitkeeper
data=/usr/share/bitkeeper
install_image() {
    sh "$root/scripts/install.sh" "$1" "$2" /usr/bin "$private" "$data" \
        /usr/share/man /usr/share/doc/bitkeeper "$3"
}
for provider in system bundled; do
    for profile in cli gui; do
        img="$tmp/$provider-$profile"
        mkdir -p "$img/man/man1"
        printf '#!/bin/sh\nexit 99\n# %s %s inert fixture\n' "$provider" "$profile" > "$img/bk"
        chmod +x "$img/bk"
        printf 'help %s %s\n' "$provider" "$profile" > "$img/bkhelp.txt"
        printf 'manual\n' > "$img/man/man1/bk.1"
        if [ "$profile" = gui ]; then
            mkdir -p "$img/gui/images"
            printf 'inert logo\n' > "$img/gui/images/bklogo.gif"
        fi
        if [ "$provider" = bundled ]; then
            mkdir -p "$img/runtime/bin" "$img/runtime/lib/tcl9.1" "$img/runtime/licenses/tcl"
            printf 'inert Tcl launcher\n' > "$img/runtime/bin/bk-tclsh"
            printf 'inert Tcl library\n' > "$img/runtime/lib/tcl9.1/init.tcl"
            printf 'Tcl notice\n' > "$img/runtime/licenses/tcl/license"
            if [ "$profile" = gui ]; then
                mkdir -p "$img/runtime/lib/tk9.1" "$img/runtime/licenses/tk"
                printf 'inert Wish launcher\n' > "$img/runtime/bin/bk-wish"
                printf 'versioned launcher\n' > "$img/runtime/bin/wish9.1"
                printf 'inert Tk library\n' > "$img/runtime/lib/tk9.1/tk.tcl"
                printf 'Tk notice\n' > "$img/runtime/licenses/tk/license"
            fi
        fi
    done
done
# Path, type, permission bits, file bytes and exact symlink text. All
# fixture mutations are within $tmp; no stage is executed.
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
            else
                echo "unexpected fixture entry $entry" >&2; exit 1
            fi
        done < "$tmp/sorted"
    ) > "$2"
}
rejections=0
reject_unchanged() {
    input=$1; stage=$2; layout=$3; expected=$4
    existing=no
    if [ -d "$stage" ]; then
        existing=yes
        snapshot "$stage" "$tmp/before"
    else
        test ! -e "$stage" && test ! -L "$stage" || exit 1
    fi
    snapshot "$input" "$tmp/input-before"
    if install_image "$input" "$stage" "$layout" > "$tmp/rejected" 2>&1; then
        echo "accepted incompatible installation profile: $expected" >&2; exit 1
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
assert_cli() {
    test -f "$1$data/bkhelp.txt"
    test ! -e "$1$data/gui" && test ! -L "$1$data/gui" || exit 1
    test ! -e "$1$private/gui" && test ! -L "$1$private/gui" || exit 1
    for entry in "$1$private/runtime/bin/bk-wish" "$1$private/runtime/bin"/wish* \
                 "$1$private/runtime/lib"/tk* "$1$private/runtime/licenses/tk"; do
        test ! -e "$entry" && test ! -L "$entry" || exit 1
    done
}
assert_gui() {
    test -f "$1$data/gui/images/bklogo.gif"
    if [ "$2" = yes ]; then
        test -L "$1$private/gui"
        test "$(readlink "$1$private/gui")" = ../../share/bitkeeper/gui
    else
        test ! -e "$1$private/gui" && test ! -L "$1$private/gui" || exit 1
    fi
}
for provider in system bundled; do
    for layout in yes no; do
        # A fresh package manager staging tree, same-profile reinstall,
        # additive CLI->GUI migration, and non-destructive reverse rejection.
        stage="$tmp/stage-$provider-$layout"
        install_image "$tmp/$provider-cli" "$stage" "$layout"
        assert_cli "$stage"
        printf 'keep user data\n' > "$stage$data/user-note"
        install_image "$tmp/$provider-cli" "$stage" "$layout"
        assert_cli "$stage"
        install_image "$tmp/$provider-gui" "$stage" "$layout"
        assert_gui "$stage" "$layout"
        install_image "$tmp/$provider-gui" "$stage" "$layout"
        assert_gui "$stage" "$layout"
        test "$(cat "$stage$data/user-note")" = 'keep user data'
        reject_unchanged "$tmp/$provider-cli" "$stage" "$layout" 'CLI-only install would retain existing GUI asset'
        test "$(cat "$stage$data/user-note")" = 'keep user data'
    done
done
# Compatibility link mode is independent of GUI profile and can change
# explicitly without deleting the actual GUI data directory.
stage="$tmp/stage-compat"
install_image "$tmp/system-gui" "$stage" yes
install_image "$tmp/system-gui" "$stage" no
assert_gui "$stage" no
install_image "$tmp/system-gui" "$stage" yes
assert_gui "$stage" yes
# A private Tcl runtime may be added, but existing private runtime must
# not silently survive a switch back to a system-only image.
stage="$tmp/stage-provider"
install_image "$tmp/system-cli" "$stage" yes
install_image "$tmp/bundled-cli" "$stage" yes
assert_cli "$stage"
reject_unchanged "$tmp/system-cli" "$stage" yes 'existing private Tcl/Tk runtime'
# Partial stale GUI/Tk markers, even a dangling link, must fail before
# updating any shared help files or user-owned content.
stage="$tmp/stage-partial-gui"
install_image "$tmp/system-cli" "$stage" yes
printf 'keep private note\n' > "$stage$data/user-note"
printf 'not a directory\n' > "$stage$data/gui"
reject_unchanged "$tmp/system-cli" "$stage" yes 'CLI-only install would retain existing GUI asset'
reject_unchanged "$tmp/system-gui" "$stage" yes 'invalid existing GUI data directory'
rm "$stage$data/gui"
mkdir "$tmp/owner-dir"; printf 'outside owner\n' > "$tmp/owner-dir/note"
snapshot "$tmp/owner-dir" "$tmp/owner-before"
ln -s "$tmp/owner-dir" "$stage$data/gui"
reject_unchanged "$tmp/system-gui" "$stage" yes 'invalid existing GUI data directory'
snapshot "$tmp/owner-dir" "$tmp/owner-after"
cmp "$tmp/owner-before" "$tmp/owner-after"
rm "$stage$data/gui"
ln -s ../../share/bitkeeper/gui "$stage$private/gui"
reject_unchanged "$tmp/system-gui" "$stage" yes 'existing GUI compatibility link has no GUI data directory'
reject_unchanged "$tmp/system-cli" "$stage" yes 'CLI-only install would retain existing GUI asset'
rm "$stage$private/gui"
test "$(cat "$stage$data/user-note")" = 'keep private note'
# An unrelated existing private directory or compatibility link may belong
# to a previous installer; never replace it when adding GUI.
mkdir "$stage$private/gui"
reject_unchanged "$tmp/system-gui" "$stage" yes 'existing file or directory'
rmdir "$stage$private/gui"
mkdir -p "$stage$data/gui"
ln -s "$tmp/owner-dir" "$stage$private/gui"
reject_unchanged "$tmp/system-gui" "$stage" yes 'points elsewhere'
rm "$stage$private/gui"; rmdir "$stage$data/gui"
# Partial private Tk trees in a prior otherwise CLI-only bundled install.
stage="$tmp/stage-partial-tk"
install_image "$tmp/bundled-cli" "$stage" no
printf 'keep runtime user data\n' > "$stage$data/user-note"
for entry in runtime/bin/bk-wish runtime/bin/wish8.6 runtime/lib/tk8.6 runtime/licenses/tk; do
    path="$stage$private/$entry"
    case "$entry" in
      runtime/bin/bk-wish) printf 'old launcher\n' > "$path";;
      runtime/bin/wish8.6) ln -s nowhere "$path";;
      *) mkdir "$path";;
    esac
    reject_unchanged "$tmp/bundled-cli" "$stage" no 'existing private runtime contains private Tk asset'
    if [ -d "$path" ]; then rmdir "$path"; else rm "$path"; fi
done
assert_cli "$stage"
mv "$stage$private/runtime/bin" "$stage$private/runtime/bin-old"
ln -s "$tmp/owner-dir" "$stage$private/runtime/bin"
reject_unchanged "$tmp/bundled-cli" "$stage" no 'invalid existing runtime directory'
rm "$stage$private/runtime/bin"
mv "$stage$private/runtime/bin-old" "$stage$private/runtime/bin"
test "$(cat "$stage$data/user-note")" = 'keep runtime user data'
# A broken runtime link must not survive a fresh/system upgrade.
stage="$tmp/stage-runtime-link"
install_image "$tmp/system-cli" "$stage" yes
ln -s missing "$stage$private/runtime"
reject_unchanged "$tmp/system-cli" "$stage" yes 'invalid existing runtime directory'
reject_unchanged "$tmp/bundled-cli" "$stage" yes 'invalid existing runtime directory'
# Malformed incoming profiles must fail even for empty package stages.
cp -R -P "$tmp/bundled-cli" "$tmp/bad-cli"
printf 'inconsistent Wish\n' > "$tmp/bad-cli/runtime/bin/bk-wish"
reject_unchanged "$tmp/bad-cli" "$tmp/not-created-tk" yes 'CLI-only staging image contains private Tk asset'
cp -R -P "$tmp/system-cli" "$tmp/bad-gui"
printf 'invalid GUI\n' > "$tmp/bad-gui/gui"
reject_unchanged "$tmp/bad-gui" "$tmp/not-created-gui" yes 'invalid staged GUI directory'
cp -R -P "$tmp/system-cli" "$tmp/bad-runtime"
ln -s missing "$tmp/bad-runtime/runtime"
reject_unchanged "$tmp/bad-runtime" "$tmp/not-created-runtime" yes 'invalid staged runtime directory'
test "$rejections" -eq 22
printf 'PASS: actual installer fresh/reinstall/additive profile layouts and %s incompatible cases rejected before any mutation\n' "$rejections"
