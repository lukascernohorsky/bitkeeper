#!/bin/sh
# Offline fixture for installed-image layout modes. Real package smoke uses bk.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
mkdir -p "$tmp/bin/runtime/bin" "$tmp/bin/runtime/lib" "$tmp/bin/runtime/licenses" "$tmp/data"
export BK_BIN="$tmp/bin" BK_DATA="$tmp/data"
export TCLSH="${TCLSH:-tclsh}"
touch "$BK_DATA/bkhelp.txt"
cat > "$tmp/bk" <<'BK'
#!/bin/sh
case "$1" in
    version|help|helptopics) exit 0;;
    tclsh) shift;
        if [ "${BK_SMOKE_FAIL_MSGCAT:-no}" = yes ]; then
            cat > "$BK_DATA/fail.tcl" <<'TCL'
rename package original_package
proc package {sub args} {
    if {$sub eq "require" && [lindex $args 0] eq "msgcat"} {error "fixture missing msgcat"}
    tailcall original_package $sub {*}$args
}
TCL
            cat "$1" >> "$BK_DATA/fail.tcl"
            exec "$TCLSH" "$BK_DATA/fail.tcl"
        fi
        exec "$TCLSH" "$@";;
    *) exit 1;;
esac
BK
chmod +x "$tmp/bk"
smoke() { sh "$root/scripts/smoke-installed.sh" "$tmp/bk" "$@"; }
smoke cli-only
smoke cli "$BK_BIN" "$BK_DATA"
ln -s "$BK_DATA" "$tmp/data-link"
smoke cli "$BK_BIN" "$tmp/data-link"
mkdir "$tmp/other-data"
touch "$tmp/other-data/bkhelp.txt"
for path in "$tmp/other-data" "$tmp/missing"; do
    if smoke cli "$BK_BIN" "$path" > "$tmp/rejected" 2>&1; then
        echo "Smoke accepted unexpected layout: $path" >&2; exit 1
    fi
done
if smoke cli "$tmp/other-data" "$BK_DATA" > "$tmp/rejected" 2>&1; then
    echo "Smoke accepted unexpected executable directory" >&2; exit 1
fi
actual_tcl_library=$(printf 'puts [info library]\n' | "$TCLSH")
BK_SMOKE_EXPECT_TCL_LIBRARY="$actual_tcl_library" BK_SMOKE_EXPECT_TCL_MIN=8.6 smoke cli
if BK_SMOKE_EXPECT_TCL_LIBRARY="$tmp/other-data" smoke cli > "$tmp/rejected" 2>&1; then
    echo "Smoke accepted unrelated Tcl library" >&2; exit 1
fi
if BK_SMOKE_EXPECT_TCL_MIN=99.0 smoke cli > "$tmp/rejected" 2>&1; then
    echo "Smoke accepted wrong Tcl minimum" >&2; exit 1
fi
# Private Tcl (including its script/library and notice trees) is permitted.
mkdir -p "$BK_BIN/runtime/lib/tcl9.1" "$BK_BIN/runtime/licenses/tcl"
touch "$BK_BIN/runtime/bin/bk-tclsh"
smoke cli-only
for entry in "$BK_BIN/gui" "$BK_DATA/gui" "$BK_BIN/runtime/bin/bk-wish" \
    "$BK_BIN/runtime/bin/wish9.1" "$BK_BIN/runtime/lib/tk9.1" "$BK_BIN/runtime/licenses/tk"; do
    case "$entry" in
        */bin/bk-wish|*/bin/wish9.1) touch "$entry";;
        *) mkdir "$entry";;
    esac
    smoke cli
    if smoke cli-only > "$tmp/rejected" 2>&1; then
        echo "CLI-only smoke accepted GUI content: $entry" >&2; exit 1
    fi
    grep -q 'Unexpected GUI content' "$tmp/rejected"
    if [ -d "$entry" ]; then rmdir "$entry"; else rm "$entry"; fi
done
if smoke invalid > "$tmp/rejected" 2>&1; then exit 1; fi
grep -q 'Unknown smoke test mode' "$tmp/rejected"
if BK_SMOKE_FAIL_MSGCAT=yes smoke cli > "$tmp/rejected" 2>&1; then
    echo "CLI smoke masked Tcl failure" >&2; exit 1
fi
grep -q "fixture missing msgcat" "$tmp/rejected"
printf '%s\n' 'PASS: CLI-only smoke accepts private Tcl and rejects six GUI layouts; plain CLI mode remains compatible'
