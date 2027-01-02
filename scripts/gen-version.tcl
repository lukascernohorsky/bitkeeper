# SPDX-License-Identifier: Apache-2.0
# Version metadata for plain source trees; native Windows needs no shell.
if {$argc != 1} {error "usage: gen-version.tcl output"}
if {![file exists ../.git] && ([file isdirectory ../.bk] || [file isdirectory ../BitKeeper/etc])} {
    error "Native version generation requires a plain source tree"
}
proc readText {path} {
    set f [open $path r]
    try {return [read $f]} finally {close $f}
}
set reproducible [expr {[info exists env(SOURCE_DATE_EPOCH)] && $env(SOURCE_DATE_EPOCH) ne ""}]
if {[file isfile bkvers.txt]} {
    set data [string trimright [readText bkvers.txt] "\r\n"]
    append data "\n"
} else {
    set stamp ""
    if {$reproducible} {set stamp $env(SOURCE_DATE_EPOCH)}
    if {$stamp eq "" && [file isfile ../.bk-source-epoch]} {
        set stamp [string trim [readText ../.bk-source-epoch]]
    }
    if {$stamp eq ""} {set stamp [clock seconds]}
    if {![regexp {^[0-9]+$} $stamp]} {error "Invalid build epoch"}
    set stamp [string trimleft $stamp 0]
    if {$stamp eq ""} {set stamp 0}
    set utc [clock format $stamp -gmt 1 -format %Y%m%d%H%M%S]
    set data "@VERS\nnone\n@UTC\n$utc\n@TIME\n$stamp\n@TAG\nnone\n"
}
if {$reproducible} {
    set user reproducible@build
} else {
    set user "$::tcl_platform(user)@[info hostname]"
}
append data "@BUILD_USER\n$user\n"
set output [lindex $argv 0]
set f [file tempfile tmp [file join [file dirname [file normalize $output]] .version.XXXXXX]]
try {
    try {
        fconfigure $f -translation lf -encoding utf-8
        puts -nonewline $f $data
    } finally {close $f}
    file rename -force -- $tmp $output
} finally {file delete -- $tmp}
