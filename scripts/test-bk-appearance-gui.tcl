# SPDX-License-Identifier: Apache-2.0
# Real Tk widget and window regression. Model only desktop setting reads,
# because an Xvfb CI session does not provide a desktop settings service.
package require Tk 8.6-
set root [file dirname [file dirname [file normalize [info script]]]]
set gui [file join $root src gui]
foreach component {nativeui/cursor.tcl nativeui/appearance.tcl bkappearance.tcl config.tcl common.tcl} {
    source [file join $gui $component]
}
proc check {condition message} {if {![uplevel 1 [list expr $condition]]} {error $message}}
proc bgerror {msg} {puts stderr "GUI callback failed: $msg";exit 1}
set oldTheme [ttk::style theme use]
set ws [tk windowingsystem]
set ::env(BK_GUI_THEME) legacy
::bkappearance::start
check {[ttk::style theme use] eq $oldTheme && !$::bkappearance::nativeFont && !$::bkappearance::nativeCursor} "explicit legacy mode changed theme"
unset ::env(BK_GUI_THEME)
set ::bkappearance::started 0
if {$ws eq "x11"} {
    set ::env(XDG_CURRENT_DESKTOP) XFCE
    unset -nocomplain ::env(DESKTOP_SESSION)
    rename ::bkappearance::query ::bkappearance::realQuery
    proc ::bkappearance::query {args} {
        switch -- [join $args " "] {
            {xfconf-query -c xsettings -p /Net/ThemeName} {return Adwaita-dark}
            {xfconf-query -c xsettings -p /Gtk/FontName} {return {Sans 13}}
            default {return {}}
        }
    }
    ::bkappearance::start
    check {[ttk::style theme use] eq "bkAdaptive"} "real Tk adaptive theme not selected"
    check {[ttk::style lookup . -foreground] eq "#eeeeee" && [ttk::style lookup TEntry -fieldbackground] eq "#242424"} "real Tk dark palette missing"
    initFonts smoke defaults
    check {[font configure TkDefaultFont -size] == 13 && [font configure bkButtonFont -size] == 13} "real Tk system font lost"
    bk_initTheme
    ttk::button .button -text "OK"
    ttk::entry .entry
    ttk::treeview .tree
    text .body -width 30 -height 4
    .body insert end {ordinary diff content}
    .body tag configure changed -background #C8A0FF -foreground black
    .body tag add changed 1.0 end
    pack .button .entry .tree .body
    toplevel .dialog
    ttk::label .dialog.label -text "Dialog"
    pack .dialog.label
    wm geometry . 800x500
    update
    check {[winfo viewable .] && [winfo viewable .dialog] && [winfo viewable .body]} "widgets or dialog not mapped"
    check {[string equal -nocase [.body cget -background] "#FFFFFF"] && [.body tag cget changed -foreground] eq "black"} "legacy diff content palette changed"
    # Busy root restores inherited or explicit cursor; explicit dialog
    # cursor is left alone. Cursor pixel appearance needs physical desktop.
    set previous [. cget -cursor]
    .dialog configure -cursor crosshair
    ::bkappearance::rootBusy;::bkappearance::rootIdle
    check {[. cget -cursor] eq $previous && [.dialog cget -cursor] eq "crosshair"} "root idle or dialog cursor changed"
    . configure -cursor crosshair
    ::bkappearance::rootBusy;::bkappearance::rootIdle
    check {[. cget -cursor] eq "crosshair"} "explicit root cursor lost"
    set plan [::bkappearance::probe_plan]
    ::bkappearance::monitor_changed [::bkappearance::remember_values $plan [dict create theme Adwaita]]
    update idletasks
    check {[ttk::style lookup . -foreground] eq "#202020" && [ttk::style lookup TEntry -fieldbackground] eq "#ffffff"} "real Tk live switch failed"
    check {[string equal -nocase [.body tag cget changed -background] "#C8A0FF"] && [font configure bkButtonFont -size] == 13} "theme switch changed semantic colors/font"
    destroy .dialog
    set timer $::bkappearance::monitorTimer
    destroy .
    check {$::bkappearance::monitorTimer eq {} && $timer ni [after info]} "root destroy left live theme timer"
} else {
    ::bkappearance::start
    check {[ttk::style theme use] eq $oldTheme} "native platform theme replaced"
    destroy .
}
puts "PASS: real Tk $ws appearance, dialog/root cursor and unchanged legacy content"
exit 0
