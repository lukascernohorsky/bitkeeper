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

source [file join [file dirname [lindex $argv 0]] runtime-probe.tcl]
foreach {tcl tk code} {
    8.5.19 8.5.19 1
    8.6.0 8.6.18 10806
    8.6.18 9.1.0 1
    9.0.4 9.0.4 10900
    9.1.0 9.1.0 10901
    9.2.0 9.2.2 10902
    9.1.0 9.0.4 1
    9.1.0 {} 1
} {
    assertEqual [runtimeCode $tcl $tk] $code "Runtime pair $tcl / $tk"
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
    proc ::bkinstall::applyPackage {action path features} {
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

# Use disposable registry keys, never the real shell settings of the runner.
if {$::tcl_platform(platform) eq "windows"} {
    set tempChannel [file tempfile work]
    ::close $tempChannel
    file delete -- $work
    file mkdir $work
    set base "HKEY_CURRENT_USER\\Software\\BKSetupTest-[pid]-[clock clicks]"
    if {[::bkinstall::hasKey $base]} {error "Registry fixture collision"}
    set ::bkinstall::owner "$base\\owner"
    set ::bkinstall::environment "$base\\environment"
    set ::bkinstall::apps "$base\\apps"
    set ::bkinstall::context "$base\\context"
    set reg ::tcl::registry
    $reg set $base
    try {
        foreach which {desktop programs} {
            ::bkinstall::folder $which
            file mkdir [file join $work $which]
        }
        proc ::bkinstall::folder {which} {return [file join $::work $which]}
        set opts {start desktop apps path explorer}
        set native [file nativename $originalRoot]
        $reg set $::bkinstall::environment Path {C:\original} expand_sz
        ::bkinstall::addIntegration $originalRoot {}
        assertEqual [::bkinstall::hasKey $::bkinstall::owner] 0 "No shell changes requested"
        ::bkinstall::addIntegration $originalRoot $opts
        set links [::bkinstall::shortcuts $opts]
        dict for {id path} $links {
            if {![file isfile $path] || ![file size $path]} {error "Missing $id shortcut"}
        }
        assertEqual [$reg get $::bkinstall::apps UninstallString] "\"$native\\setup.exe\" --remove" "Uninstall command"
        assertEqual [$reg get "$::bkinstall::context\\command" ""] "\"$native\\setup.exe\" --terminal \"%1\"" "Folder verb"
        assertEqual [$reg get $::bkinstall::environment Path] "C:\\original;$native" "User PATH"
        $reg set $::bkinstall::environment Path "C:\\original;$native;C:\\later" expand_sz
        set modified [dict get $links Desktop]
        set ch [open $modified w]
        puts $ch "user replacement"
        ::close $ch
        ::bkinstall::removeIntegration $originalRoot
        assertEqual [$reg get $::bkinstall::environment Path] {C:\original;C:\later} "Retain PATH edits"
        assertEqual [file exists $modified] 1 "Retain replacement shortcut"
        assertEqual [file exists [dict get $links Help]] 0 "Remove help shortcut"
        foreach key {owner apps context} {
            assertEqual [::bkinstall::hasKey [set ::bkinstall::$key]] 0 "Remove $key"
        }
        assertEqual [catch {::bkinstall::addIntegration $originalRoot $opts}] 1 "Shortcut collision"
        $reg set $::bkinstall::environment Path $native sz
        ::bkinstall::addIntegration $originalRoot {path}
        ::bkinstall::removeIntegration $originalRoot
        assertEqual [$reg get $::bkinstall::environment Path] $native "Do not remove existing PATH"
    } finally {
        $reg delete $base
        file delete -force -- $work
    }
    puts BK_WINDOWS_SHELL_INTEGRATION_OK
}
