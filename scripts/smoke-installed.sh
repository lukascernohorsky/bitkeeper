#!/bin/sh
# Verify a staged installation. Run under xvfb-run for GUI tests on X11.
set -eu
[ "$#" -eq 2 ] || [ "$#" -eq 4 ] || { echo "usage: $0 /path/to/bk [gui|cli|cli-only] [expected-bin expected-data]" >&2; exit 2; }
bk=$1
mode=$2
BK_SMOKE_EXPECT_BIN=${3:-}
BK_SMOKE_EXPECT_DATA=${4:-}
export BK_SMOKE_EXPECT_BIN BK_SMOKE_EXPECT_DATA
case "$mode" in
    gui|cli|cli-only) ;;
    *) echo "Unknown smoke test mode: $mode" >&2; exit 2;;
esac
"$bk" version
"$bk" help bk >/dev/null
"$bk" helptopics >/dev/null
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
cat > "$tmp/cli-smoke.tcl" <<'EOF'
if {[package vcompare [info patchlevel] 8.6] < 0 || ![llength [info commands auto_load]]} {exit 1}
if {![info exists ::env(BK_DATA)] || ![file isfile [file join $::env(BK_DATA) bkhelp.txt]]} {exit 1}
proc physicalDirectory {path} {
    if {![file isdirectory $path]} {error "Missing directory: $path"}
    return [file dirname [file normalize [file join $path .bk-layout-probe]]]
}
foreach {actual expected} {BK_BIN BK_SMOKE_EXPECT_BIN BK_DATA BK_SMOKE_EXPECT_DATA} {
    if {$::env($expected) ne ""} {
        if {![info exists ::env($actual)] ||
            [physicalDirectory $::env($actual)] ne [physicalDirectory $::env($expected)]} {
            error "Unexpected installed $actual directory"
        }
    }
}
if {[info exists ::env(BK_SMOKE_EXPECT_TCL_LIBRARY)] &&
    [physicalDirectory [info library]] ne [physicalDirectory $::env(BK_SMOKE_EXPECT_TCL_LIBRARY)]} {
    error "Unexpected Tcl library directory"
}
if {[info exists ::env(BK_SMOKE_EXPECT_TCL_MIN)] &&
    [package vcompare [info patchlevel] $::env(BK_SMOKE_EXPECT_TCL_MIN)] < 0} {
    error "Unexpected Tcl version"
}
if {[info exists ::env(BK_SMOKE_EXPECT_TCL_SERIES)] &&
    [join [lrange [split [info patchlevel] .] 0 1] .] ne $::env(BK_SMOKE_EXPECT_TCL_SERIES)} {
    error "Unexpected Tcl series"
}
puts "Tcl [info patchlevel], msgcat [package require msgcat]"
if {$::env(BK_SMOKE_MODE) eq "cli-only"} {
    # Tcl remains required; the installed image must not carry GUI assets or
    # a private Wish/Tk runtime. A system Tk installation is irrelevant.
    if {![info exists ::env(BK_BIN)] || ![file isdirectory $::env(BK_BIN)]} {
        puts stderr "Missing installed BitKeeper executable directory"
        exit 1
    }
    set bin $::env(BK_BIN)
    set data $::env(BK_DATA)
    set runtime [file join $bin runtime]
    foreach {directory patterns} [list $bin {gui} $data {gui} \
            [file join $runtime bin] {bk-wish wish*} \
            [file join $runtime lib] {tk*} \
            [file join $runtime licenses] {tk}] {
        foreach pattern $patterns {
            if {[llength [glob -nocomplain -directory $directory -- $pattern]]} {
                puts stderr "Unexpected GUI content in CLI-only install: $directory/$pattern"
                exit 1
            }
        }
    }
    puts "CLI-only image has no GUI assets or private Tk runtime"
}
exit 0
EOF
BK_SMOKE_MODE="$mode" "$bk" tclsh "$tmp/cli-smoke.tcl"
if [ "$mode" = gui ]; then
    cat > "$tmp/smoke.tcl" <<'EOF'
if {[package vcompare [info patchlevel] 8.6] < 0} {exit 1}
set tkVersion [package require Tk]
if {[package vcompare $tkVersion 8.6] < 0} {exit 1}
if {[info exists ::env(BK_SMOKE_EXPECT_TCL_SERIES)]} {
    foreach version [list [info patchlevel] $tkVersion] {
        if {[join [lrange [split $version .] 0 1] .] ne $::env(BK_SMOKE_EXPECT_TCL_SERIES)} {
            error "Unexpected Wish Tcl/Tk series"
        }
    }
}
if {$argv ne {{two words}}} {exit 1}
if {[info exists ::env(BK_SMOKE_EXPECT_TK_LIBRARY)]} {
    set actual [file dirname [file normalize [file join $::tk_library .bk-layout-probe]]]
    set expected [file dirname [file normalize [file join $::env(BK_SMOKE_EXPECT_TK_LIBRARY) .bk-layout-probe]]]
    if {![file isdirectory $::env(BK_SMOKE_EXPECT_TK_LIBRARY)] || $actual ne $expected} {
        error "Unexpected Tk library directory"
    }
}
set logo [file join $::env(BK_DATA) gui images bklogo.gif]
image create photo smokeLogo -file $logo
puts "Tk [package require Tk]"
exit 0
EOF
    "$bk" wish "$tmp/smoke.tcl" "two words"
    scripts_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
    sh "$scripts_dir/test-gui-repository.sh" "$bk"
fi
echo "Installed interpreter smoke test passed."
