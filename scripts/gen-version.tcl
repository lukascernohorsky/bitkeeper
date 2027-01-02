# SPDX-License-Identifier: Apache-2.0
# Version metadata for plain source trees; native Windows needs no shell.
# Unix may request the historical local Git timestamp fallback.
if {$argc < 1 || $argc > 2 || ($argc == 2 && [lindex $argv 1] ne "--git-fallback")} {
    error "usage: gen-version.tcl output|--stdout ?--git-fallback?"
}
if {![file exists ../.git] && ([file isdirectory ../.bk] || [file isdirectory ../BitKeeper/etc])} {
    error "Native version generation requires a plain source tree"
}
proc readBytes {path} {
    set f [open $path rb]
    try {return [read $f]} finally {close $f}
}
proc canonicalEpoch {stamp} {
    if {![regexp {^[0-9]+$} $stamp]} {error "Invalid build epoch"}
    set stamp [string trimleft $stamp 0]
    if {$stamp eq ""} {set stamp 0}
    # Tcl treats leading zeroes as octal; validate the canonical decimal
    # value and its representable UTC format before publishing anything.
    set utc [clock format $stamp -gmt 1 -format %Y%m%d%H%M%S]
    if {![regexp {^[0-9]{14}$} $utc]} {error "Build epoch exceeds version timestamp range"}
    return [list $stamp $utc]
}
# Source archives carry the original revision identity; keep all their
# records (including unknown and escaped values) except old BUILD_USER.
# The historical hash stream permits a terminal @ record separator.
proc archivedVersion {data} {
    set data [string map [list "\r\n" "\n" "\r" "\n"] $data]
    set lines [split $data "\n"]
    if {[lindex $lines end] eq ""} {set lines [lrange $lines 0 end-1]}
    set keep {}
    set counts {}
    set values {}
    set key {}
    set terminated 0
    foreach line $lines {
        if {$terminated} {
            if {$line ne ""} {error "Unexpected data after version record separator"}
            continue
        }
        if {$line eq "@"} {set terminated 1; continue}
        if {[string index $line 0] eq "@" && [string index $line 1] ne "@"} {
            set key [string range $line 1 end]
            dict incr counts $key
            if {$key ni {BUILD_USER {BUILD_USER base64}}} {lappend keep $line}
        } else {
            if {$key eq ""} {error "Version metadata lacks a record header"}
            if {$key ni {BUILD_USER {BUILD_USER base64}}} {lappend keep $line}
            if {$line ne ""} {dict set values $key 1}
        }
    }
    foreach field {VERS UTC TIME TAG} {
        if {![dict exists $counts $field] || [dict get $counts $field] != 1 ||
            ($field ne "TAG" && ![dict exists $values $field])} {
            error "Missing, empty or repeated @$field in source version"
        }
    }
    return [list [join $keep "\n"] $terminated]
}
set reproducible [expr {[info exists env(SOURCE_DATE_EPOCH)] && $env(SOURCE_DATE_EPOCH) ne ""}]
if {$reproducible} {lassign [canonicalEpoch $env(SOURCE_DATE_EPOCH)] stamp utc}
set terminated 0
if {[file isfile bkvers.txt]} {
    lassign [archivedVersion [readBytes bkvers.txt]] data terminated
} else {
    if {!$reproducible} {
        if {[file isfile ../.bk-source-epoch]} {
            set candidate [string trim [readBytes ../.bk-source-epoch]]
        } elseif {$argc == 2 && [file exists ../.git] && ![catch {exec git log -1 --format=%ct} candidate] && $candidate ne ""} {
            # No network access: only the local Git history is read.
        } else {
            set candidate [clock seconds]
        }
        lassign [canonicalEpoch $candidate] stamp utc
    }
    set data "@VERS\nnone\n@UTC\n$utc\n@TIME\n$stamp\n@TAG\nnone"
}
if {$reproducible} {
    set user reproducible@build
} else {
    set user "$::tcl_platform(user)@[info hostname]"
}
append data "\n@BUILD_USER\n" [encoding convertto utf-8 $user] "\n"
if {$terminated} {append data "@\n"}
set output [lindex $argv 0]
if {$output eq "--stdout"} {
    fconfigure stdout -translation binary
    puts -nonewline stdout $data
    exit 0
}
if {[file isfile $output] && [readBytes $output] eq $data} {exit 0}
set f [file tempfile tmp [file join [file dirname [file normalize $output]] .version.XXXXXX]]
try {
    try {
        fconfigure $f -translation binary
        puts -nonewline $f $data
    } finally {close $f}
    file rename -force -- $tmp $output
} finally {file delete -- $tmp}
