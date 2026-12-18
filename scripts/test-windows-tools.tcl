# SPDX-License-Identifier: Apache-2.0
# Run each tool in a separate bundled interpreter via "bk tclsh".
package require Tk 8.6-
wm withdraw .
proc bgerror {message} {
    puts stderr "GUI callback failed: $message\n$::errorInfo"
    exit 1
}
proc checkWindow {} {
    update
    if {![winfo viewable .]} {error "Tool did not display a window"}
}
lassign $argv probeTool probeFile
set argv0 [file join $env(BK_DATA) gui lib $probeTool]
set argv {}
set argc 0
switch -- $probeTool {
    outputtool {
        set argv [list -w -t "Command output" -- [info nameofexecutable] \
            [file join [file dirname [info script]] check-tcl-native-deps.tcl]]
        set argc [llength $argv]
        source $argv0
        checkWindow
        if {[info exists fp]} {vwait fp}
        if {[string trim [.text get 1.0 end]] ne "BK_TCL_NATIVE_DEPS_OK" ||
            [.close cget -state] ne "normal"} {
            error "Unexpected command result: [.text get 1.0 end]"
        }
    }
    revtool {
        set argv [list $probeFile]
        set argc 1
        source $argv0
        checkWindow
        if {![llength [$w(graph) find all]] || [string first $probeFile [wm title .]] < 0} {
            error "Missing revision graph for $probeFile"
        }
    }
    csettool {
        set argv [list -S -r+]
        set argc 2
        source $argv0
        checkWindow
        if {[string first $probeFile [.l.filelist.t get 1.0 end]] < 0} {
            error "Latest changeset does not display $probeFile"
        }
    }
    bugform - supportform - fmtool - fm3tool - renametool - setuptool - installtool {
        # Initialize Tk, resources, bindings and procedures, without sending
        # reports, creating repositories or entering interactive merge flows.
        set probeEntry [expr {$probeTool in {fmtool fm3tool} ? $probeTool : "main"}]
        set channel [open $argv0 r]
        try {set script [string trimright [read $channel]]} finally {close $channel}
        set boundary [string last "\n" $script]
        if {![info complete $script] || [string range $script $boundary+1 end] ne $probeEntry} {
            error "Unexpected entry point for $probeTool"
        }
        eval [string range $script 0 $boundary]
        if {![llength [info procs ::$probeEntry]]} {error "Missing $probeEntry procedure"}
    }
    default {error "Unclassified GUI tool $probeTool"}
}
puts "BK_GUI_TOOL_OK $probeTool"
flush stdout
exit 0
