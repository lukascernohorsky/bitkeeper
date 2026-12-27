#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Named source notice and production installer path check only.
# An inert file stands in for the staged executable; it is never run.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
sha256_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        value=$(sha256sum "$1") || return 1
        printf '%s\n' "${value%% *}"
    elif command -v sha256 >/dev/null 2>&1; then sha256 -q "$1"
    elif command -v shasum >/dev/null 2>&1; then
        value=$(shasum -a 256 "$1") || return 1
        printf '%s\n' "${value%% *}"
    else return 1; fi
}
# Declare the expected keys separately from the checked ledger. A count of
# rows alone is not evidence that every required source notice is present.
cat > "$work/expected" <<'KEYS'
LICENSE	project-license
NOTICE	project-attribution
src/gnu/diffutils/COPYING	tracked-GNU-program-notice
src/gnu/patch/COPYING	tracked-GNU-program-notice
src/win32/pub/winctl/LICENSE	Windows-source-only-notice
src/utils/bk_version	embedded-config-guess-license-source
vendor/notice-policy.tsv	bundled-dependency-notice-policy
KEYS
validate_ledger() {
    awk -F '\t' '
        NR==FNR { expected[FNR]=$0; n=FNR; next }
        FNR==1 { if ($0!="sha256\tpath\tscope") bad=1; next }
        NF!=3 || length($1)!=64 || $1 ~ /[^0-9a-f]/ ||
            $2 "\t" $3 != expected[FNR-1] { bad=1 }
        END { exit bad || FNR!=n+1 }
    ' "$work/expected" "$1" || return 1
    tab=$(printf '\t')
    n=0
    while IFS="$tab" read -r hash path scope; do
        if [ "$n" != 0 ]; then
            test -f "$root/$path" && test ! -L "$root/$path" &&
                test -s "$root/$path" || return 1
            test "$(sha256_file "$root/$path")" = "$hash" || return 1
        fi
        n=$((n+1))
    done < "$1"
    test "$n" = 8
}
ledger="$root/packaging/pkgsrc/source-notices.tsv"
validate_ledger "$ledger"
# Inert ledger-only controls; no candidate executable is launched.
awk 'NR==2 {saved=$0} NR==3 {print saved; next} {print}' "$ledger" > "$work/duplicate"
sed '3d' "$ledger" > "$work/omitted"
awk -F '\t' 'BEGIN {OFS="\t"} NR==3 {$3="other"} {print}' "$ledger" > "$work/relabelled"
awk 'NR==2 {saved=$0; next} NR==3 {print; print saved; next} {print}' "$ledger" > "$work/reordered"
awk 'NR==3 {$0=$0 "\textra"} {print}' "$ledger" > "$work/extra"
awk -F '\t' 'BEGIN {OFS="\t"} NR==3 {$1="0000000000000000000000000000000000000000000000000000000000000000"} {print}' "$ledger" > "$work/wrong-hash"
for invalid in duplicate omitted relabelled reordered extra wrong-hash; do
    if validate_ledger "$work/$invalid"; then
        echo "unexpected accepted notice inventory: $invalid" >&2
        exit 1
    fi
done
printf '%s\n' 'PASS: exact named ledger rejects six malformed inert inventories'
mkdir "$work/image" "$work/stage"
printf 'inert package fixture only; not a runnable program\n' > "$work/image/bk"
chmod 0755 "$work/image/bk"
printf 'inert help data\n' > "$work/image/bkhelp.txt"
sh "$root/scripts/install.sh" "$work/image" "$work/stage" \
    /usr/pkg/bin /usr/pkg/libexec/bitkeeper /usr/pkg/share/bitkeeper \
    /usr/pkg/man /usr/pkg/share/doc/bitkeeper yes
doc="$work/stage/usr/pkg/share/doc/bitkeeper"
cmp "$root/LICENSE" "$doc/LICENSE"
cmp "$root/NOTICE" "$doc/NOTICE"
cmp "$root/src/gnu/diffutils/COPYING" "$doc/licenses/diffutils/COPYING"
cmp "$root/src/gnu/patch/COPYING" "$doc/licenses/patch/COPYING"
test "$(readlink "$work/stage/usr/pkg/bin/bk")" = ../libexec/bitkeeper/bk
test "$(cat "$work/stage/usr/pkg/libexec/bitkeeper/.bk-data-path")" = ../../share/bitkeeper
printf '%s\n' 'PASS: seven named source checksums and four exact installed notices (inert CLI staging, not native PLIST)'
