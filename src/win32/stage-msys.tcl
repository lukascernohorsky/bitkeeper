# SPDX-License-Identifier: Apache-2.0
# Transitional staging of existing MSYS files, not a license approval.
# No network, VCS, archive extraction, or target executable is used.
if {$argc != 3} {error "usage: stage-msys.tcl source destination manifest"}
lassign $argv source dest manifest
set source [file normalize $source]
set dest [file normalize $dest]
proc inside {a b} {
    set a [file split $a]
    set b [file split $b]
    if {[llength $a] < [llength $b]} {return 0}
    set prefix [lrange $a 0 [expr {[llength $b] - 1}]]
    if {$::tcl_platform(platform) eq "windows"} {
        return [string equal -nocase $prefix $b]
    }
    return [string equal $prefix $b]
}
if {[inside $source $dest] || [inside $dest $source]} {error "overlapping MSYS source and destination"}
# Check intermediate components as well as the leaf; never follow a link.
proc checkpath {root parts leaf required} {
    set path $root
    foreach part $parts {
        set path [file join $path $part]
        if {[catch {file lstat $path st}]} {
            if {$required || [file exists $path]} {error "cannot inspect $path"}
            continue
        }
        set expected [expr {$path eq [file join $root {*}$parts] ? $leaf : "directory"}]
        if {$st(type) ne $expected} {error "expected $expected: $path"}
    }
    return $path
}
if {![file isdirectory $source]} {error "missing MSYS source: $source"}
set f [open $manifest r]
try {set lines [split [read $f] \n]} finally {close $f}
set entries {}
set seen [dict create]
foreach rel $lines {
    if {$rel eq "" || [string index $rel 0] eq "#"} {continue}
    if {![regexp {^[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)*$} $rel]} {error "invalid manifest path: $rel"}
    set parts [split $rel /]
    if {"." in $parts || ".." in $parts || [string tolower $rel] eq "bin/rxvt.exe"} {error "excluded manifest path: $rel"}
    set key [string tolower $rel]
    if {[dict exists $seen $key]} {error "duplicate manifest path: $rel"}
    dict set seen $key 1
    set src [checkpath $source $parts file 1]
    if {[file size $src] == 0} {error "empty MSYS file: $src"}
    set target [checkpath $dest $parts file 0]
    lappend entries [list $src $target]
}
foreach required {bin/sh.exe bin/msys-1.0.dll} {
    if {![dict exists $seen $required]} {error "missing manifest entry: $required"}
}
# Reject a stale rxvt link/directory; preserve the old exclusion of rxvt.exe.
set rxvt [checkpath $dest {bin rxvt.exe} file 0]
set tmp [checkpath $dest {tmp} directory 0]
foreach entry $entries {
    lassign $entry src target
    file mkdir [file dirname $target]
    file copy -force -- $src $target
}
file delete -- $rxvt
file mkdir $tmp
