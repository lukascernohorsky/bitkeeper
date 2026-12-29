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
    # Each separately qualified package job/variant is required.
    # Never count an earlier snapshot or one RPM dispatch for all targets.
    set requiredKeys {
        {alpine-nogui.yml alpine-cli default}
        {arch-nogui.yml arch-cli default}
        {build-deps.yml freebsd-package series=8.6,tcl=tcl86,tk=,profile=cli}
        {build-deps.yml freebsd-package series=9.1,tcl=tcl,tk=,profile=cli}
        {debian-nogui.yml cli-package id=debian13}
        {debian-nogui.yml cli-package id=ubuntu24}
        {debian-nogui.yml cli-package id=ubuntu26}
        {gentoo-nogui.yml gentoo-cli default}
        {rpm-nogui.yml rpm-cli target=fedora-44}
        {rpm-nogui.yml rpm-cli target=almalinux-10}
        {rpm-nogui.yml rpm-cli target=opensuse-leap-16.0}
        {rpm-nogui.yml rpm-cli target=opensuse-tumbleweed}
        {ubuntu-packages.yml ubuntu release=debian13}
        {ubuntu-packages.yml ubuntu release=24.04}
        {ubuntu-packages.yml ubuntu release=26.04}
    }
    foreach key $requiredKeys {
        set matches {}
        set pos 0
        foreach row $lines {
            if {[lrange [split $row \t] 0 2] eq $key} {lappend matches $pos}
            incr pos
        }
        if {[llength $matches] != 1} {error "Missing or repeated package qualification lane: $key"}
        set pos [lindex $matches 0]
        set fields [split [lindex $lines $pos] \t]
        audit [lreplace $lines $pos $pos] 1
        audit [lreplace $lines $pos $pos [join [lreplace $fields 4 4 $historical] \t]] 1
    }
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
    puts "PASS: $n synthetic entries; ten incomplete/invalid ledger cases plus [expr {2 * [llength $requiredKeys]}] missing/wrong-checkout package lane cases"
} finally {file delete -force $work}
