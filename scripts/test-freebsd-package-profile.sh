#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Pure metadata fixtures; does not execute pkg, configure, or BitKeeper.
set -eu
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$root/scripts/freebsd-package-profile.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
count=0
pass()
{
    "$@" || { echo "Unexpected metadata failure: $*" >&2; exit 1; }
    count=$((count + 1))
}
reject()
{
    if "$@" > "$work/rejected" 2>&1; then
        echo "Unexpected metadata acceptance: $*" >&2; exit 1
    fi
    count=$((count + 1))
}
for profile in 'tcl86 tk86 8.6' 'tcl tk 9.1'; do
    set -- $profile
    pass bk_freebsd_profile "$1" "$2"
    pass test "$bk_series" = "$3"
    pass bk_freebsd_interpreters "/usr/local/bin/tclsh$3" "/usr/local/bin/wish$3"
    case "$3" in 8.6) other=9.1; otcl=tcl; otk=tk;; 9.1) other=8.6; otcl=tcl86; otk=tk86;; esac
    reject bk_freebsd_interpreters "/usr/local/bin/tclsh$other" "/usr/local/bin/wish$3"
    reject bk_freebsd_interpreters "tclsh$3" "wish$other"
    reject bk_freebsd_interpreters tclsh wish
    printf '%s\n' "BK_TCLSH_NAME := tclsh$3" "BK_WISH_NAME := wish$3" 'TCL_ORIGIN := system' 'GUI_ENABLED := yes' > "$work/config"
    pass bk_freebsd_config "$work/config"
    sed "s/wish$3/wish$other/" "$work/config" > "$work/wrong"
    reject bk_freebsd_config "$work/wrong"
    sed '/BK_TCLSH_NAME/d' "$work/config" > "$work/wrong"
    reject bk_freebsd_config "$work/wrong"
    cat "$work/config" "$work/config" > "$work/wrong"
    reject bk_freebsd_config "$work/wrong"
    sed 's/TCL_ORIGIN := system/TCL_ORIGIN := bundled/' "$work/config" > "$work/wrong"
    reject bk_freebsd_config "$work/wrong"
    sed 's/GUI_ENABLED := yes/GUI_ENABLED := no/' "$work/config" > "$work/wrong"
    reject bk_freebsd_config "$work/wrong"
    printf '%s\n' liblz4 "$2" pcre2 "$1" > "$work/deps"
    pass bk_freebsd_deps "$work/deps"
    cp "$work/deps" "$work/wrong"; echo libtomcrypt >> "$work/wrong"
    reject bk_freebsd_deps "$work/wrong"
    cp "$work/deps" "$work/wrong"; printf '%s\n' "$otcl" "$otk" >> "$work/wrong"
    reject bk_freebsd_deps "$work/wrong"
    cp "$work/deps" "$work/wrong"; printf '%s\n' "$1" >> "$work/wrong"
    reject bk_freebsd_deps "$work/wrong"
    sed '/liblz4/d' "$work/deps" > "$work/wrong"
    reject bk_freebsd_deps "$work/wrong"
    sed "s/^$1$/$otcl/" "$work/deps" > "$work/wrong"
    reject bk_freebsd_deps "$work/wrong"
    : > "$work/wrong"
    reject bk_freebsd_deps "$work/wrong"
done
# The independently installable CLI profile must never pull in Tk.
for profile in 'tcl86 8.6 tk86' 'tcl 9.1 tk'; do
    set -- $profile
    pass bk_freebsd_profile "$1" "" cli
    pass test "$bk_series" = "$2"
    pass bk_freebsd_interpreters "/usr/local/bin/tclsh$2" ""
    reject bk_freebsd_interpreters "/usr/local/bin/tclsh$2" "/usr/local/bin/wish$2"
    printf '%s\n' "BK_TCLSH_NAME := tclsh$2" 'BK_WISH_NAME := wish' 'TCL_ORIGIN := system' 'GUI_ENABLED := no' 'WISH := ' > "$work/config"
    pass bk_freebsd_config "$work/config"
    sed 's/GUI_ENABLED := no/GUI_ENABLED := yes/' "$work/config" > "$work/wrong"
    reject bk_freebsd_config "$work/wrong"
    sed 's/WISH := $/WISH := wish/' "$work/config" > "$work/wrong"
    reject bk_freebsd_config "$work/wrong"
    sed '/^WISH :=/d' "$work/config" > "$work/wrong"
    reject bk_freebsd_config "$work/wrong"
    printf '%s\n' "$1" liblz4 pcre2 > "$work/deps"
    pass bk_freebsd_deps "$work/deps"
    cp "$work/deps" "$work/wrong"; echo "$3" >> "$work/wrong"
    reject bk_freebsd_deps "$work/wrong"
    sed '/^liblz4$/d' "$work/deps" > "$work/wrong"
    reject bk_freebsd_deps "$work/wrong"
    reject bk_freebsd_profile "$1" "$3" cli
    reject bk_freebsd_profile "$1" "" gui
    reject bk_freebsd_profile "$1" "" ""
