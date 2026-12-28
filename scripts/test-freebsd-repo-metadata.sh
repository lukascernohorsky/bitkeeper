#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Execute the actual metadata-only scripts using disposable inert package
# bytes and modeled pkg commands. No native package, installation or network.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo="$root/scripts/freebsd-repo.sh"
version="$root/scripts/check-freebsd-repo-version.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/bin" "$work/config"
printf 'inert package fixture\n' > "$work/bitkeeper-fixture.pkg"
package="$work/bitkeeper-fixture.pkg"
cat > "$work/bin/pkg" <<'STUB'
#!/bin/sh
set -eu
case "$1" in
query)
    [ "$#" -eq 4 ] && [ "$2" = -F ] && [ -f "$3" ] || exit 2
    case "$4" in
    '%n %o %p')
        case "$MODE" in wrong-identity) echo 'wrong devel/bitkeeper /usr/local';;
        *) echo 'bitkeeper devel/bitkeeper /usr/local';; esac
        [ "$MODE" != failed-identity ];;
    '%dn')
        printf '%s\n' pcre2 liblz4
        case "$MODE" in mixed-deps) printf '%s\n' tcl tk86;;
        *) if [ "$SERIES" = 8.6 ]; then printf '%s\n' tcl86; tk=tk86; else printf '%s\n' tcl; tk=tk; fi
           if [ "${PROFILE:-gui}" = gui ]; then printf '%s\n' "$tk"; fi;; esac
        [ "$MODE" != failed-deps ];;
    '%v')
        case "$MODE" in empty-version|both-fail) :;;
        multiline-version) printf '1.0\n1.1\n';;
        *) printf '1.0_2,1\n';; esac
        [ "$MODE" != failed-package-version ] && [ "$MODE" != both-fail ];;
    *) exit 2;;
    esac;;
repo)
    [ "$#" -eq 2 ] || exit 2
    printf 'meta\n' > "$2/meta.conf"
    case "$MODE" in missing-catalog) :;;
    old-catalog) printf 'catalog\n' > "$2/packagesite.txz";;
    *) printf 'catalog\n' > "$2/packagesite.pkg";; esac
    case "$MODE" in mutate-package) printf 'changed\n' > "$2/All/bitkeeper-fixture.pkg";;
    late-output) mkdir "$OUTPUT"; printf 'preserve\n' > "$OUTPUT/keep";; esac
    [ "$MODE" != failed-repo ];;
-R)
    [ "$#" -eq 7 ] && [ -d "$2" ] && [ "$3" = rquery ] && [ "$4" = -r ] &&
        [ "$5" = bk_local ] && [ "$6" = '%v' ] && [ "$7" = bitkeeper ] || exit 2
    case "$MODE" in empty-version|both-fail) :;;
    different-version) printf '1.1\n';;
    multiline-version) printf '1.0\n1.1\n';;
    *) printf '1.0_2,1\n';; esac
    [ "$MODE" != failed-catalog-version ] && [ "$MODE" != both-fail ];;
*) exit 2;;
esac
STUB
cat > "$work/bin/sha256" <<'STUB'
#!/bin/sh
set -eu
[ "$#" -eq 2 ] && [ "$1" = -q ] && [ -f "$2" ] || exit 2
case "$MODE" in bad-hash) printf 'bad\n';;
*) if [ "${REAL_SHA##*/}" = sha256 ]; then "$REAL_SHA" -q "$2"; else result=$("$REAL_SHA" < "$2"); printf '%s\n' "${result%% *}"; fi;; esac
[ "$MODE" != failed-hash ]
STUB
chmod +x "$work/bin/pkg" "$work/bin/sha256"
if command -v sha256sum >/dev/null 2>&1; then REAL_SHA=$(command -v sha256sum); else REAL_SHA=$(command -v sha256); fi
export REAL_SHA
PATH="$work/bin:$PATH"
export PATH
unset PROFILE
count=0
for SERIES in 8.6 9.1; do
    export SERIES
    MODE=ok; export MODE
    OUTPUT="$work/catalog-$SERIES"; export OUTPUT
    sh "$repo" "$package" "$SERIES" "$OUTPUT"
    cmp "$package" "$OUTPUT/All/bitkeeper-fixture.pkg"
    test -s "$OUTPUT/meta.conf" && test -s "$OUTPUT/packagesite.pkg"
    if [ "${REAL_SHA##*/}" = sha256 ]; then hash=$("$REAL_SHA" -q "$package"); else hash=$("$REAL_SHA" < "$package"); hash=${hash%% *}; fi
    printf '%s  All/bitkeeper-fixture.pkg\n' "$hash" > "$work/expected"
    cmp "$work/expected" "$OUTPUT/SHA256SUMS"
    ! sh "$repo" "$package" "$SERIES" "$OUTPUT" > "$work/log" 2>&1 || exit 1
    cmp "$work/expected" "$OUTPUT/SHA256SUMS"
    count=$((count + 2))
