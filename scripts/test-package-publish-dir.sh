#!/bin/sh
# Only inert temporary local directories; no package generation or BK execution.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
helper="$root/scripts/package-publish-dir.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/fresh"; printf data > "$work/fresh/package"
sh "$helper" "$work/fresh" "$work/out"
test ! -e "$work/fresh"; test "$(cat "$work/out/package")" = data
reject() {
    if sh "$helper" "$1" "$2" > "$work/stdout" 2> "$work/stderr"; then
        echo "Accepted existing or invalid output: $2" >&2; exit 1
    fi
    test ! -s "$work/stdout"
}
mkdir "$work/staged"; printf new > "$work/staged/package"
mkdir "$work/empty"
reject "$work/staged" "$work/empty"
test -z "$(ls -A "$work/empty")"; test "$(cat "$work/staged/package")" = new
reject "$work/staged" "$work/out"
test "$(cat "$work/out/package")" = data; test ! -e "$work/out/staged"
printf original > "$work/file"
reject "$work/staged" "$work/file"; test "$(cat "$work/file")" = original
ln -s "$work/out" "$work/link"
reject "$work/staged" "$work/link"; test -L "$work/link"
ln -s "$work/missing" "$work/dangling"
reject "$work/staged" "$work/dangling"; test -L "$work/dangling"
reject "$work/link" "$work/invalid"; test ! -e "$work/invalid"
reject "$work/missing" "$work/invalid"; test ! -e "$work/invalid"
test "$(cat "$work/staged/package")" = new
# Simulate a destination appearing inside mv after the initial check. Use
# the actual GNU mv command for the final rename attempt, not a fake success.
real_mv=$(command -v mv); export real_mv
mkdir "$work/commands"
cat > "$work/commands/mv" <<'TOOL'
#!/bin/sh
set -eu
[ "$#" -eq 4 ] && [ "$1" = -nT ] && [ "$2" = -- ]
mkdir "$4"
printf winner > "$4/package"
exec "$real_mv" "$@"
TOOL
chmod +x "$work/commands/mv"
rc=0
PATH="$work/commands:$PATH" sh "$helper" "$work/staged" "$work/late" > "$work/stdout" 2> "$work/stderr" || rc=$?
test "$rc" -eq 1; test ! -s "$work/stdout"
test "$(cat "$work/staged/package")" = new
test "$(cat "$work/late/package")" = winner; test ! -e "$work/late/staged"
# Two actual local publishers must not both report success or nest the loser.
mkdir "$work/a" "$work/b"; printf A > "$work/a/package"; printf B > "$work/b/package"
(sh "$helper" "$work/a" "$work/race" > "$work/a.out" 2> "$work/a.err") & first=$!
(sh "$helper" "$work/b" "$work/race" > "$work/b.out" 2> "$work/b.err") & second=$!
a_rc=0; wait "$first" || a_rc=$?
b_rc=0; wait "$second" || b_rc=$?
case "$a_rc:$b_rc" in
    0:1) test "$(cat "$work/race/package")" = A; test "$(cat "$work/b/package")" = B; test ! -e "$work/a";;
    1:0) test "$(cat "$work/race/package")" = B; test "$(cat "$work/a/package")" = A; test ! -e "$work/b";;
    *) echo "Unexpected concurrent publication status: $a_rc:$b_rc" >&2; exit 1;;
esac
test ! -e "$work/race/a"; test ! -e "$work/race/b"
echo 'PASS: fresh package directory publication, seven invalid paths, late destination and two concurrent publishers'
