# SPDX-License-Identifier: Apache-2.0
# Actual staged Tk bootstrap and native X11 extension on an isolated display.
# Only dynamic preference observations are modeled; cursor image verification
# reads the real X server using the pinned CI-only helper, never the product.
if {$argc != 1} {error "usage: test-bk-nativecursor-gui.tcl staged-gui-lib"}
set lib [file normalize [lindex $argv 0]]
set root [file dirname [file dirname [file normalize [info script]]]]
package require Tk 8.6-
if {[tk windowingsystem] ne "x11"} {error "native cursor qualification requires X11"}
proc check {condition message} {if {![uplevel 1 [list expr $condition]]} {error $message}}
proc bgerror {msg} {puts stderr "GUI callback failed: $msg";exit 1}
set in [open [file join $lib msgtool] r]
set prefix {}
set found 0
while {[gets $in line] >= 0} {
    if {$line eq "::bkappearance::start"} {set found 1;break}
    append prefix $line \n
}
close $in
check {$found && [info complete $prefix]} "incomplete staged tool bootstrap"
# Use a private copy of the exact staged bootstrap and native binary, so
# tests also work on package layout links without modifying an installation.
set fd [file tempfile temp]
close $fd;file delete $temp;file mkdir [file join $temp nativeui]
set source [file join $lib nativeui nativecursor[info sharedlibextension]]
set image [file join $temp nativeui nativecursor[info sharedlibextension]]
set fd [open $source rb];set bytes [read $fd];close $fd
set fd [open $image wb];puts -nonewline $fd $bytes;close $fd
set script [file join $temp staged-tool]
set fd [open $script w];puts -nonewline $fd $prefix;close $fd
try {
    wm withdraw .
    update idletasks
    source $script
    check {$::nativeui::cursor::moduleDir eq [file join $temp nativeui]} "staged tool selected wrong module directory"
    set ::env(BK_GUI_THEME) legacy
    ::bkappearance::start
    check {[package provide nativeui::xcursor] eq {} && !$::bkappearance::xcursorBridge} "legacy loaded optional module"
    unset ::env(BK_GUI_THEME)
    set ::bkappearance::started 0
    set ::env(XDG_CURRENT_DESKTOP) {}
    unset -nocomplain ::env(DESKTOP_SESSION)
    # A present but unloadable module must retain the previous fallback.
    set intendedDir $::nativeui::cursor::moduleDir
    set ::nativeui::cursor::moduleDir [file join $temp broken-nativeui]
    file mkdir $::nativeui::cursor::moduleDir
    set fd [open [file join $::nativeui::cursor::moduleDir nativecursor[info sharedlibextension]] w]
    puts $fd {ordinary invalid module fixture};close $fd
    set oldTheme [ttk::style theme use];set oldCursor [. cget -cursor]
    ::bkappearance::start
    check {!$::bkappearance::xcursorBridge && !$::bkappearance::nativeCursor && [ttk::style theme use] eq $oldTheme && [. cget -cursor] eq $oldCursor} "unloadable module changed legacy fallback"
    set ::nativeui::cursor::moduleDir $intendedDir
    set ::bkappearance::started 0
    set ::applied {}
    proc recordApply {command code result op} {
        set w [lindex $command 1]
        if {$code == 0 && $result eq "1" && [winfo exists $w]} {
            dict lappend ::applied $w [winfo ismapped $w]
        }
    }
    trace add execution ::nativeui::cursor::apply_native leave recordApply
    ::bkappearance::start
    check {$::bkappearance::xcursorBridge && [package present nativeui::xcursor] eq "0.1"} "real staged native adapter not usable"
    check {[dict exists $::applied .] && 0 in [dict get $::applied .]} "root did not receive cursor before first map"
    check {![winfo exists .bkNativeCursorProbe]} "capability probe leaked a window"
    wm geometry . 800x500+10+10
    frame .rootProbe -width 40 -height 40 -cursor {}
    place .rootProbe -x 10 -y 10
    wm deiconify .
    toplevel .dialog -padx 20 -pady 20
    wm geometry .dialog +700+400
    text .dialog.text -width 20 -height 3 -cursor xterm
    pack .dialog.text
    check {[dict exists $::applied .dialog] && [lindex [dict get $::applied .dialog] 0] == 0} "dialog did not receive native cursor before mapping"
    update
    check {[winfo viewable .] && [winfo viewable .dialog] && [.dialog cget -cursor] eq {} && [.dialog.text cget -cursor] eq "xterm"} "dialog mapping or explicit text role changed"
    check {![::nativeui::cursor::native_apply_x11 .dialog.text]} "child cursor was overwritten"
    toplevel .explicit -cursor watch
    option add *BkCursorUser.cursor watch userDefault
    toplevel .resource -class BkCursorUser
    update
    check {![::nativeui::cursor::native_apply_x11 .explicit] && ![::nativeui::cursor::native_apply_x11 .resource] && [.explicit cget -cursor] eq "watch" && [.resource cget -cursor] eq "watch"} "explicit cursor or resource overwritten"
    destroy .explicit .resource
    set initial [. cget -cursor]
    ::bkappearance::rootBusy
    check {[. cget -cursor] eq "watch"} "busy cursor not preserved"
    ::bkappearance::rootIdle
    check {[. cget -cursor] eq $initial && [lindex [dict get $::applied .] end] == 1} "root native cursor not restored after busy"
    if {[info exists ::env(BK_NATIVE_CURSOR_TEST_IMAGE)] && $::env(BK_NATIVE_CURSOR_TEST_IMAGE) eq "1"} {
        # Explicit qualification only in a private CI display; the helper
        # moves the pointer into the fixture's blank client area.
        check {[info exists ::env(BK_NONET)] && $::env(BK_NONET) eq "YES"} "image check requires isolated qualification environment"
        set theme $::env(XCURSOR_THEME);set size $::env(XCURSOR_SIZE)
        set helper [file join $root scripts test-nativecursor-image.py]
        proc imageAt {w theme size} {
            set result [exec -- python3 $::helper [winfo id $w] $theme $size]
            puts $result
            check {[string match *NATIVE_CURSOR_IMAGE_VERIFIED* $result]} "actual cursor image not verified"
        }
        proc imagePair {theme size} {
            raise .;raise .rootProbe;update
            imageAt .rootProbe $theme $size
            raise .dialog;update
            imageAt .dialog $theme $size
        }
        imagePair $theme $size
        # Simulate a later desktop preference observation on this private
        # display, using the real shared validation/polling/refresh path.
        # Do not mutate process overrides or display-wide Xcursor settings.
        set before [list $::env(XCURSOR_THEME) $::env(XCURSOR_SIZE)]
        set ::nativeui::cursor::lockedEnv {}
        rename ::nativeui::cursor::dynamic_plan ::nativeui::cursor::realDynamicPlan
        proc ::nativeui::cursor::dynamic_plan {} {return {XCURSOR_THEME {{fixture theme} 0} XCURSOR_SIZE {{fixture size} 0}}}
        rename ::nativeui::cursor::query ::nativeui::cursor::realDynamicQuery
        proc ::nativeui::cursor::query {name key} {dict get $::cursorDesired $key}
        proc resample {theme size} {
            set ::cursorDesired [dict create theme $theme size $size]
            ::nativeui::cursor::stop_cursor_probe
            ::nativeui::cursor::begin_cursor_probe $::nativeui::cursor::cursorEpoch
            set deadline [expr {[clock milliseconds]+5000}]
            while {1} {
                set id $::nativeui::cursor::cursorTimer
                if {$id eq {} || [lindex [lindex [after info $id] 0] 0] eq "::nativeui::cursor::begin_cursor_probe"} {return}
                if {[clock milliseconds] >= $deadline} {error "Native cursor update timed out"}
                after 15 {set ::nativeCursorTick 1};vwait ::nativeCursorTick
            }
        }
        .dialog.text insert end ordinary
        .dialog.text tag add sel 1.0 1.3
        set saved [list [winfo id .] [winfo id .dialog] [.dialog.text get 1.0 end-1c] [.dialog.text tag ranges sel] [.dialog.text cget -cursor]]
        resample $theme 24
        imagePair $theme 24
        if {[info exists ::env(BK_NATIVE_CURSOR_SECOND_THEME)]} {
            resample $::env(BK_NATIVE_CURSOR_SECOND_THEME) 24
            imagePair $::env(BK_NATIVE_CURSOR_SECOND_THEME) 24
        }
        check {$saved eq [list [winfo id .] [winfo id .dialog] [.dialog.text get 1.0 end-1c] [.dialog.text tag ranges sel] [.dialog.text cget -cursor]]} "live cursor change recreated window or changed content/selection"
        check {$before eq [list $::env(XCURSOR_THEME) $::env(XCURSOR_SIZE)]} "process cursor overrides changed"
        ::nativeui::cursor::stop_cursor_probe
    }
    destroy .dialog
    destroy .
    check {$::nativeui::cursor::cursorTimer eq {}} "root cleanup left cursor poll"
    if {[llength [info commands ::toplevel]]} {check {[trace info execution ::toplevel] eq {}} "root cleanup left creation trace"}
    puts "PASS: actual staged native X11 cursor, first-map root/dialog, busy/explicit roles and cleanup"
} finally {
    file delete -force -- $temp
}
exit 0
