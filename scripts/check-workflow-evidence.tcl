#!/usr/bin/env tclsh
# Validate a manually collected CI evidence ledger, not the remote CI itself.
if {$argc != 3} {
    puts stderr "usage: check-workflow-evidence.tcl MATRIX.tsv CANDIDATE_SHA EVIDENCE.tsv"
    exit 2
}
lassign $argv matrix sha ledger
proc fail {message} {puts stderr $message; exit 1}
proc rows {path header} {
    set fd [open $path r]
    try {
        if {[gets $fd] ne $header} {error "Unexpected header in $path"}
        set result {}
        while {[gets $fd line] >= 0} {
            if {$line eq ""} continue
            set fields [split $line \t]
            if {[llength $fields] != [llength [split $header \t]]} {
                error "Wrong number of fields in $path"
            }
            lappend result $fields
        }
        return $result
    } finally {close $fd}
}
if {![regexp {^[0-9a-f]{40}$} $sha]} {fail "Expected exact candidate commit SHA"}
set expected {}
if {[catch {
    foreach row [rows $matrix "workflow\tjob\tvariant\tscope"] {
        lassign $row workflow job variant scope
        set key [list $workflow $job $variant]
        if {$workflow eq "" || $job eq "" || $variant eq "" ||
            $scope ni {candidate historical-reference} || [dict exists $expected $key]} {
            error "Invalid or duplicate matrix entry: $key"
        }
        dict set expected $key $scope
    }
    set actual {}
    set runjobs {}
    foreach row [rows $ledger "workflow\tjob\tvariant\tstatus\tcheckout\trun_id\tjob_id\tevidence"] {
        lassign $row workflow job variant status checkout run jobid evidence
        set key [list $workflow $job $variant]
        if {![dict exists $expected $key] || [dict exists $actual $key]} {
            error "Unknown or duplicate ledger entry: $key"
        }
        if {$status ni {PASS FAIL SKIP CANCELLED NOT_RUN}} {error "Unknown status: $status"}
        if {$status ne "NOT_RUN"} {
            if {![regexp {^[0-9a-f]{40}$} $checkout] ||
                ![regexp {^[1-9][0-9]*$} $run] ||
                ![regexp {^[1-9][0-9]*$} $jobid] || [string trim $evidence] eq ""} {
                error "Missing run metadata/evidence: $key"
            }
            set runkey [list $run $jobid]
            if {[dict exists $runjobs $runkey]} {error "Duplicate run/job identifier: $runkey"}
            dict set runjobs $runkey $key
            if {[dict get $expected $key] eq "candidate" && $checkout ne $sha} {
                error "Wrong candidate checkout: $key"
            }
        }
        dict set actual $key $status
    }
} err]} {fail $err}
set total 0
set passed 0
set historical 0
puts "workflow\tjob\tvariant\tscope\tstatus"
dict for {key scope} $expected {
    set status NOT_RUN
    if {[dict exists $actual $key]} {set status [dict get $actual $key]}
    puts [join [concat $key [list $scope $status]] \t]
    if {$scope eq "historical-reference"} {incr historical; continue}
    incr total
    if {$status eq "PASS"} {incr passed}
}
puts stderr "Recorded candidate PASS: $passed/$total; historical references: $historical"
if {$total == 0 || $passed != $total} {exit 1}
puts stderr "Ledger complete; independently review remote logs and artifacts before promotion."
