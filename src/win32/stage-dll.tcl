# SPDX-License-Identifier: Apache-2.0
# Legacy Windows integration files are staged from a populated source tree.
# This does not certify their provenance or licensing.
if {$argc ni {1 2}} {
    puts stderr "usage: stage-dll.tcl dll-source-directory ?destination?"
    exit 2
}
set root [file normalize [lindex $argv 0]]
set files {
    scc/lib/bkscc.dll
    shellx/bin/shellx
    shellx/bin/bkshellx_cmd.sh
    shellx/lib/BkShellX.dll
    shellx/lib/BkShellX64.dll
}
set entries {}
foreach rel $files {
    lappend entries [list [file join $root $rel] [file tail $rel]]
}
set icons [lsort [glob -nocomplain -directory [file join $root shellx lib Icons] *.ico]]
if {![llength $icons]} {error "missing Windows integration icons under $root"}
foreach icon $icons {
    lappend entries [list $icon [file join Icons [file tail $icon]]]
}
# Validate the complete input before creating any destination files.
foreach entry $entries {
    lassign $entry src rel
    if {![file isfile $src] || [file size $src] == 0} {
        error "missing or empty Windows integration file: $src"
    }
}
if {$argc == 2} {
    set dest [file normalize [lindex $argv 1]]
    foreach entry $entries {
        lassign $entry src rel
        set target [file join $dest $rel]
        if {[file normalize $src] eq [file normalize $target]} {
            error "source and destination coincide: $src"
        }
    }
    foreach entry $entries {
        lassign $entry src rel
        set target [file join $dest $rel]
        file mkdir [file dirname $target]
        file copy -force -- $src $target
    }
}
