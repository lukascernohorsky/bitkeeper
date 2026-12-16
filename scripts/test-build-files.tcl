# SPDX-License-Identifier: Apache-2.0
# Exercise the actual filesystem helper, including paths containing spaces.
set tool [file join [file dirname [file normalize [info script]]] build-files.tcl]
set tcl [info nameofexecutable]
set f [file tempfile tmp]
close $f
file delete -- $tmp
try {
    set dir [file join $tmp "dir with spaces"]
    exec $tcl $tool mkdir $dir
    set header [file join $dir system.h]
    set data "#define EXAMPLE 42\n"
    set f [open $header wb]
    try {puts -nonewline $f $data} finally {close $f}
    file mtime $header 1234567890
    exec $tcl $tool touch $header
    if {[file mtime $header] <= 1234567890} {error "Header timestamp was not refreshed"}
    set f [open $header rb]
    try {set actual [read $f]} finally {close $f}
    if {$actual ne $data} {error "Header contents changed"}
    set missing [file join $dir missing.h]
    if {![catch {exec $tcl $tool touch $missing}] || [file exists $missing]} {
        error "Missing header was accepted or created"
    }
    if {![catch {exec $tcl $tool touch $dir}]} {error "Directory was accepted as a header"}
    if {![catch {exec $tcl $tool delete $dir}]} {error "Directory deletion was accepted"}
    exec $tcl $tool delete $header $missing
    if {[file exists $header] || ![file isdirectory $dir]} {error "Incorrect deletion"}
    puts "Portable build filesystem fixtures passed"
} finally {file delete -force -- $tmp}
