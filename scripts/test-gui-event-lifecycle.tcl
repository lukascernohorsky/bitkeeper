# SPDX-License-Identifier: Apache-2.0
# Production GUI callback regressions, without external commands or a repository.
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
foreach name {displayTextSize hideTextDisplaySize forgetTextWidget initTextWidget traceTextWidget} {
    loadProc [file join $root src gui common.tcl] $name
}
foreach name {computeHeight fontHeight} {
    loadProc [file join $root src gui renametool.tcl] $name
}
namespace eval ::tkwizard::layout-default {}
foreach name {cancelWrap scheduleWrap applyWrap} {
    loadProc [file join $root src gui tkwizard.tcl] ::tkwizard::layout-default::$name
}
loadProc [file join $root src gui ciedit.tcl] eat
namespace eval ::citool {
    variable editor .citool.editor
    variable preview .citool.preview
    variable selected ""
    variable selectionInitialized 1
}
foreach name {focusComments select} {
    loadProc [file join $root src gui citool.tcl] citool::$name
}
set ::display_text_sizes on

proc pauseEvents {} {
    set ::tick 0
    after 25 {set ::tick 1}
    vwait ::tick
}
if {$argv eq {gui}} {
    package require Tk 8.6-
    source [file join $root src t gui-dialog-guard.tcl]
    ::bkDialogGuard::install
    proc bgerror {msg} {puts stderr "GUI callback failed: $msg"; exit 1}
    # Verify the observer against actual Tk visibility. The hidden-parent
    # invocation is stopped at the trace, before any native modal opens.
    toplevel .hiddenForGuard
    wm withdraw .hiddenForGuard
    set ::bkDialogGuard::strict 0
    check [expr {[catch {tk_messageBox -parent .hiddenForGuard -message "ordinary guard fixture"} detail] &&
        [string match {BK_GUI_HIDDEN_DIALOG_PARENT:*} $detail]}] "hidden modal parent was not detected"
    set ::bkDialogGuard::strict 1
    destroy .hiddenForGuard
    pauseEvents
    ::bkDialogGuard::checkParent . "visible root control"
    puts "PASS: actual Tk modal parent guard detects withdrawn and accepts visible toplevels"
    frame .diffs
    set gc(rename.diffHeight) 20
    trace add execution text leave traceTextWidget
    text .diffs.l -width 30 -height 10
    set ::geoEvents 0
    bind .diffs.l <Configure> {incr ::geoEvents; computeHeight}
    pack .diffs.l -fill both -expand 1
    pack .diffs -fill both -expand 1
    wm geometry . 600x320
    pauseEvents
    check [expr {[string first computeHeight [bind .diffs.l <Configure>]]>=0 &&
        [string first displayTextSize [bind .diffs.l <Configure>]]>=0}] "text-size overlay replaced tool Configure"
    set count $geoEvents
    wm geometry . 720x400
    pauseEvents
    check [expr {$geoEvents>$count && $gc(rename.diffHeight)>0}] "Rename Tool resize failed"
    if {![info exists ::textSize(.diffs.l)]} {
        set ::textSize(.diffs.l) [after 1000 [list hideTextDisplaySize .diffs.l]]
    }
    destroy .diffs.l
    check [expr {![info exists ::textSize(.diffs.l)] &&
        ![info exists ::textWidgets(.diffs.l,mapped)]}] "destroyed pane left size state"
    label .wizard -text "ordinary wizard label" -wraplength 100
    pack .wizard
    foreach width {120 130 140 150} {
        ::tkwizard::layout-default::scheduleWrap .wizard $width
    }
    pauseEvents
    check [expr {[.wizard cget -wraplength]==140}] "wizard resize did not coalesce"
    ::tkwizard::layout-default::scheduleWrap .wizard 170
    destroy .wizard
    pauseEvents
    check [expr {![info exists ::tkwizard::layout-default::wrapTimer(.wizard)]}] "destroyed wizard timer was retained"
    trace remove execution text leave traceTextWidget
    destroy .
    puts "PASS: real Tk preserves Configure, resize callbacks and destroyed widget cleanup"
    exit 0
}
if {[llength $argv]} {error "expected no arguments or gui"}
set gc(rename.diffHeight) 20
set height 1
set alive 1
proc winfo {op w} {
    if {$op eq "exists"} {return $::alive}
    if {$op eq "height"} {return $::height}
    error "unexpected winfo operation"
}
proc .diffs.l {args} {return TkFixedFont}
proc font {op name metric} {return 8}
rename update realUpdate
proc update {args} {error "Configure may not reenter the event loop"}
computeHeight
check [expr {$gc(rename.diffHeight)==20}] "unmapped Rename Tool height changed"
set height 3
computeHeight
check [expr {$gc(rename.diffHeight)==1}] "small visible pane must have one row"
set height 160
computeHeight
check [expr {$gc(rename.diffHeight)==10}] "real Rename Tool height ignored"
rename update {}
rename realUpdate update
array set bindings {.pane,<Map> toolMap .pane,<Configure> toolConfigure .pane,<Destroy> toolDestroy}
proc bind {w event args} {
    global bindings
    if {[llength $args]==0} {return $bindings($w,$event)}
    set body [lindex $args 0]
    if {[string index $body 0] eq "+"} {
        append bindings($w,$event) \n [string range $body 1 end]
    } else {set bindings($w,$event) $body}
}
proc label {args} {return}
traceTextWidget {} 0 .pane leave
initTextWidget .pane
set existing $bindings(.pane,<Configure>)
initTextWidget .pane
check [expr {[string first toolConfigure $existing]==0 &&
    [string first displayTextSize $existing]>0 &&
    $existing eq $bindings(.pane,<Configure>)}] "existing Configure lost or duplicate map callback"
