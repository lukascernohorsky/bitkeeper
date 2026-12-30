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
set checks 0
proc audit {src out expected {action --check} {run 123} {attempt 1} {checkout ""} {layout in-tree}} {
    incr ::checks
    if {$checkout eq ""} {set checkout $::sha}
    set failed [catch {exec [info nameofexecutable] [file join $::root check-regression-evidence.tcl] $action $src $out $::receipt $run $attempt $checkout $::tree $layout 2>@1} result]
    if {$failed != $expected} {error "unexpected verifier result: $result"}
    return $result
}
try {
    set src [file join $work source]
    set out [file join $work output]
    file mkdir $src $out
    set finish "All requested tests passed, must be my lucky day"
    foreach name {Makefile setup doit.sh i.fixture} {writeFixture [file join $src $name] "inert input $name"}
    file mkdir [file join $src win32]
    writeFixture [file join $src win32 common] {inert nested fixture}
    foreach name {pass partial skip silent fail missing} {
        writeFixture [file join $src t.$name] fixture
    }
    audit $src $out 0 --begin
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
    set changed [audit $src $out 1]
    if {[string first {Regression source inputs changed since begin} $changed] < 0} {error "Source removal was not refused"}
    foreach name {fail missing} {
        writeFixture [file join $src t.$name] fixture
        writeFixture [file join $out OUT.t.$name] "ordinary check...OK\n$finish"
    }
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
    # Actual source contents, not timestamps, bind the expected suite.
    set path [file join $src t.pass]
    set stamp [file mtime $path]
    writeFixture $path altered
    file mtime $path $stamp
    set changed [audit $src $out 1]
    if {[string first {Regression source inputs changed} $changed] < 0} {error "Changed same-time test accepted"}
    writeFixture $path fixture
    audit $src $out 0
    writeFixture [file join $src t.added] fixture
    audit $src $out 1
    file delete [file join $src t.added]
    foreach name {setup i.fixture win32/common} {
        set path [file join $src $name]
        set fd [open $path rb]; set original [read $fd]; close $fd
        set stamp [file mtime $path]
        writeFixture $path altered
        file mtime $path $stamp
        audit $src $out 1
        set fd [open $path wb]; puts -nonewline $fd $original; close $fd
    }
    audit $src $out 0
    # Evidence output must be an actual file, not a redirected marker.
    set linked [file join $work redirected-log]
    file rename [file join $out OUT.t.pass] $linked
    file link -symbolic [file join $out OUT.t.pass] $linked
    set rejected [audit $src $out 1]
    if {[string first {Unexpected output type} $rejected] < 0} {error "Redirected result accepted"}
    file delete [file join $out OUT.t.pass]
    file rename $linked [file join $out OUT.t.pass]
    audit $src $out 0
    # Object-layout evidence uses the actual copied test inputs next to
    # the output directory, not only the still-clean source checkout.
    set originalReceipt $receipt
    set receipt [file join $work object-receipt]
    set copy [file join $work obj src t]
    set objout [file join $copy output]
    file mkdir [file dirname $copy]
    audit $src $objout 0 --begin 42 1 $sha object
    file copy -- $src $copy
    file mkdir $objout
    foreach path [glob -directory $out OUT.t.*] {
        set fd [open $path rb]; set bytes [read $fd]; close $fd
        set fd [open [file join $objout [file tail $path]] wb]
        puts -nonewline $fd $bytes; close $fd
    }
    audit $src $objout 0 --check 42 1 $sha object
    file delete [file join $copy t.pass]
    set rejected [audit $src $objout 1 --check 42 1 $sha object]
    if {[string first {Object regression input copy does not match} $rejected] < 0} {error "Incomplete object test copy accepted"}
    file copy -- [file join $src t.pass] [file join $copy t.pass]
    writeFixture [file join $copy win32 common] {different nested input}
    audit $src $objout 1 --check 42 1 $sha object
    file copy -force -- [file join $src win32 common] [file join $copy win32 common]
    audit $src $objout 0 --check 42 1 $sha object
    set receipt $originalReceipt
    # Beginning an empty suite is an error and does not create a receipt.
    set receipt [file join $work empty-receipt]
    set rejected [audit [file join $work empty] [file join $work empty-output] 1 --begin]
    if {[file exists $receipt] || [string first {No CLI tests selected} $rejected] < 0} {error "Empty suite received a receipt"}
    set receipt $originalReceipt
    # A provider that prints a plausible digest and exits unsuccessfully
    # must not create even a partial qualification receipt.
    set receipt [file join $work provider-receipt]
    set provider [file join $work provider-bin]
    file mkdir $provider
    set fake [file join $provider sha256sum]
    writeFixture $fake "#!/bin/sh\nprintf '%s  -\\n' [string repeat a 64]\nexit 9"
    file attributes $fake -permissions 0755
    set oldPath $env(PATH)
    set env(PATH) "$provider:$oldPath"
    try {
        set refused [audit $src [file join $work provider-output] 1 --begin]
        if {[file exists $receipt] || [string first {Unable to hash regression input} $refused] < 0} {
            error "Failed hash producer was accepted"
        }
    } finally {set env(PATH) $oldPath}
    file delete $fake
    writeFixture $fake "#!/bin/sh\nprintf '%s\\n' not-a-digest"
    file attributes $fake -permissions 0755
    set env(PATH) "$provider:$oldPath"
    try {
        set refused [audit $src [file join $work provider-output] 1 --begin]
        if {[file exists $receipt] || [string first {Invalid regression input digest} $refused] < 0} {
            error "Malformed hash producer was accepted"
        }
    } finally {set env(PATH) $oldPath}
    set receipt [file join $work invalid-input-receipt]
    file link -symbolic [file join $src t.redirected] [file join $src t.pass]
    set rejected [audit $src [file join $work invalid-input-output] 1 --begin]
    if {[file exists $receipt] || [string first {Invalid CLI test input} $rejected] < 0} {
        error "Redirected test input received a receipt"
    }
    file delete [file join $src t.redirected]
    file rename [file join $src setup] [file join $work stored-setup]
    set rejected [audit $src [file join $work invalid-input-output] 1 --begin]
    if {[file exists $receipt] || [string first {Missing regression harness input: setup} $rejected] < 0} {
        error "Incomplete harness received a receipt"
    }
    file rename [file join $work stored-setup] [file join $src setup]
    # Old receipt schemas cannot be promoted by a new checker.
    set receipt [file join $work old-format]
    writeFixture $receipt [linsert [list [file normalize $src] [file normalize $out] 123 1 $sha $tree in-tree] 0 [clock seconds]]
    set rejected [audit $src $out 1]
    if {[string first {version 2 required} $rejected] < 0} {error "Old evidence receipt accepted"}
    set receipt $originalReceipt
    puts "PASS: failed/malformed SHA256 providers rejected; old receipt format cannot qualify a new run"
    puts "PASS: immutable source/fixture SHA256 inventories, actual object-copy checks, redirected-log rejection and empty-suite refusal"
    file delete $receipt
    audit $src $out 1 --check
    audit $src $out 1 --begin
    # An entire inventory is partitioned deterministically. Each shard
    # accepts only its own fresh logs and cannot certify missing work.
    set seen {}
    for {set shard 0} {$shard < 4} {incr shard} {
        set receipt [file join $work shard-$shard.receipt]
        set shardOut [file join $work shard-$shard]
        file mkdir $shardOut
        set base [list [info nameofexecutable] [file join $root check-regression-evidence.tcl]]
        set context [list $src $shardOut $receipt 123 1 $sha $tree in-tree $shard 4]
        set selected [split [exec {*}$base --begin {*}$context] "\n"]
        foreach name $selected {
            if {$name in $seen} {error "Duplicate shard selection: $name"}
            lappend seen $name
            writeFixture [file join $shardOut OUT.$name] "ordinary check...OK\n$finish"
        }
        exec {*}$base --check {*}$context 2>@1
        incr checks
        if {![catch {exec {*}$base --check {*}[lreplace $context end-1 end-1 [expr {($shard+1)%4}]] 2>@1}]} {
            error "Mismatched shard receipt accepted"
        }
        incr checks
        set first [lindex $selected 0]
        file delete [file join $shardOut OUT.$first]
        if {![catch {exec {*}$base --check {*}$context 2>@1} report] || [string first "$first\tMISSING" $report] < 0} {
            error "Missing shard test accepted"
        }
        incr checks
    }
    set expected [lsort [glob -tails -directory $src t.*]]
    if {[lsort $seen] ne $expected} {error "Shard selection omitted tests"}
    incr checks
    puts "PASS: four disjoint receipt-bound selections cover the whole inventory"
    puts "PASS: six classifications and $checks actual verifier scenarios"
} finally {
    file delete -force $work
}
