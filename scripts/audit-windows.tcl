# SPDX-License-Identifier: Apache-2.0
# Read-only source inventory. TSV fields escape backslash, tab and newlines.
# Optional SHA-256 provider: sha256sum-compatible executable (CI only).
if {$argc ni {1 2}} {error "usage: audit-windows.tcl source-root ?sha256sum?"}
set root [file normalize [lindex $argv 0]]
if {![file isfile [file join $root src win32 Makefile]]} {error "missing src/win32/Makefile in $root"}
set hashcmd [lindex $argv 1]
fconfigure stdout -encoding utf-8 -translation lf
proc row {args} {
    set fields {}
    foreach arg $args {lappend fields [string map [list \\ \\\\ \t \\t \r \\r \n \\n] $arg]}
    puts [join $fields \t]
}
proc scan {full rel} {
    global hashcmd
    file lstat $full st
    if {$st(type) eq "link"} {row symlink $rel {} {} {} {} [file readlink $full]; return}
    if {$st(type) eq "directory"} {
        if {[file tail $full] in {.git .bk SCCS}} {return}
        foreach name [lsort -unique [glob -nocomplain -tails -directory $full * .*]] {
            if {$name in {. ..}} {continue}
            set next [expr {$rel eq "" ? $name : "$rel/$name"}]
            scan [file join $full $name] $next
        }
        return
    }
    if {$st(type) ne "file"} {row special $rel {} {} {} {} $st(type); return}
    if {[regexp -nocase {\.(exe|dll)$} $rel]} {
        set f [open $full rb]
        set crc 0
        try {
            while {![eof $f]} {set crc [zlib crc32 [read $f 65536] $crc]}
        } finally {close $f}
        set sha {}
        if {$hashcmd ne ""} {
            set result [exec $hashcmd -- $full]
            if {![regexp {^\\?([0-9a-fA-F]{64})[ \t]} $result -> sha]} {error "invalid SHA-256 result for $rel"}
        }
        row binary $rel {} $st(size) [format %08x $crc] $sha {}
    }
    if {[regexp -nocase {^(license|licence|copying|copyright|notice|readme)([._-].*)?$} [file tail $rel]]} {
        row notice-candidate $rel {} $st(size) {} {} {}
    }
    set f [open $full rb]
    try {
        if {[string first \x00 [read $f 8192]] >= 0} {return}
        seek $f 0
        set n 0
        while {[gets $f line] >= 0} {
            incr n
            set kinds {}
            if {[regexp -nocase {msys|cygwin|mingw|/gnu/bin|BK_USEMSYS} $line]} {lappend kinds windows-env}
            if {[regexp -nocase {\mbk[ \t]+(here|get|gfiles|prs|crypto)\M} $line]} {lappend kinds vcs-command}
            if {[regexp {\m(exec|system|popen|spawn[a-zA-Z0-9_]*|shell)\M} $line]} {lappend kinds external-call}
            if {[llength $kinds]} {row reference $rel $n {} {} {} "[join $kinds ,]: [string range $line 0 319]"}
        }
    } finally {close $f}
}
row kind path line bytes crc32 sha256 detail
scan $root {}