check [expr {[string first toolMap $bindings(.pane,<Map>)]==0 &&
    [string first toolDestroy $bindings(.pane,<Destroy>)]==0}] "existing map/destroy callback lost"
set ::textSize(.pane) [after 1000 {error "uncancelled destroyed-pane timer"}]
set timer $::textSize(.pane)
forgetTextWidget .pane
check [expr {![info exists ::textSize(.pane)] &&
    ![info exists ::textWidgets(.pane,w)] &&
    [lsearch -exact [after info] $timer]<0}] "destroy timer/state leaked"
set alive 0
hideTextDisplaySize .pane
set alive 1
set wrap 100
set writes 0
proc .wizard {op args} {
    global wrap writes
    if {$op eq "cget"} {return $wrap}
    incr writes
    set wrap [lindex $args 1]
}
foreach width {120 130 140 150} {::tkwizard::layout-default::scheduleWrap .wizard $width}
pauseEvents
check [expr {$wrap==140 && $writes==1}] "wizard queued redundant writes"
::tkwizard::layout-default::scheduleWrap .wizard 150
pauseEvents
check [expr {$writes==1}] "unchanged wizard size caused feedback"
::tkwizard::layout-default::scheduleWrap .wizard 170
set alive 0
::tkwizard::layout-default::cancelWrap .wizard
pauseEvents
check [expr {![info exists ::tkwizard::layout-default::wrapTimer(.wizard)]}] "wizard close retained timer"
# The top-level binding also receives descendant focus events. It may
# neither steal button/tree focus nor focus a disabled editor.
set alive 1
set currentFocus .citool.button
set focusCalls 0
set editorState disabled
proc focus {args} {
    if {![llength $args]} {return $::currentFocus}
    set ::currentFocus [lindex $args 0]
    incr ::focusCalls
}
proc .citool.editor {op arg} {return $::editorState}
set ::_bk(w_searchBar) .citool.search
citool::focusComments .citool.button
check [expr {$focusCalls==0 && $currentFocus eq ".citool.button"}] "Citool stole button focus"
set currentFocus .citool
citool::focusComments .citool
check [expr {$focusCalls==0}] "Citool focused disabled editor"
set editorState normal
citool::focusComments .citool
check [expr {$focusCalls==1 && $currentFocus eq ".citool.editor"}] "Citool lost ordinary editor focus"
proc citool::collect {} {error "identical empty selection reentered editor"}
citool::select ""
# An ordinary partial line on a private anonymous pipe is not EOF.
lassign [chan pipe] r w
fconfigure $r -blocking 0
fconfigure $w -buffering none
set edit_busy 1
puts -nonewline $w "partial"
eat $r
check [expr {$edit_busy==1 && ![eof $r]}] "partial editor output was treated as EOF"
puts $w " line"
eat $r
close $w
eat $r
check [expr {$edit_busy==0 && [lsearch -exact [chan names] $r]<0}] "editor EOF did not release wait"
# No actual repository or GUI is required to exercise the exact startup
# control flow. Stub only the external root lookup and the final presenter.
loadProc [file join $root src gui citool.tcl] citool::parse
namespace eval ::citool {
    variable root
    variable directory ""
    variable paths {}
    variable scopes {}
    variable partial 0
    variable resolve 0
    variable extras 1
    variable includeRoot 1
    variable calls {}
}
proc citool::bk {dir args} {
    lappend ::citool::calls [list $dir {*}$args]
    if {$dir eq $::fixtureDir && $args eq {root -R}} {return $dir}
    return -code error -errorcode {CHILDSTATUS 1 1} "Cannot find a BitKeeper repository for $dir.\nroot: cannot find package root."
}
set ch [file tempfile fixtureDir]
close $ch
file delete $fixtureDir
file mkdir $fixtureDir
# Tcl can return a path through a symlink (for example a platform's
# temporary directory). Production parses the canonical directory, so
# keep the original argument and model the same canonical repository.
set fixtureArg $fixtureDir
set fixtureDir [file normalize $fixtureDir]
try {
    set rc [catch {citool::parse} detail]
    check [expr {$rc==1 && [string match {*Cannot find a BitKeeper repository*} $detail]}] "missing repository not diagnosed"
    check [expr {$::citool::calls eq [list [list [pwd] root --citool-implicit]]}] "startup failure executed another repository command"
    set ::citool::calls {}
    check [expr {![citool::parse $fixtureArg] && $::citool::root eq $fixtureDir}] "explicit directory did not select its own repository"
    check [expr {$::citool::calls eq [list [list $fixtureDir root -R]]}] "explicit directory inspected unrelated current directory"
    set pathAlias [file join $fixtureDir .. [file tail $fixtureDir]]
    set ::citool::calls {}
    check [expr {![citool::parse $pathAlias] && $::citool::root eq $fixtureDir}] "explicit directory alias was not normalized"
    check [expr {$::citool::calls eq [list [list $fixtureDir root -R]]}] "alias did not use only its canonical repository"
} finally {file delete $fixtureDir}
loadProc [file join $root src gui common.tcl] bk_message_console
loadProc [file join $root src gui common.tcl] bk_startupFailure
loadProc [file join $root src gui citool.tcl] citool::reportFailure
unset -nocomplain ::env(BK_REGRESSION)
set ::env(BK_GUI_LEVEL) 1
set ::tcl_platform(platform) unix
set ::unlocked 0
proc citool::unlock {} {incr ::unlocked}
proc message {detail args} {set ::presented [list $detail {*}$args]}
proc winfo {args} {error "console-only early failure attempted to open a window"}
citool::reportFailure "outside repository"
check [expr {$unlocked==1 && $presented eq [list "outside repository" -title "BitKeeper Error" -icon error -parent . -exit 1]}] "console startup failure was not terminal"
puts "PASS: Citool missing root, explicit directory and CLI error routing"
# The standalone Revtool path must stop on failed root lookup rather than
# continue into repository inspection or construct an invisible modal box.
loadProc [file join $root src gui revtool.tcl] revtool_cd2root
proc cd2root {args} {return -1}
set dashs 1
check [expr {[catch revtool_cd2root detail]==1 &&
    [string match {*Cannot find a BitKeeper repository*} $detail]}] "standalone Revtool ignored failed root lookup"

