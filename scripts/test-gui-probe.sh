#!/bin/sh
# Offline unit test of the actual runner probe; never starts BitKeeper or Wish.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
awk '/^run_gui_probe\(\)$/ {capture=1}
    capture {print}
    capture && /^\)$/ {done=1; exit}
    END {if(!done) exit 1}' "$root/src/t/doit.sh" > "$tmp/probe.sh"
sh -n "$tmp/probe.sh"
mkdir "$tmp/fixture root" "$tmp/bin"
cat > "$tmp/bin/bk" <<'BK'
#!/bin/sh
set -eu
test "$#" -eq 2 && test "$1" = wish
test -d "$TMPDIR" && test "$TMPDIR" = "$BK_TMP"
test -f "$2" && test "$(cat "$2")" = 'exit 0'
case "$2" in "$TST_DIR"/.gui-probe.*/probe.tcl) ;; *) exit 99;; esac
test "$TMPDIR" != "$OLD_TMPDIR"
case "$PROBE_MODE" in
    success) exit 0;;
    fail) echo 'fixed fixture wish failure' >&2; exit 17;;
    masked) echo 'initialization failed: fixture' >&2; exit 0;;
    *) exit 99;;
esac
BK
chmod +x "$tmp/bin/bk"
export PATH="$tmp/bin:$PATH"
export TST_DIR="$tmp/fixture root"
export OLD_TMPDIR="$tmp/missing per-test tmp"
# In the real runner TMPDIR is assigned but not yet made.
export TMPDIR="$OLD_TMPDIR"
cd "$tmp"
printf 'unrelated runner OUT must stay intact\n' > OUT
# Extract only the function, not the top-level test runner.
. "$tmp/probe.sh"
for mode in success fail masked; do
    export PROBE_MODE="$mode"
    rc=0
    (run_gui_probe) > "$tmp/$mode.log" 2>&1 || rc=$?
    case "$mode" in
        success) test "$rc" -eq 0;;
        fail) test "$rc" -ne 0; grep -q 'fixed fixture wish failure' "$tmp/$mode.log";;
        masked) test "$rc" -ne 0; grep -q 'initialization failed: fixture' "$tmp/$mode.log";;
    esac
    test ! -e "$OLD_TMPDIR"
    test -z "$(find "$TST_DIR" -name '.gui-probe.*' -print)"
    test "$(cat OUT)" = 'unrelated runner OUT must stay intact'
    echo "PASS: actual GUI probe fixture $mode, private cleanup and unchanged runner OUT"
done
export TST_DIR="$tmp/nonexistent parent"
if (run_gui_probe) > "$tmp/no-parent.log" 2>&1; then exit 1; fi
test ! -e "$TST_DIR"
echo 'PASS: GUI probe refuses missing temporary parent without launching interpreter'
