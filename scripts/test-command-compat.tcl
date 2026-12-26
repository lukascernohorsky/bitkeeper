# SPDX-License-Identifier: Apache-2.0
# Compare command registration against the immutable upstream fork point.
# Read the old sources as data. No Perl or historical executable is required.
package require Tcl 8.6-
package require tcltest 2
namespace import ::tcltest::test
set root [file dirname [file dirname [file normalize [info script]]]]
set upstream 0524ffb3f6f15ae8d3922b28da581f334475fe61
proc original {path} {
    return [exec git -C $::root show "$::upstream:$path"]
}
proc inventory {data} {
    set result {}
    foreach line [split $data \n] {
        set words [regexp -all -inline {\S+} [lindex [split $line #] 0]]
        if {![llength $words]} continue
        set name [lindex $words 0]
        if {[dict exists $result $name]} {error "duplicate command $name"}
        dict set result $name [lrange $words 1 end]
    }
    return $result
}
set old [original src/cmd.pl]
set fd [open [file join $root src cmd.tcl]]
try {set current [read $fd]} finally {close $fd}
if {![regexp {\n__DATA__\n(.*)$} $old -> data]} {error "missing Perl inventory"}
set baseline [inventory $data]
if {![regexp {\nset data \{\n(.*?)\n\}\n} $current -> data]} {error "missing Tcl inventory"}
set actual [inventory $data]
test commands-1.1 {all original static names, types, targets and remote flags} -body {
    set differences {}
    dict for {name attrs} $baseline {
        if {![dict exists $actual $name] || [dict get $actual $name] ne $attrs} {
            lappend differences $name
        }
    }
    list [dict size $baseline] $differences
} -result {318 {}}

# Match the discovery rules of the baseline generator.
set expected $baseline
foreach {line name} [regexp -all -inline -line {^_(\w+)\(\)} [original src/bk.sh]] {
    dict set expected $name shell
}
foreach file [split [exec git -C $root ls-tree -r --name-only $upstream src] \n] {
    if {![regexp {^src/bkd_[^/]*\.c$} $file]} continue
    foreach {line name} [regexp -all -inline -line {^cmd_(\w+)\(} [original $file]] {
        dict set expected _bkd_$name internal
    }
}
test commands-1.2 {generated table preserves names after Little retirement} -setup {
    set dir [::tcltest::makeDirectory "commands-[pid]"]
} -body {
    exec [info nameofexecutable] [file join $root src cmd.tcl] $dir
    set fd [open [file join $dir cmd.c]]
    try {set generated [read $fd]} finally {close $fd}
    set names {}
    foreach {line name} [regexp -all -inline {"([-\w]+)"\s*,\s*CMD_\w+} $generated] {
        if {[dict exists $names $name]} {error "duplicate generated name $name"}
        dict set names $name 1
    }
    set missing {}
    foreach name [dict keys $expected] {
        if {![dict exists $names $name]} {lappend missing $name}
    }
    list [dict size $expected] [lsort $missing] [dict exists $names git2bk] [dict get $actual tclsh]
} -cleanup {::tcltest::removeDirectory $dir} -result {421 {little little_gui} 1 {=> _tclsh}}

set failed [expr {$::tcltest::numTests(Passed) != 2 || $::tcltest::numTests(Failed)}]
::tcltest::cleanupTests
exit $failed