# All default-repository GUI tools share the native guarded lookup.
# No change of working directory is allowed on refusal, and the
# standalone variant must request the physical component explicitly.
loadProc [file join $root src gui common.tcl] cd2implicitRoot
rename exec ::scopeFixtureExec
rename cd ::scopeFixtureCd
proc exec {args} {
    lappend ::scopeCalls $args
    if {$::scopeReject} {
        return -code error -errorcode {CHILDSTATUS 1 1}             "BitKeeper GUI refuses to scan ancestor across Git checkout.\nchild process exited abnormally"
    }
    return /ordinary/repository
}
proc cd {path} {lappend ::scopeDirs $path}
try {
    set ::scopeCalls {}; set ::scopeDirs {}; set ::scopeReject 1
    check [expr {[catch {cd2implicitRoot} detail] &&
        $detail eq "BitKeeper GUI refuses to scan ancestor across Git checkout." &&
        $::scopeDirs eq {}}] "implicit guard did not stop directory change"
    check [expr {$::scopeCalls eq [list [list bk root --gui-implicit 2>@1]]}] "implicit root lookup changed"
    set ::scopeCalls {}; set ::scopeReject 0
    cd2implicitRoot 1
    check [expr {$::scopeCalls eq [list [list bk root --gui-implicit -S 2>@1]] &&
        $::scopeDirs eq {/ordinary/repository}}] "standalone guarded root lookup changed"
} finally {
    rename exec {}; rename ::scopeFixtureExec exec
    rename cd {}; rename ::scopeFixtureCd cd
}
puts "PASS: shared guarded GUI lookup refuses before directory change and preserves standalone scope"

