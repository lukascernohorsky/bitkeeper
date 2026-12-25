#!/usr/bin/env tclsh
# Inspect completed CLI logs only. No target execution or network access.
if {$argc != 9} {
    puts stderr "usage: check-regression-evidence.tcl --begin|--check TEST_SOURCE OUTPUT_DIRECTORY RECEIPT RUN ATTEMPT CHECKOUT TREE LAYOUT"
    exit 2
}
lassign $argv action source output receipt run attempt checkout tree layout
proc fail {message} {puts stderr $message; exit 1}
if {$action ni {--begin --check} || ![file isdirectory $source] ||
    ![regexp {^[1-9][0-9]*$} $run] || ![regexp {^[1-9][0-9]*$} $attempt] ||
    ![regexp {^[0-9a-f]{40}$} $checkout] || ![regexp {^[0-9a-f]{40}$} $tree] ||
    $layout ni {in-tree object}} {
    fail "Invalid regression qualification context"
}
set source [file normalize $source]
set output [file normalize $output]
set context [list $source $output $run $attempt $checkout $tree $layout]
if {$action eq "--begin"} {
    # Never accept make targets left behind by a previous test run.
    if {[llength [glob -nocomplain -directory $output OUT.t.* BAD.t.*]]} {
        fail "Existing regression outputs; start from a clean output directory"
    }
    # Exclusive creation prevents accidental reuse of a receipt.
    set fd [open $receipt {WRONLY CREAT EXCL}]
    puts $fd [linsert $context 0 [clock seconds]]
    close $fd
    exit 0
}
if {![file isdirectory $output] || ![file isfile $receipt]} {
    fail "Missing output directory or fresh-run receipt"
}
set fd [open $receipt r]
set saved [string trimright [read $fd] "\n"]
close $fd
if {[catch {llength $saved} count] || $count != 8 ||
    [lrange $saved 1 end] ne $context ||
    ![string is integer -strict [lindex $saved 0]]} {
    fail "Receipt does not match this run, checkout and layout"
}
set started [lindex $saved 0]
if {$started <= 0 || $started > [clock seconds]} {fail "Invalid receipt time"}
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
    } elseif {[file mtime $path] < $started} {
        puts stderr "Stale output: $n"
        set status FAIL
    } else {
        set fd [open $path r]
        set complete 0
        set errors 0
        while {[gets $fd line] >= 0} {
            if {[regexp {^.*\.OK$} $line]} {incr ok}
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
puts stderr "CLI evidence: run $run attempt $attempt checkout $checkout tree $tree layout $layout; [llength $expected] expected; $counts"
if {$invalid} {exit 1}
if {[dict get $counts PASS] == [llength $expected]} {
    puts stderr "All CLI logs have positive assertion evidence."
} else {
    puts stderr "Evidence complete, but some tests are partial, skipped or have no positive assertion. Review before qualification."
}
