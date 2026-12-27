#!/usr/bin/env tclsh
set root [file dirname [file normalize [info script]]]
set work [file tempfile marker]
close $work
set work $marker
file delete $work
file mkdir $work
proc put {path value} {set fd [open $path w]; puts $fd $value; close $fd}
set matrix [file join $root .. packaging qualification workflow-matrix.tsv]
set ledger [file join $work evidence.tsv]
set sha [string repeat a 40]
set historical [string repeat b 40]
set head "workflow\tjob\tvariant\tstatus\tcheckout\trun_id\tjob_id\tevidence"
proc audit {rows expected} {
    put $::ledger [join [linsert $rows 0 $::head] \n]
    set failed [catch {exec [info nameofexecutable] [file join $::root check-workflow-evidence.tcl] $::matrix $::sha $::ledger 2>@1} result]
    if {$failed != $expected} {error "Unexpected result: $result"}
    return $result
}
try {
    set fd [open $matrix r]; gets $fd
    set lines {}; set n 0
    while {[gets $fd line] >= 0} {
        if {$line eq ""} continue
        lassign [split $line \t] workflow job variant scope
        incr n
        if {$scope eq "candidate"} {set commit $sha} else {set commit $historical}
        lappend lines [join [list $workflow $job $variant PASS $commit 123 $n "synthetic fixture only"] \t]
    }
    close $fd
    if {$n == 0} {error "Empty matrix"}
    audit $lines 0
    audit [lrange $lines 1 end] 1
    audit [linsert $lines end [lindex $lines 0]] 1
    set first [split [lindex $lines 0] \t]
    foreach status {FAIL SKIP CANCELLED NOT_RUN} {
        audit [lreplace $lines 0 0 [join [lreplace $first 3 3 $status] \t]] 1
    }
    audit [lreplace $lines 0 0 [join [lreplace $first 4 4 $historical] \t]] 1
    audit [lreplace $lines 0 0 [join [lreplace $first 7 7 ""] \t]] 1
    audit [lreplace $lines 0 0 [join [lreplace $first 0 0 unknown.yml] \t]] 1
    set second [split [lindex $lines 1] \t]
    audit [lreplace $lines 1 1 [join [lreplace $second 6 6 [lindex $first 6]] \t]] 1
    puts "PASS: $n synthetic entries; ten incomplete/invalid ledger cases"
} finally {file delete -force $work}