# Observe the production reader with ordinary partial and split input.
loadProc [file join $root src gui renametool.tcl] readRenameInput
set leftCount 0; set rightCount 0
set renameInputLeft 1; set renameInputDone 0
set leftLines {}; set rightLines {}
proc .files.l {op where line} {lappend ::leftLines $line}
proc .files.r {op where line} {lappend ::rightLines $line}
lassign [chan pipe] r w
fconfigure $r -blocking 0
fconfigure $w -buffering none
fileevent $r readable [list readRenameInput $r]
puts -nonewline $w "left"
pauseEvents
check [expr {$leftCount==0 && !$renameInputDone}] "Rename Tool treated partial input as EOF"
puts $w " file"
puts $w ""
puts $w "right file"
pauseEvents
check [expr {$leftCount==1 && $rightCount==1 && !$renameInputDone &&
    $leftLines eq [list "left file\n"] && $rightLines eq [list "right file\n"]}] "Rename Tool did not retain ordinary split input"
close $w
pauseEvents
check [expr {$renameInputDone && [fileevent $r readable] eq ""}] "Rename Tool reader survived EOF"
close $r
puts "PASS: Rename Tool nonblocking partial input and EOF, shared startup error routing"
# The shared popup was also asking about a nonexistent .citool widget
# when the ordinary root was withdrawn. The external Msgtool is separate;
# only compute geometry from the real visible parent that exists.
loadProc [file join $root src gui common.tcl] bk_toplevel
loadProc [file join $root src gui common.tcl] bk_toolname
loadProc [file join $root src gui common.tcl] popupMessage
proc winfo {op w} {
    if {$w ne "."} {error "popup inspected unrelated toplevel $w"}
    if {$op eq "exists"} {return 1}
    if {$op eq "viewable"} {return 0}
    error "popup derived geometry from withdrawn parent"
}
proc tmpfile {name} {
    set ch [file tempfile ::popupFile]
    close $ch
    return $::popupFile
}
set ::tool_name helptool
set ::env(BK_REGRESSION) YES
try {
    popupMessage "ordinary popup receipt"
    set ch [open $::popupFile]
    set detail [read $ch]
    close $ch
    check [expr {[string trim $detail] eq "ordinary popup receipt"}] "popup did not retain diagnostic"
} finally {file delete $::popupFile; unset ::env(BK_REGRESSION)}
puts "PASS: popup never queries nonexistent Citool or hidden-root geometry"


puts "PASS: Rename Tool geometry, preserved text bindings, coalesced wizard resize, Citool focus/empty selection and editor EOF"
