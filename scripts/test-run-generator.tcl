# SPDX-License-Identifier: Apache-2.0
if {$argc != 1} {error "usage: test-run-generator.tcl runner"}
set runner [file normalize [lindex $argv 0]]
set old [pwd]
set tmp [file tempfile base]
close $tmp
file delete -- $base
file mkdir $base
proc write {path data} {
    set f [open $path w]
    try {puts -nonewline $f $data} finally {close $f}
}
proc run {mode expected} {
    set failed [catch {exec [info nameofexecutable] $::runner $mode $::src 2>@1} msg]
    if {$failed != $expected} {error "unexpected $mode result: $msg"}
}
proc assert_files {present absent} {
    foreach path $present {
        if {![file isfile $path] || [file size $path] == 0} {error "missing output: $path"}
    }
    foreach path $absent {
        if {[file exists $path]} {error "unexpected output: $path"}
    }
}
try {
    set src [file join $base {source space}]
    set obj [file join $base {object space}]
    file mkdir $src $obj
    cd $obj
    write [file join $src cmd.tcl] {
        if {[pwd] ne [lindex $argv 0]} {error "wrong output directory"}
        foreach f {cmd.h cmd.c} {
            set fd [open $f w]; puts $fd $f; close $fd
        }
    }
    run cmd 0
    assert_files {cmd.h cmd.c} {cmd.h.new cmd.c.new}
    # The recovery path must not execute a generator when both outputs exist.
    write [file join $src cmd.tcl] {error "must not run"}
    run cmd-if-missing 0
    file delete cmd.c
    run cmd-if-missing 1
    assert_files {} {cmd.h cmd.c}
    # Failure after partial generation must clean both final and staging files.
    write [file join $src cmd.tcl] {
        foreach f {cmd.h cmd.c.new} {
            set fd [open $f w]; puts $fd partial; close $fd
        }
        error "simulated failure"
    }
    run cmd 1
    assert_files {} {cmd.h cmd.c cmd.h.new cmd.c.new}
    # A successful subprocess without its required outputs is also a failure.
    write [file join $src cmd.tcl] {close [open cmd.h w]}
    run cmd 1
    assert_files {} {cmd.h cmd.c}
    write [file join $src slib.c] sample
    write [file join $src kw2val.tcl] {
        if {![file isfile [lindex $argv 0]]} {error "missing input"}
        set fd [open kw2val_lookup.c w]; puts $fd sample; close $fd
    }
    run kw 0
    assert_files {kw2val_lookup.c} {kw2val_lookup.c.new}
    write [file join $src kw2val.tcl] {
        close [open kw2val_lookup.c.new w]
        error "simulated failure"
    }
    run kw 1
    assert_files {} {kw2val_lookup.c kw2val_lookup.c.new}
    run invalid 1
    foreach path {cmd.h cmd.c kw2val_lookup.c} {
        if {[file exists [file join $src $path]]} {error "source directory modified: $path"}
    }
    puts "Generator invocation and cleanup fixtures passed"
} finally {
    cd $old
    file delete -force -- $base
}
