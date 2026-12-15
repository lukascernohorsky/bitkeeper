# SPDX-License-Identifier: Apache-2.0
# Exercise the Tcl staging path without executing any historical binaries.
if {$argc != 1} {error "usage: test-stage-msys.tcl stage-script"}
set stage [file normalize [lindex $argv 0]]
set root [file normalize [file join [pwd] "msys-stage-test-[pid]"]]
if {[file exists $root]} {error "fixture directory already exists"}
proc writefile {path data} {
    file mkdir [file dirname $path]
    set f [open $path wb]
    try {puts -nonewline $f $data} finally {close $f}
}
proc readfile {path} {
    set f [open $path rb]
    try {return [read $f]} finally {close $f}
}
proc assert {condition} {
    if {![uplevel 1 [list expr $condition]]} {error "assertion failed: $condition"}
}
proc runstage {source dest manifest} {
    exec [info nameofexecutable] $::stage $source $dest $manifest
}
try {
    set src [file join $root "source tree"]
    set dst [file join $root "stage tree"]
    set manifest [file join $root manifest]
    set content "bin/sh.exe\nbin/msys-1.0.dll\netc/profile\n"
    writefile $manifest $content
    writefile [file join $src bin sh.exe] "\x00\xffshell"
    writefile [file join $src bin msys-1.0.dll] dll
    writefile [file join $src etc profile] profile
    writefile [file join $src bin rxvt.exe] excluded
    writefile [file join $src bin extra.exe] unlisted
    writefile [file join $dst bin rxvt.exe] stale
    runstage $src $dst $manifest
    assert {[readfile [file join $dst bin sh.exe]] eq [readfile [file join $src bin sh.exe]]}
    assert {[readfile [file join $dst etc profile]] eq "profile"}
    assert {![file exists [file join $dst bin rxvt.exe]]}
    assert {![file exists [file join $dst bin extra.exe]]}
    assert {[file isdirectory [file join $dst tmp]]}
    runstage $src $dst $manifest
    set rejected [file join $root rejected]
    foreach extra {../escape bin/missing.exe BIN/SH.EXE bin/rxvt.exe} {
        writefile $manifest "$content$extra\n"
        assert {[catch {runstage $src $rejected $manifest}]}
        assert {![file exists $rejected]}
    }
    writefile $manifest $content
    assert {[catch {runstage $src [file join $src output] $manifest}]}
    file delete [file join $src etc profile]
    assert {[catch {runstage $src $rejected $manifest}]}
    assert {![file exists $rejected]}
    if {$::tcl_platform(platform) eq "unix"} {
        writefile [file join $root outside] outside
        file link -symbolic [file join $src etc profile] [file join $root outside]
        assert {[catch {runstage $src $rejected $manifest}]}
        assert {![file exists $rejected]}
        file delete [file join $src etc profile]
        writefile [file join $src etc profile] profile
        file mkdir $rejected
        file link -symbolic [file join $rejected bin] [file join $src bin]
        assert {[catch {runstage $src $rejected $manifest}]}
    }
    puts "MSYS staging fixture passed"
} finally {file delete -force -- $root}
