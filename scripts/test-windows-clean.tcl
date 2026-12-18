# SPDX-License-Identifier: Apache-2.0
# Run with the extracted portable runtime. Strict by default. Hosted CI
# exercises the same binaries but cannot certify absence of host runtimes.
package require Tcl 8.6-
proc readMarker {path} {
    set channel [open $path r]
    try {return [string trim [read $channel]]} finally {close $channel}
}
proc checkHost {strict} {
    # A 32-bit process sees its own system DLLs via WOW64 redirection.
    set system [file join $::windowsRoot System32]
    set found {}
    foreach pattern {vcruntime*.dll msvcp*.dll msvcr*.dll concrt*.dll vcomp*.dll vccorlib*.dll vcamp*.dll} {
        foreach path [glob -nocomplain -directory $system $pattern] {
            if {[regexp -nocase {^(vcruntime|msvcp|msvcr|concrt|vcomp|vccorlib|vcamp)[0-9]} [file tail $path]]} {
                lappend found [file tail $path]
            }
        }
    }
    if {$strict && [llength $found]} {error "Shared compiler runtime present: $found"}
    puts "BK_WINDOWS_HOST_RUNTIME strict=$strict files=[lsort $found]"
}
if {$tcl_platform(platform) ne "windows" || $argc ni {2 3} ||
    ($argc == 3 && [lindex $argv 2] ne "--hosted")} {
    error "Usage on Windows: portable/runtime/bin/tclsh.exe test-windows-clean.tcl SETUP.EXE EMPTY-DIRECTORY ?--hosted?"
}
lassign $argv setup work
set strict [expr {$argc == 2}]
set windowsRoot $env([lindex [array names env -regexp {(?i)^systemroot$}] 0])
set root [file dirname [file dirname [file dirname [file normalize [info nameofexecutable]]]]]
set work [file normalize $work]
set setup [file normalize $setup]
if {![file isdirectory $work] || [llength [glob -nocomplain -directory $work *]] ||
    ![file isfile $setup] || ![file isfile [file join $root portable.exe]]} {
    error "Expected portable Tcl, standalone installer and an empty test directory"
}
checkHost $strict
set env(PATH) "[file nativename [file join $windowsRoot System32]];$windowsRoot"
foreach key {TCL_LIBRARY TCLLIBPATH TK_LIBRARY TCL_PACKAGE_PATH BK_TCLSH BK_WISH} {
    unset -nocomplain env($key)
}
set version [readMarker [file join $root runtime version.txt]]
if {[info patchlevel] ne $version || [package require Tk 8.6-] ne $version} {
    error "Private Tcl/Tk version mismatch"
}
wm withdraw .
ttk::label .test -text "BitKeeper"
update idletasks
exec -- [file join $root portable.exe] --check
exec -- $setup --self-test $work
if {[readMarker [file join $work result.txt]] ne "BK_SETUP_GUI_LIFECYCLE_OK" ||
    [file exists [file join $work "GUI installed BitKeeper"]]} {
    error "Standalone install/update/removal failed"
}
checkHost $strict
puts "BK_WINDOWS_DISTRIBUTION_TEST_OK strict=$strict tcltk=$version"
exit 0
