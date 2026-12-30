#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Inspect the actual local .deb, never install or execute its contents.
set -eu
export LC_ALL=C
[ "$#" -eq 2 ] || { echo "usage: $0 PACKAGE EXPECTED_ARCH" >&2; exit 2; }
package=$1 arch=$2
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test -f "$package" && test -s "$package" && test ! -L "$package"
test "$(dpkg-deb -f "$package" Package)" = bitkeeper
test "$(dpkg-deb -f "$package" Architecture)" = "$arch"
version=$(dpkg-deb -f "$package" Version)
case "$version" in *+nogui) ;; *) echo 'Not a CLI-only package' >&2; exit 1;; esac
deps=$(dpkg-deb -f "$package" Depends)
# Tcl must be mandatory, not merely one alternative or a substring.
printf '%s\n' "$deps" | awk -F, '
    {
        for(i=1;i<=NF;i++){
            field=$i
            sub(/^[[:space:]]+/,"",field);sub(/[[:space:]]+$/,"",field)
            if(field ~ /^tcl(:any|:native)?([[:space:]]*\([^|()]*\))?$/) tcl=1
        }
    }
    END{if(!tcl)exit 1}
' || { echo 'CLI package must require system Tcl' >&2; exit 1; }
# Even a GUI recommendation could install Tk through an ordinary apt
# installation. Check package-name tokens, including versioned/t64 names.
for field in Depends Pre-Depends Recommends Suggests; do
    value=$(dpkg-deb -f "$package" "$field")
    printf '%s\n' "$value" | awk '
        {
            n=split($0, names, /[,|]/)
            for(i=1;i<=n;i++) {
                p=names[i];sub(/^[[:space:]]+/,"",p)
                if(match(p,/^[a-z0-9][a-z0-9+.-]*/)) {
                    p=substr(p,1,RLENGTH)
                    if(p ~ /^(tk|libtk|wish)([0-9-]|$)/)bad=1
                }
            }
        }
        END{if(bad)exit 1}
    ' || { echo "Unexpected Tk dependency or recommendation in $field" >&2; exit 1; }
done
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
dpkg-deb -x "$package" "$work/stage"
private="$work/stage/usr/lib/bitkeeper"
data="$work/stage/usr/share/bitkeeper"
sh "$root/scripts/check-package-runtime-profile.sh" cli "$private" "$data"
sh "$root/scripts/check-staged-permissions.sh" "$work/stage" usr
# The CLI executable must be a readable dynamically linked ELF without
# direct Tk dependencies, regardless of software preinstalled on the host.
readelf -W -d "$private/bk" > "$work/dynamic"
awk '
    /\(NEEDED\)/ {
        if($0 !~ /\[[-+.A-Za-z0-9_]+\][[:space:]]*$/){bad=1;next}
        sub(/^.*\[/,"");sub(/\][[:space:]]*$/,"")
        n++
        if(tolower($0) ~ /^libtk([0-9._-]|$)/)bad=1
    }
    END{if(bad||!n)exit 1}
' "$work/dynamic" || { echo 'CLI executable has invalid or unexpected direct ELF dependencies' >&2; exit 1; }
printf 'PASS: CLI package %s %s requires Tcl, no Tk package dependency or private GUI and no direct Tk ELF dependency\n' "$version" "$arch"
