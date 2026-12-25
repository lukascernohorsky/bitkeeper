#!/usr/bin/env tclsh
# Inspect completed CLI logs only. No target execution or network access.
if {$argc != 2} {
    puts stderr "usage: check-regression-evidence.tcl TEST_SOURCE OUTPUT_DIRECTORY"
    exit 2
}
lassign $argv source output
if {![file isdirectory $source] || ![file isdirectory $output]} {
    puts stderr "Missing test source or output directory"
    exit 2
}
set expected {}
foreach f [glob -nocomplain -directory $source -types f t.*] {
    set n [file tail $f]
    if {[string match *~ $n] || [string match *.swp $n]} continue
    lappend expected $n
}
set expected [lsort -unique $expected]
if {![llength $expected]} {
    puts stderr "No CLI tests selected"
    exit 2
}
set counts [dict create PASS 0 PARTIAL 0 SKIP 0 NO_ASSERTIONS 0 FAIL 0 MISSING 0]
set invalid 0
puts "test\tstatus\tassertions\tskips\tknown_failures"
foreach n $expected {
    set ok 0; set skipped 0; set bugs 0
    set path [file join $output OUT.$n]
    if {[file exists [file join $output BAD.$n]]} {
        set status FAIL
    } elseif {![file isfile $path] || [file size $path] == 0} {
        set status MISSING
    } else {
        set fd [open $path r]
        set complete 0
        set errors 0
        while {[gets $fd line] >= 0} {
            if {[regexp {OK$} $line]} {incr ok}
            if {[regexp {\.skipped$} $line]} {incr skipped}
            if {[regexp {\.\.failed \(bug} $line]} {incr bugs}
            if {$line eq "All requested tests passed, must be my lucky day"} {incr complete}
            if {[regexp {^(ERROR:|Not your lucky day|failure of )} $line]} {incr errors}
        }
        close $fd
        if {$complete != 1 || $errors} {
            set status FAIL
        } elseif {$ok > 0 && ($skipped || $bugs)} {
            set status PARTIAL
        } elseif {$ok > 0} {
            set status PASS
        } elseif {$skipped || $bugs} {
            set status SKIP
        } else {
            set status NO_ASSERTIONS
        }
    }
    dict incr counts $status
    if {$status in {FAIL MISSING}} {set invalid 1}
    puts [join [list $n $status $ok $skipped $bugs] \t]
}
# Stale or mistakenly selected test output must not count toward this suite.
foreach path [glob -nocomplain -directory $output OUT.t.* BAD.t.*] {
    if {[string range [file tail $path] 4 end] ni $expected} {
        puts stderr "Unexpected output: [file tail $path]"
        set invalid 1
    }
}
puts stderr "CLI evidence: [llength $expected] expected; $counts"
if {$invalid} {exit 1}
if {[dict get $counts PASS] == [llength $expected]} {
    puts stderr "All CLI logs have positive assertion evidence."
} else {
    puts stderr "Evidence complete, but some tests are partial, skipped or have no positive assertion. Review before qualification."
}
