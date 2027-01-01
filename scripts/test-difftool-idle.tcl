# SPDX-License-Identifier: Apache-2.0
# Production geometry/scroll helper test. Model mode does not load Tk;
# GUI mode uses a caller-supplied private display and real empty widgets.
set root [file dirname [file dirname [file normalize [info script]]]]
proc loadProc {path name} {
    set f [open $path r]
    set code {}
    while {[gets $f line] >= 0} {
        if {$code eq {} && ![string match "proc $name *" $line]} {continue}
        append code $line \n
        if {[info complete $code]} {close $f; uplevel #0 $code; return}
    }
    close $f
    error "missing procedure $name"
}
proc check {value message} {
    if {!$value} {error $message}
}
foreach name {attachScrollbar scrollWidgets setScrollbar} {
    loadProc [file join $root src gui common.tcl] $name
}
foreach name {fontHeight computeHeight} {
    loadProc [file join $root src gui difflib.tcl] $name
}
loadProc [file join $root src gui difftool.tcl] readInput
if {$argv eq {gui}} {
    package require Tk 8.6-
    proc bgerror {msg} {puts stderr "GUI callback failed: $msg"; exit 1}
    set app diff
    set gc(diff.diffHeight) 20
    ttk::frame .diffs
    text .diffs.left -width 30 -height 10
    text .diffs.right -width 30 -height 10
    ttk::scrollbar .diffs.x -orient horizontal
    ttk::scrollbar .diffs.y -orient vertical
    grid .diffs.left .diffs.right .diffs.y -sticky nsew
    grid .diffs.x -columnspan 2 -sticky ew
    pack .diffs -fill both -expand 1
    grid columnconfigure .diffs 0 -weight 1
    grid columnconfigure .diffs 1 -weight 1
    grid rowconfigure .diffs 0 -weight 1
    set ::callbacks 0
    rename setScrollbar productionSetScrollbar
    proc setScrollbar {args} {incr ::callbacks; productionSetScrollbar {*}$args}
    attachScrollbar .diffs.x .diffs.left .diffs.right
    attachScrollbar .diffs.y .diffs.left .diffs.right
    bind .diffs.left <Configure> {computeHeight diffs}
    wm geometry . 700x350
    after 4000 {error "empty diff GUI did not settle"}
    set heartbeat 0
    after 100 {set ::heartbeat 1}
    vwait heartbeat
    check [winfo viewable .] "empty widgets never mapped"
    check [expr {$gc(diff.diffHeight)>0}] "invalid visible height"
    set before $callbacks
    wm geometry . 760x410
    after 100 {set ::heartbeat 2}
    vwait heartbeat
    set settled $callbacks
    after 100 {set ::heartbeat 3}
    vwait heartbeat
    check [expr {$settled-$before < 100 && $callbacks==$settled}] "scroll callbacks did not settle"
    ttk::button .quit -text Quit -command {set ::quit 1}
    pack .quit
    set quit 0
    after 0 {.quit invoke}
    vwait quit
    destroy .
    puts "PASS: real Tk empty diff panes settle, resize and respond to button"
    exit 0
}
if {[llength $argv]} {error "expected no arguments or gui"}
set app diff
set gc(diff.diffHeight) 20
set height 1
set moves {}
array set pos {.left,xview 0.0 .left,yview 0.0 .right,xview 0.0 .right,yview 0.0}
proc pane {w args} {
    global pos moves
    set view [lindex $args 0]
    if {[llength $args]==1} {return [list $pos($w,$view) 1.0]}
    if {[lindex $args 1] ne "moveto"} {error "unexpected view command"}
    lappend moves [list $w {*}$args]
    set pos($w,$view) [lindex $args 2]
}
proc .left {args} {pane .left {*}$args}
proc .right {args} {pane .right {*}$args}
proc .bar {op args} {
    switch -- $op {
        cget {return horizontal}
        set {return}
        default {error "unexpected scrollbar command"}
    }
}
dict set gc(scrollbar.widgets) .bar {.left .right}
setScrollbar .bar .left 0 1
check [expr {$moves eq {}}] "empty panes must never issue redundant moveto"
set pos(.left,xview) 0.25
set pos(.left,yview) 0.10
setScrollbar .bar .left 0.25 0.75
check [expr {$moves eq {{.right xview moveto 0.25}}}] "scroll only its changed axis"
setScrollbar .bar .right 0.25 0.75
check [expr {[llength $moves]==1}] "peer callback must not feed back"
proc .diffs.left {args} {return TkFixedFont}
proc winfo {op w} {
    if {$op eq "exists"} {return 1}
    if {$op eq "height"} {return $::height}
    error "unexpected geometry query"
}
proc font {op name metric} {
    if {$op ne "metrics"} {error "unexpected font call"}
    return 8
}
rename update realUpdate
proc update {args} {error "Configure may not reenter the event loop"}
computeHeight diffs
check [expr {$gc(diff.diffHeight)==20}] "unmapped placeholder replaced the baseline"
set height 3
computeHeight diffs
check [expr {$gc(diff.diffHeight)==1}] "small visible pane must have one line"
set height 160
computeHeight diffs
check [expr {$gc(diff.diffHeight)==10}] "real height was not applied"
rename update {}
rename realUpdate update
# A private regular file is an EOF-ready stream. No subprocess or repository
# operation is required to exercise the exact EOF path.
set path [file join [pwd] .difftool-idle-[pid].tmp]
set f [open $path {WRONLY CREAT EXCL} 0600]
close $f
try {
    set f [open $path r]
    fileevent $f readable {error "unexpected queued EOF callback"}
    set ::read_done 0
    readInput $f
    check [expr {$::read_done==1}] "EOF did not complete the listing"
    check [expr {[lsearch -exact [chan names] $f]<0}] "EOF channel was not closed"
} finally {file delete $path}
puts "PASS: empty scrollbar feedback, axis consistency, non-reentrant height and EOF"
