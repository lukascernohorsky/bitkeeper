#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Test only the regression harness's command status and nonempty output
# requirements. No BitKeeper executable or network connection is used.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
candidate=${1:-"$root/src/t/t.version"}
case "$candidate" in /*) ;; *) candidate="$PWD/$candidate";; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
cat > "$work/mock.sh" <<'MOCK'
#!/bin/sh
set -eu
HERE=$PWD
N= NL=
fail() { echo "FAKE regression failed" >&2; exit 1; }
cmpfiles() { cmp "$1" "$2" || fail; }
# The test-build lane needs only POSIX tools; the real legacy test still
# uses Perl. A separate local run can exercise actual Perl normalization.
perl() {
    if [ "${BK_TEST_REAL_PERL:-0}" = 1 ]; then command perl "$@"; return; fi
    test "$1" = -pe || exit 99
    case "$2" in
        "s/^Latest.*\\n//; s/\\d+ \\S+ ago/5 secs ago/") sed '/^Latest/d; s/[0-9][0-9]* [^ ]* ago/5 secs ago/';;
        "s/^Latest.*\\n//") sed '/^Latest/d';;
        "s/\\d+ \\S+ ago/5 secs ago/") sed 's/[0-9][0-9]* [^ ]* ago/5 secs ago/';;
        *) exit 99;;
    esac
}
version_text() {
    echo 'Latest release'
    if [ "$scenario" != empty ]; then
        printf '%s\n' 'fixture 7 secs ago'
    fi
}
bk() {
    case "$1" in
        bkd) printf '%s\n' 45001 > PORT;;
        _kill) :;;
        _rm) rm -f "$2";;
        -q@bk://localhost:45001)
            test "$2" = version || exit 99
            version_text
            if [ "$scenario" = remote ]; then return 7; fi;;
        version)
            case "${2-}" in
                '') version_text
                    if [ "$scenario" = local ]; then return 7; fi;;
                -s) if [ "$scenario" != shortempty ]; then echo fixture; fi;;
                bk://localhost:45001) version_text;;
                bk://bk-version-unresolvable.invalid/bar|bk://foo.foo.foo.foo.bitkeeper.com/bar)
                    host=${2#bk://}; host=${host%/bar}
                    printf "Cannot resolve host '%s'\n" "$host" >&2
                    return 1;;
                *) exit 99;;
            esac;;
        cset) test "$2" = bogus || exit 99
            echo 'cset.c:1 (fixture): bogus: No such file or directory' >&2
            return 1;;
        *) exit 99;;
    esac
    return 0
}
scenario=$1
. "$2"
MOCK
scenarios="normal local remote empty shortempty"
if [ "$#" -gt 1 ]; then
    case "$2" in normal|local|remote|empty|shortempty) scenarios=$2;; *) exit 2;; esac
fi
for scenario in $scenarios; do
    mkdir "$work/$scenario"
    rc=0
    (cd "$work/$scenario"; sh "$work/mock.sh" "$scenario" "$candidate") > "$work/$scenario.log" 2>&1 || rc=$?
    if [ "$scenario" = normal ]; then
        [ "$rc" -eq 0 ] || { cat "$work/$scenario.log"; exit 1; }
        test "$(grep -c '^OK$' "$work/$scenario.log")" -eq 3
    else
        [ "$rc" -eq 1 ] || { cat "$work/$scenario.log"; echo "Incorrect acceptance/status for $scenario" >&2; exit 1; }
        grep -Fx 'FAKE regression failed' "$work/$scenario.log" >/dev/null
    fi
    echo "PASS: version regression fixture $scenario"
done
