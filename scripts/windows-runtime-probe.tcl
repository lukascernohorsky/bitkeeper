# SPDX-License-Identifier: Apache-2.0
# Run in each candidate before passing it any user script. A normal exit
# (including an interpreter which ignored the script) is never success.
proc runtimeCode {tcl tk} {
    if {[package vcompare $tcl 8.6] < 0 ||
        ![regexp {^([0-9]+)\.([0-9]+)(\.[0-9]+)?$} $tcl -> major minor] ||
        ![regexp {^([0-9]+)\.([0-9]+)(\.[0-9]+)?$} $tk -> tm tn] ||
        $major != $tm || $minor != $tn || $major > 99 || $minor > 99} {
        return 1
    }
    return [expr {10000 + 100*$major + $minor}]
}
if {[file normalize $argv0] ne [file normalize [info script]]} {return}
if {$argv eq "--report"} {
    set kind system
    set root [file dirname [file dirname [file normalize [info script]]]]
    if {[string equal -nocase [file normalize [info nameofexecutable]] \
        [file normalize [file join $root runtime bin tclsh.exe]]]} {
        set kind bundled
    }
    puts "Selected $kind Tcl [info patchlevel] / Tk [package require Tk 8.6-]"
    exit 0
}
if {[catch {
    if {[llength $argv] != 1 || $tcl_platform(pointerSize) != [lindex $argv 0]} {
        error "Wrong interpreter architecture"
    }
    set tkVersion [package require Tk 8.6-]
    wm withdraw .
    ttk::label .probe -text BitKeeper
    update idletasks
    if {[zlib decompress [zlib compress BitKeeper]] ne "BitKeeper" ||
        (2**80 >> 80) != 1} {error "Missing Tcl dependencies"}
    set code [runtimeCode [info patchlevel] $tkVersion]
}]} {exit 1}
exit $code
