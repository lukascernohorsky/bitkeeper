# SPDX-License-Identifier: Apache-2.0
if {$argc != 1} {error "usage: test-build-tcl.tcl checker"}
set checker [file normalize [lindex $argv 0]]
if {[exec [info nameofexecutable] $checker] ne "1"} {
    error "current Tcl interpreter rejected"
}
# Run the actual checker against simulated patchlevels in an isolated
# interpreter. The version comparison is the real Tcl package command.
set child [interp create]
try {
    interp eval $child {
        rename info original_info
        proc info {sub args} {
            if {$sub eq "patchlevel" && ![llength $args]} {return $::version}
            uplevel 1 [list original_info $sub {*}$args]
        }
        rename puts original_puts
        proc puts {value} {set ::observed $value}
    }
    foreach {version expected} {8.5.19 0 8.6a1 0 8.6 1 8.6.18 1 9.0 1 9.1.0 1} {
        interp eval $child [list set ::version $version]
        interp eval $child [list source $checker]
        if {[interp eval $child {set ::observed}] ne $expected} {
            error "unexpected result for Tcl $version"
        }
    }
} finally {interp delete $child}
puts "Tcl minimum-version fixtures passed"
