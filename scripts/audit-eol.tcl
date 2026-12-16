#!/usr/bin/env tclsh
# SPDX-License-Identifier: Apache-2.0
# Audit every tracked regular file without interpreting its encoding.
# Run from the repository root; the index is the byte identity reference.
set report [expr {$argc == 1 ? [lindex $argv 0] : "-"}]
if {$argc > 1} {error "usage: audit-eol.tcl ?report.tsv?"}
set raw [exec git ls-files --stage -z]
set out stdout
if {$report ne "-"} {set out [open $report w]}
puts $out "path\tmode\tbytes\tlf\tcrlf\tbare_cr\tnul\tidentity"
set total 0
set mismatches 0
set skipped 0
foreach item [split $raw \x00] {
    if {$item eq ""} continue
    if {![regexp {^([0-7]+) ([0-9a-f]+) ([0-3])\t(.*)$} $item -> mode sha stage path]} {
        error "unrecognized index entry"
    }
    if {$stage != 0} {error "unmerged index entry: $path"}
    if {$mode ni {100644 100755}} {
        incr skipped
        puts $out "$path\t$mode\t-\t-\t-\t-\t-\tSKIPPED_NONREGULAR"
        continue
    }
    incr total
    if {![file isfile $path]} {error "missing tracked file: $path"}
    set f [open $path rb]
    set data [read $f]
    close $f
    set crlf [regexp -all {\r\n} $data]
    set lf [expr {[regexp -all {\n} $data] - $crlf}]
    set cr [expr {[regexp -all {\r} $data] - $crlf}]
    set nul [expr {[string first \x00 $data] >= 0}]
    set actual [string trim [exec git hash-object --no-filters -- $path]]
    set status [expr {$actual eq $sha ? "OK" : "DIFF"}]
    if {$status eq "DIFF"} {incr mismatches}
    puts $out "$path\t$mode\t[string length $data]\t$lf\t$crlf\t$cr\t$nul\t$status"
}
if {$out ne "stdout"} {close $out}
puts stderr "EOL audit: $total regular files, $skipped nonregular entries, $mismatches byte mismatches"
if {$mismatches} {exit 1}
