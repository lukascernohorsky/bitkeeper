# SPDX-License-Identifier: Apache-2.0
# Headless regression for the exact setup script shipped in the GUI archive.
if {[llength $argv] != 1} {
    error "Usage: tclsh test-windows-setup.tcl path/to/setup.tcl"
}
source [lindex $argv 0]

proc assertEqual {actual expected message} {
    if {$actual ne $expected} {
        error "$message: expected <$expected>, got <$actual>"
    }
}

# A local procedure can silently intercept a Tcl core or global command.
# In particular, ::bksetup::close formerly intercepted channel closes.
foreach command [info procs ::bksetup::*] {
    set global ::[namespace tail $command]
    if {[llength [info commands $global]]} {
        error "$command shadows global command $global"
    }
}

set tempChannel [file tempfile work]
::close $tempChannel
file delete -- $work
file mkdir $work
set originalRoot $::bksetup::root
try {
    set ::bksetup::root $work
    set before [lsort [chan names]]
    file mkdir [file join $work runtime]
    set versionFile [file join $work runtime version.txt]
    set ch [open $versionFile w]
    try {
        puts $ch " [info patchlevel] "
    } finally {
        ::close $ch
    }
    assertEqual [::bksetup::readRuntimeVersion] [info patchlevel] "Read and trim version"
    assertEqual [lsort [chan names]] $before "Version reader leaked a channel"
    file delete -- $versionFile
    assertEqual [catch {::bksetup::readRuntimeVersion}] 1 "Missing version file accepted"

    set reportFile [file join $work result.txt]
    set expected "BK_SETUP_PRIVATE_GUI_OK [info patchlevel]"
    ::bksetup::report $reportFile $expected
    assertEqual [lsort [chan names]] $before "Report writer leaked a channel"
    assertEqual [catch {::bksetup::report $reportFile unexpected}] 1 "Report overwrite accepted"
    assertEqual [lsort [chan names]] $before "Failed report writer leaked a channel"
    set ch [open $reportFile r]
    try {
        assertEqual [read $ch] "$expected\n" "Report content"
    } finally {
        ::close $ch
    }
} finally {
    set ::bksetup::root $originalRoot
    file delete -force -- $work
}
puts "BK_SETUP_TCL_REGRESSION_OK [info patchlevel]"

# Drive the actual button handler without Tk. A successful transaction needs
# no console output, and a failure cannot be turned into success by its text.
proc ::bksetup::controls {enabled} {set ::enabled $enabled}
proc ::bksetup::log {message} {set ::logged $message}
rename ::bkinstall::applyPackage ::bkinstall::savedApply
try {
    proc ::bkinstall::applyPackage {action path} {
        if {$action eq "Update"} {error "BK_WINDOWS_INSTALL_OK action=Update"}
        return ""
    }
    set ::bksetup::testing 1
    set ::bksetup::destination [file join [file dirname $originalRoot] {mock destination}]
    foreach action {Install Update Uninstall} {
        ::bksetup::operation $action
        assertEqual $::bksetup::lastCode [expr {$action eq "Update"}] "Wrong GUI result for $action"
        assertEqual $::bksetup::busy 0 "GUI stayed busy"
        assertEqual $::enabled 1 "Controls stayed disabled"
    }
} finally {
    rename ::bkinstall::applyPackage {}
    rename ::bkinstall::savedApply ::bkinstall::applyPackage
}
puts BK_SETUP_DIRECT_TCL_OK
