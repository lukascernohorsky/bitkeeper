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
proc audit {src out expected} {
    set failed [catch {exec [info nameofexecutable] [file join $::root check-regression-evidence.tcl] $src $out 2>@1} result]
    if {$failed != $expected} {error "unexpected verifier result: $result"}
    return $result
}
try {
    set src [file join $work source]
    set out [file join $work output]
    file mkdir $src $out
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
    puts "PASS: six classifications and five evidence-integrity cases"
} finally {
    file delete -force $work
}
