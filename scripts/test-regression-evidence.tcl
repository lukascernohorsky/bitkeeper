#!/usr/bin/env tclsh
set root [file dirname [file normalize [info script]]]
set work [file tempfile marker]
close $work
set work $marker
file delete $work
file mkdir $work
proc writeFixture {p s} {
    set f [open $p w]; puts $f $s; close $f
}
set sha [string repeat a 40]
set tree [string repeat b 40]
set receipt [file join $work receipt]
proc audit {src out expected {action --check} {run 123} {attempt 1} {checkout ""} {layout in-tree}} {
    if {$checkout eq ""} {set checkout $::sha}
    set failed [catch {exec [info nameofexecutable] [file join $::root check-regression-evidence.tcl] $action $src $out $::receipt $run $attempt $checkout $::tree $layout 2>@1} result]
    if {$failed != $expected} {error "unexpected verifier result: $result"}
    return $result
}
try {
    set src [file join $work source]
    set out [file join $work output]
    file mkdir $src $out
    audit $src $out 0 --begin
    set finish "All requested tests passed, must be my lucky day"
    foreach name {pass partial skip silent fail missing} {
        writeFixture [file join $src t.$name] fixture
    }
    writeFixture [file join $out OUT.t.pass] "ordinary check...OK\n$finish"
    writeFixture [file join $out OUT.t.partial] "check...OK\noptional...skipped\n$finish"
    writeFixture [file join $out OUT.t.skip] "optional...skipped\n$finish"
    writeFixture [file join $out OUT.t.silent] $finish
    writeFixture [file join $out OUT.t.fail] "check...OK"
    set report [audit $src $out 1]
    foreach {test status} {pass PASS partial PARTIAL skip SKIP silent NO_ASSERTIONS fail FAIL missing MISSING} {
        if {[string first "t.$test\t$status\t" $report] < 0} {error "missing $test classification"}
    }
    file delete [file join $src t.fail] [file join $src t.missing] [file join $out OUT.t.fail]
    audit $src $out 0
    writeFixture [file join $out BAD.t.pass] "fixture failed"
    audit $src $out 1
    file delete [file join $out BAD.t.pass]
    writeFixture [file join $out OUT.t.stale] $finish
    audit $src $out 1
    file delete [file join $out OUT.t.stale]
    writeFixture [file join $out OUT.t.pass] "ordinary check...OK\n$finish\n$finish"
    audit $src $out 1
    file mkdir [file join $work empty]
    audit [file join $work empty] $out 1
    # Receipt and marker checks: no accepted incidental OK, no stale log
    # with an otherwise expected filename, and no mismatched CI context.
    writeFixture [file join $out OUT.t.pass] "not an assertion: OK\n$finish"
    set report [audit $src $out 0]
    if {[string first "t.pass\tNO_ASSERTIONS\t" $report] < 0} {error "incidental OK counted"}
    writeFixture [file join $out OUT.t.pass] "ordinary check...OK\n$finish"
    file mtime [file join $out OUT.t.pass] 1
    audit $src $out 1
    file mtime [file join $out OUT.t.pass] [clock seconds]
    audit $src $out 0
    audit $src $out 1 --check 124
    audit $src $out 1 --check 123 2
    audit $src $out 1 --check 123 1 [string repeat c 40]
    audit $src $out 1 --check 123 1 $sha object
    audit $src $out 1 --begin
    file delete $receipt
    audit $src $out 1 --check
    audit $src $out 1 --begin
    puts "PASS: six classifications and fourteen evidence-integrity cases"
} finally {
    file delete -force $work
}
