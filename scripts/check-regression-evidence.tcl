#!/usr/bin/env tclsh
# Inspect completed CLI logs only. No target execution or network access.
if {$argc ni {9 11}} {
    puts stderr "usage: check-regression-evidence.tcl --begin|--check TEST_SOURCE OUTPUT_DIRECTORY RECEIPT RUN ATTEMPT CHECKOUT TREE LAYOUT ?SHARD_INDEX SHARD_COUNT?"
    exit 2
}
lassign $argv action source output receipt run attempt checkout tree layout shard shards
if {$argc == 9} {set shard 0; set shards 1}
proc fail {message} {puts stderr $message; exit 1}
if {$action ni {--begin --check} || ![file isdirectory $source] ||
    ![regexp {^[1-9][0-9]*$} $run] || ![regexp {^[1-9][0-9]*$} $attempt] ||
    ![regexp {^[0-9a-f]{40}$} $checkout] || ![regexp {^[0-9a-f]{40}$} $tree] ||
    $layout ni {in-tree object} ||
    ![regexp {^[0-9]$} $shard] || ![regexp {^[1-9]$} $shards] || $shard >= $shards} {
    fail "Invalid regression qualification context"
}
set source [file normalize $source]
set output [file normalize $output]
set context [list $source $output $run $attempt $checkout $tree $layout $shard $shards]
# The checkout may be writable in the in-tree lane. Bind the expected
# test names and copied fixture contents before any build or test runs.
# The receipt is local evidence, not a signature.
proc hashCommand {} {
    foreach {tool args mode} {sha256sum {} sum sha256 {-q} bsd shasum {-a 256} sum} {
        set exe [auto_execok $tool]
        if {$exe ne {}} {return [list [concat $exe $args] $mode]}
    }
    fail "No SHA256 provider for regression input inventory"
}
proc hashInput {path command mode} {
    if {[catch {exec {*}$command < $path} value]} {
        fail "Unable to hash regression input: $path"
    }
    if {$mode eq "bsd"} {
        if {![regexp {^[0-9a-f]{64}$} $value]} {fail "Invalid regression input digest: $path"}
        return $value
    }
    if {![regexp {^([0-9a-f]{64})  -$} $value -> digest]} {
        fail "Invalid regression input digest: $path"
    }
    return $digest
}
proc copiedInput {name} {
    if {[string match *~ $name] || [string match *.swp $name]} {return 0}
    foreach pattern {t.* g.* i.* h.* x.* strace.* *.tcl *.sh Makefile VALGRIND setup simple-interface.setup egrep-illumos test_list.txt win32} {
        if {[string match $pattern $name]} {return 1}
    }
    return 0
}
proc hashEntry {root relative command mode} {
    set path [file join $root $relative]
    if {[file type $path] eq "file"} {
        return [list [list $relative [hashInput $path $command $mode]]]
    }
    # The historical copied win32 fixture tree is the only selected
    # subdirectory. Do not follow links or include generated output.
    if {[file type $path] ne "directory" ||
        ($relative ne "win32" && ![string match win32/* $relative])} {
        fail "Unexpected regression input type: $path"
    }
    set items {}
    foreach entry [lsort -unique [glob -nocomplain -tails -directory $path * .*]] {
        if {$entry in {. ..} || [string match *~ $entry] || [string match *.swp $entry]} continue
        lappend items {*}[hashEntry $root [file join $relative $entry] $command $mode]
    }
    return $items
}
proc inputInventory {root} {
    lassign [hashCommand] command mode
    set inputs {}
    set expected {}
    foreach name [lsort -unique [glob -nocomplain -tails -directory $root *]] {
        if {![copiedInput $name]} continue
        if {[string match t.* $name]} {
            if {![regexp {^t\.[A-Za-z0-9_.+@-]+$} $name] || [file type [file join $root $name]] ne "file"} {
                fail "Invalid CLI test input: $name"
            }
            lappend expected $name
        }
        lappend inputs {*}[hashEntry $root $name $command $mode]
    }
    if {![llength $expected]} {fail "No CLI tests selected"}
    # These are actual common source inputs to every CLI test.
    set names [lmap item $inputs {lindex $item 0}]
    foreach name {Makefile setup doit.sh} {
        if {$name ni $names} {fail "Missing regression harness input: $name"}
    }
    return [list $expected $inputs]
}
proc selectShard {names shard shards} {
    set selected {}
    set index 0
    foreach name $names {
        if {$index % $shards == $shard} {lappend selected $name}
        incr index
    }
    if {![llength $selected]} {fail "Empty CLI shard"}
    return $selected
}
if {$action eq "--begin"} {
    # Never accept make targets left behind by a previous test run.
    if {[llength [glob -nocomplain -directory $output OUT.t.* BAD.t.*]]} {
        fail "Existing regression outputs; start from a clean output directory"
    }
    set inventory [inputInventory $source]
    set selected [selectShard [lindex $inventory 0] $shard $shards]
    # Exclusive creation prevents accidental reuse of a receipt.
    set fd [open $receipt {WRONLY CREAT EXCL}]
    puts $fd [list 2 [clock seconds] $context $inventory]
    close $fd
    if {$argc == 11} {puts [join $selected "\n"]}
    exit 0
}
if {![file isdirectory $output] || ![file isfile $receipt] || [file type $receipt] ne "file"} {
    fail "Missing output directory or fresh-run receipt"
}
set fd [open $receipt r]
set saved [string trimright [read $fd] "\n"]
close $fd
if {[catch {llength $saved} count] || $count != 4 ||
    [lindex $saved 0] ne "2" || [lindex $saved 2] ne $context ||
    ![string is integer -strict [lindex $saved 1]]} {
    fail "Receipt does not match this run, checkout and layout (version 2 required)"
}
set started [lindex $saved 1]
if {$started <= 0 || $started > [clock seconds]} {fail "Invalid receipt time"}
set recordedInventory [lindex $saved 3]
if {[inputInventory $source] ne $recordedInventory} {
    fail "Regression source inputs changed since begin"
}
if {$layout eq "object"} {
    set copy [file dirname $output]
    if {$copy eq $source || ![file isdirectory $copy] || [inputInventory $copy] ne $recordedInventory} {
        fail "Object regression input copy does not match the recorded source"
    }
}
lassign $recordedInventory expected inputs
set expected [selectShard $expected $shard $shards]
set counts [dict create PASS 0 PARTIAL 0 SKIP 0 NO_ASSERTIONS 0 FAIL 0 MISSING 0]
set invalid 0
puts "test\tstatus\tassertions\tskips\tknown_failures"
foreach n $expected {
    set ok 0; set skipped 0; set bugs 0
    set path [file join $output OUT.$n]
    if {![catch {file type [file join $output BAD.$n]}]} {
        set status FAIL
    } elseif {[catch {file type $path} kind]} {
        set status MISSING
    } elseif {$kind ne "file"} {
        puts stderr "Unexpected output type: $n"
        set status FAIL
    } elseif {[file size $path] == 0} {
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
puts stderr "CLI evidence: run $run attempt $attempt checkout $checkout tree $tree layout $layout shard $shard/$shards; [llength $expected] expected; $counts"
if {$invalid} {exit 1}
if {[dict get $counts PASS] == [llength $expected]} {
    puts stderr "All CLI logs have positive assertion evidence."
} else {
    puts stderr "Evidence complete, but some tests are partial, skipped or have no positive assertion. Review before qualification."
}
