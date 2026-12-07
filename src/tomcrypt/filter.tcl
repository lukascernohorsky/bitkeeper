#!/usr/bin/env tclsh
# Filter everything between START_INS and END_INS and insert the contents of
# another file at that location, mirroring the original Perl helper.

if {[llength $argv] != 2} {
    puts stderr "usage: tclsh filter.tcl <dst> <ins>"
    exit 1
}

set dst [lindex $argv 0]
set ins [lindex $argv 1]

set insChan [open $ins rb]
try {
    set replacement [read $insChan]
} finally {
    close $insChan
}

set srcChan [open $dst rb]
try {
    set outChan [open tmp.delme wb]
    try {
        set inserting 0
        while {[gets $srcChan line] >= 0} {
            if {![eof $srcChan]} { append line "\n" }
            if {[string first START_INS $line] >= 0} {
                puts -nonewline $outChan $line$replacement
                set replacement ""
                set inserting 1
            } elseif {[string first END_INS $line] >= 0} {
                puts -nonewline $outChan $line
                set inserting 0
            } elseif {!$inserting} {
                puts -nonewline $outChan $line
            }
        }
    } finally {
        close $outChan
    }
} finally {
    close $srcChan
}