done
checker="$root/scripts/check-package-runtime-profile.sh"
stage="$work/stage"
private="$stage/usr/local/libexec/bitkeeper"
data="$stage/usr/local/share/bitkeeper"
mkdir -p "$private" "$data"
printf 'inert fixture\n' > "$private/bk"; chmod +x "$private/bk"
printf 'help\n' > "$data/bkhelp.txt"
pass bk_freebsd_profile tcl86 "" cli
pass bk_freebsd_stage "$stage" "$checker"
chmod 644 "$private/bk"
reject bk_freebsd_stage "$stage" "$checker"
chmod 755 "$private/bk"
: > "$data/bkhelp.txt"
reject bk_freebsd_stage "$stage" "$checker"
printf 'help\n' > "$data/bkhelp.txt"
ln -s "$work/missing" "$private/gui"
reject bk_freebsd_stage "$stage" "$checker"
rm "$private/gui"
mkdir -p "$data/gui/lib" "$data/gui/images"
printf 'inert citool\n' > "$data/gui/lib/citool"
printf 'inert logo\n' > "$data/gui/images/bklogo.gif"
reject bk_freebsd_stage "$stage" "$checker"
ln -s ../../share/bitkeeper/gui "$private/gui"
pass bk_freebsd_profile tcl86 tk86 gui
pass bk_freebsd_stage "$stage" "$checker"
# A GUI package must retain its actual logo, and the private GUI path
# must be the relocatable link to the data tree, not a second copy.
mv "$data/gui/images/bklogo.gif" "$work/logo"
reject bk_freebsd_stage "$stage" "$checker"
mv "$work/logo" "$data/gui/images/bklogo.gif"
rm "$private/gui"
mkdir "$private/gui"
reject bk_freebsd_stage "$stage" "$checker"
rmdir "$private/gui"
ln -s ../../share/bitkeeper/gui "$private/gui"
ln -s "$work/missing" "$private/runtime"
reject bk_freebsd_stage "$stage" "$checker"
rm "$private/runtime" "$private/gui"
reject bk_freebsd_stage "$stage" "$checker"
pass bk_freebsd_origin lang/tcl86 lang/tcl86
pass bk_freebsd_origin x11-toolkits/tk x11-toolkits/tk
reject bk_freebsd_origin lang/tcl86 lang/tcl
reject bk_freebsd_origin "" ""
reject bk_freebsd_origin "lang/tcl86
lang/tcl86" "lang/tcl86
lang/tcl86"
reject bk_freebsd_origin lang/tcl86 ""
reject bk_freebsd_profile tcl86 tk
reject bk_freebsd_profile tcl tk86
reject bk_freebsd_profile tcl90 tk90
reject bk_freebsd_profile '' ''
mkdir "$work/packages"
pass bk_freebsd_fresh_output "$work/packages"
reject bk_freebsd_single_output "$work/packages"
: > "$work/packages/bitkeeper-empty.pkg"
reject bk_freebsd_fresh_output "$work/packages"
reject bk_freebsd_single_output "$work/packages"
rm "$work/packages/bitkeeper-empty.pkg"
printf '%s\n' fixture > "$work/packages/bitkeeper-one.pkg"
pass test "$(bk_freebsd_single_output "$work/packages")" = "$work/packages/bitkeeper-one.pkg"
reject bk_freebsd_fresh_output "$work/packages"
printf '%s\n' fixture > "$work/packages/bitkeeper-two.pkg"
reject bk_freebsd_single_output "$work/packages"
rm "$work/packages/bitkeeper-one.pkg" "$work/packages/bitkeeper-two.pkg"
ln -s "$work/missing" "$work/packages/bitkeeper-dangling.pkg"
reject bk_freebsd_fresh_output "$work/packages"
reject bk_freebsd_single_output "$work/packages"
printf 'PASS: %s FreeBSD package profile and output metadata checks\n' "$count"
