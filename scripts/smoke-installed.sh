#!/bin/sh
# Verify a staged installation. Run under xvfb-run for GUI tests on X11.
set -eu
[ "$#" -eq 2 ] || { echo "usage: $0 /path/to/bk [gui|cli]" >&2; exit 2; }
bk=$1
mode=$2
"$bk" version
"$bk" tclsh <<'EOF'
if {[package vcompare [info patchlevel] 8.6] < 0 || ![llength [info commands auto_load]]} {exit 1}
puts "Tcl [info patchlevel]"
exit 0
EOF
if [ "$mode" = gui ]; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' 0
    trap 'exit 1' HUP INT TERM
    cat > "$tmp/smoke.tcl" <<'EOF'
if {[package vcompare [info patchlevel] 8.6] < 0} {exit 1}
if {[package vcompare [package require Tk] 8.6] < 0} {exit 1}
if {$argv ne {{two words}}} {exit 1}
puts "Tk [package require Tk]"
exit 0
EOF
    "$bk" wish "$tmp/smoke.tcl" "two words"
fi
echo "Installed interpreter smoke test passed."
