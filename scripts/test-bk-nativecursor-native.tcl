# SPDX-License-Identifier: Apache-2.0
# Exact production Tcl modules; only system settings/window commands modeled.
set root [file dirname [file dirname [file normalize [info script]]]]
set gui [file join $root src gui]
foreach component {nativeui/cursor.tcl nativeui/appearance.tcl bkappearance.tcl} {source [file join $gui $component]}
proc check {condition message} {if {![uplevel 1 [list expr $condition]]} {error $message}}
set ::env(DISPLAY) :fixture
set ::env(XDG_CURRENT_DESKTOP) XFCE
unset -nocomplain ::env(DESKTOP_SESSION) ::env(XCURSOR_THEME) ::env(XCURSOR_SIZE)
set ::env(XCURSOR_THEME) UserChosen
set ::nativeui::cursor::cursorValues {}
set ::nativeui::cursor::provenance 0
set ::nativeui::cursor::lockedEnv {}
# Model an ordinary valid settings read; the shared plan, validation and
# provenance rules are real, and the adapter must not overwrite environment.
rename ::nativeui::cursor::hints ::nativeui::cursor::realHints
proc ::nativeui::cursor::hints {platform os environment} {
    check {[dict get $environment XCURSOR_THEME] eq "UserChosen" && ![dict exists $environment XCURSOR_SIZE]} "explicit env changed"
    return {XCURSOR_SIZE 48}
}
set before [array get ::env]
::bkappearance::sampleCursorHints
check {[dict get $::nativeui::cursor::cursorValues XCURSOR_THEME] eq "UserChosen" && [dict get $::nativeui::cursor::cursorValues XCURSOR_SIZE] eq "48"} "explicit theme/derived size not preserved"
check {[dict exists $::nativeui::cursor::lockedEnv XCURSOR_THEME] && ![dict exists $::nativeui::cursor::lockedEnv XCURSOR_SIZE]} "explicit vs unlocked provenance lost"
check {[dict size $before] == [dict size [array get ::env]]} "settings wrote environment"
dict for {k v} $before {check {[info exists ::env($k)] && $::env($k) eq $v} "environment changed: $k"}
# Successful toplevel creation triggers immediate native application;
# errors are not interpreted as window names and no callback error escapes.
rename ::nativeui::cursor::apply_native ::nativeui::cursor::realApply
set ::applies {}
proc ::nativeui::cursor::apply_native {window} {
    lappend ::applies $window
    if {$window eq ".error"} {error "fixture optional failure"}
    return 1
}
::bkappearance::newToplevel {toplevel .fixture} 0 .fixture leave
::bkappearance::newToplevel {toplevel .bad} 1 {ordinary failure} leave
::bkappearance::newToplevel {toplevel .error} 0 .error leave
check {$::applies eq {.fixture .error}} "toplevel trace changed error/result semantics"
set ::cursor {}
proc . {sub args} {
    if {$sub eq "cget"} {return $::cursor}
    if {$sub eq "configure" && [llength $args] == 2} {set ::cursor [lindex $args 1];return}
    error "unexpected root operation"
}
set ::bkappearance::nativeCursor 1
set ::bkappearance::xcursorBridge 1
::bkappearance::rootBusy;::bkappearance::rootBusy;::bkappearance::rootIdle
check {$::cursor eq {} && [lindex $::applies end] eq "."} "native cursor not reapplied after busy"
set ::cursor crosshair
::bkappearance::rootBusy;::bkappearance::rootIdle
check {$::cursor eq "crosshair"} "explicit root cursor lost"
# An absent optional module returns before touching Tk/window state.
set ::nativeui::cursor::moduleDir [file join $root scripts nonexistent-module-directory]
check {![::bkappearance::initXcursor]} "missing module did not retain fallback"
puts "PASS: native cursor preference provenance, pre-map callback, busy restoration, and absent-module fallback"