done
for SERIES in 8.6 9.1; do
    PROFILE=cli; MODE=ok; export PROFILE MODE SERIES
    OUTPUT="$work/cli-$SERIES"
    sh "$repo" "$package" "$SERIES" "$OUTPUT" cli
    cmp "$package" "$OUTPUT/All/bitkeeper-fixture.pkg"
    test -s "$OUTPUT/meta.conf" && test -s "$OUTPUT/packagesite.pkg"
    count=$((count + 1))
    # A CLI archive cannot be indexed under the default GUI profile.
    OUTPUT="$work/reject-cli-as-gui-$SERIES"
    ! sh "$repo" "$package" "$SERIES" "$OUTPUT" > "$work/log" 2>&1 || exit 1
    test ! -e "$OUTPUT" && test ! -e "$OUTPUT.lock"
    count=$((count + 1))
    PROFILE=gui
    OUTPUT="$work/reject-gui-as-cli-$SERIES"
    ! sh "$repo" "$package" "$SERIES" "$OUTPUT" cli > "$work/log" 2>&1 || exit 1
    test ! -e "$OUTPUT" && test ! -e "$OUTPUT.lock"
    count=$((count + 1))
done
unset PROFILE
MODE=old-catalog; OUTPUT="$work/old-catalog"
sh "$repo" "$package" 9.1 "$OUTPUT"
test -s "$OUTPUT/packagesite.txz"; count=$((count + 1))
for MODE in failed-identity wrong-identity failed-deps mixed-deps failed-repo missing-catalog mutate-package bad-hash failed-hash late-output; do
    OUTPUT="$work/reject-$MODE"
    if sh "$repo" "$package" 9.1 "$OUTPUT" > "$work/log" 2>&1; then
        echo "Unexpected acceptance: $MODE" >&2; exit 1
    fi
    if [ "$MODE" = late-output ]; then
        test "$(cat "$OUTPUT/keep")" = preserve
        test ! -e "$OUTPUT/repo" && test ! -e "$OUTPUT/All"
    else
        test ! -e "$OUTPUT" && test ! -L "$OUTPUT"
    fi
    test ! -e "$OUTPUT.lock"
    count=$((count + 1))
done
MODE=ok; OUTPUT="$work/busy"; mkdir "$OUTPUT.lock"
if sh "$repo" "$package" 9.1 "$OUTPUT" > "$work/log" 2>&1; then exit 1; fi
test -d "$OUTPUT.lock" && test ! -e "$OUTPUT"
count=$((count + 1))
sh "$version" "$work/config" "$package"; count=$((count + 1))
for MODE in empty-version both-fail failed-package-version failed-catalog-version different-version multiline-version; do
    if sh "$version" "$work/config" "$package" > "$work/log" 2>&1; then
        echo "Unexpected version acceptance: $MODE" >&2; exit 1
    fi
    count=$((count + 1))
done
printf 'PASS: %s local FreeBSD catalogue metadata and command-status checks (modeled pkg, no native install)\n' "$count"
