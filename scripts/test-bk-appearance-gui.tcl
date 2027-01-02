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
    array set gc [array get defaults]
    set usergc(smoke.buttonFont) {-family Sans -size 17 -weight normal -slant roman -underline 0 -overstrike 0}
    set ::State(fixedFont@[getScreenSize]) {-family Monospace -size 19 -weight normal -slant roman -underline 0 -overstrike 0}
    configureFonts smoke
    font configure TkMenuFont -size 22
    bk_initTheme
    menu .defaultMenu -tearoff 0
    .defaultMenu add command -label Ordinary
    .defaultMenu add checkbutton -label Check -variable ::checked
    menu .explicitMenu -background #ffeeaa -foreground black
    # Tk 8.6 defaults to a tearoff entry at index 0; Tk 9 defaults
    # to no tearoff. Exercise both explicit states and the real index
    # of each ordinary entry, not the toolkit-dependent first index.
    foreach {m tearoff} {.entryMenu 0 .tearoffMenu 1} {
        menu $m -tearoff $tearoff
        $m add command -label Special -background #ffeeaa -foreground black
        check {[$m type [$m index end]] eq "command"} "ordinary menu entry not located"
        check {[$m entrycget [$m index end] -background] eq "#ffeeaa"} "explicit entry color missing before adaptation"
    }
    option add *resourceMenu.background #ffeeaa interactive
    menu .resourceMenu
    menu .lateMenu
    .lateMenu configure -background #ffeeaa
    # An actual Tk photo and the process-local Tk scale, not a physical
    # desktop measurement. Keep the existing raster asset and test fallback.
    set oldScaling [tk scaling]
    tk scaling 2.666667
    set file [file join $gui imgsrc previous.gif]
    set baseline [image create photo -file $file]
    set scaled [::bkappearance::controlImage $file]
    check {[image width $scaled] == 2*[image width $baseline] && [image height $scaled] == 2*[image height $baseline]} "real Tk DPI icon size wrong"
    set ::env(BK_GUI_THEME) legacy
    set unscaled [::bkappearance::controlImage $file]
    unset ::env(BK_GUI_THEME)
    check {[image width $unscaled] == [image width $baseline]} "legacy icon size changed"
    image delete $baseline $scaled $unscaled
    # Actual Tk decode and known RGB pixels, with process-local XDG roots.
    set temporary [file tempfile iconwork]
    close $temporary;file delete $iconwork;file mkdir $iconwork
    set savedEnvironment {}
    foreach key {XDG_DATA_HOME XDG_DATA_DIRS HOME} {if {[info exists ::env($key)]} {dict set savedEnvironment $key $::env($key)}}
    set savedSettings $::bkappearance::settingsValues
    try {
        set ::env(XDG_DATA_HOME) $iconwork
        set ::env(XDG_DATA_DIRS) [file join $iconwork system]
        set ::env(HOME) [file join $iconwork home]
        set themed [file join $iconwork icons Fixture]
        file mkdir [file join $themed 16 actions]
        set index [open [file join $themed index.theme] w]
        puts $index {[Icon Theme]
Name=Fixture
Directories=16/actions
[16/actions]
Size=16}
        close $index
        set sourceIcon [image create photo -width 16 -height 16]
        $sourceIcon put #123456 -to 0 0 16 16
        $sourceIcon write [file join $themed 16 actions go-previous.png] -format png
        image delete $sourceIcon
        tk scaling 1.333333
        set plan [::bkappearance::probe_plan]
        ::bkappearance::remember_values $plan [dict create iconTheme Fixture]
        set themedImage [::bkappearance::controlImage $file namedSystemIcon]
        check {$themedImage eq "namedSystemIcon" && [image width $themedImage] == 16 && [$themedImage get 0 0] eq {18 52 86}} "actual selected theme PNG not decoded"
        image delete $themedImage
        set ::env(BK_GUI_THEME) legacy
        set fallback [::bkappearance::controlImage $file]
        check {[image width $fallback] == 13 && [image height $fallback] == 16} "legacy theme did not retain actual bundled icon"
        image delete $fallback
        unset ::env(BK_GUI_THEME)
        ::bkappearance::remember_values $plan [dict create iconTheme Missing]
        set fallback [::bkappearance::controlImage $file]
        check {[image width $fallback] == 13 && [image height $fallback] == 16} "missing theme did not retain actual bundled icon"
        image delete $fallback
    } finally {
        foreach key {XDG_DATA_HOME XDG_DATA_DIRS HOME} {
            if {[dict exists $savedEnvironment $key]} {set ::env($key) [dict get $savedEnvironment $key]} else {unset -nocomplain ::env($key)}
        }
        set ::bkappearance::settingsValues $savedSettings
        file delete -force $iconwork
        tk scaling $oldScaling
    }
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
    check {[.defaultMenu cget -background] eq "#303030" && [.defaultMenu cget -foreground] eq "#eeeeee" && [.defaultMenu cget -activebackground] eq "#414141"} "real default menu contrast not applied"
    proc checkExplicitMenus {} {
        check {[.explicitMenu cget -background] eq "#ffeeaa"} "explicit constructor color overwritten"
        foreach m {.entryMenu .tearoffMenu} {
            check {[$m entrycget [$m index end] -background] eq "#ffeeaa" && [$m entrycget [$m index end] -foreground] eq "black"} "explicit ordinary entry color overwritten ($m)"
        }
        check {[.resourceMenu cget -background] eq "#ffeeaa"} "explicit resource color overwritten"
        check {[.lateMenu cget -background] eq "#ffeeaa"} "explicit late color overwritten"
        foreach m {.explicitMenu .entryMenu .tearoffMenu .resourceMenu .lateMenu} {
            check {![dict exists $::bkappearance::ownedMenus $m]} "explicit menu was adopted ($m)"
        }
    }
    checkExplicitMenus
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
    ::bkappearance::monitor_changed [::bkappearance::remember_values $plan [dict create theme Adwaita font {Sans 20}]]
    update idletasks
    check {[ttk::style lookup . -foreground] eq "#202020" && [ttk::style lookup TEntry -fieldbackground] eq "#ffffff"} "real Tk live switch failed"
    check {[string equal -nocase [.body tag cget changed -background] "#C8A0FF"] && [font configure bkButtonFont -size] == 17 && [font configure bkFixedFont -size] == 19 && [font configure TkMenuFont -size] == 22} "theme/font switch changed explicit or semantic content"
    check {[font configure TkTextFont -size] == 20 && [font configure bkBoldFont -size] == 20 && [font configure bkNoticeFont -size] == 20} "owned UI font not changed on real Tk"
    check {[.defaultMenu cget -background] eq "#f0f0f0" && [.defaultMenu cget -foreground] eq "#202020"} "owned real Tk menu did not follow live palette"
    checkExplicitMenus
    # A complete actual role tuple can differ between the window, field
    # and selection; preserve native selected text and semantic content.
    set xfce {bg_color:#203040;fg_color:#eeeeee;base_color:#fafafa;text_color:#223344;selected_bg_color:#123456;selected_fg_color:#ffffff}
    ::bkappearance::monitor_changed [::bkappearance::remember_values $plan [dict create gtkPalette $xfce]]
    update idletasks
    check {[ttk::style lookup . -background] eq "#203040" && [ttk::style lookup TEntry -fieldbackground] eq "#fafafa" && [ttk::style lookup TEntry -foreground] eq "#223344"} "actual Tk independent window/field color roles wrong"
    check {[ttk::style lookup TEntry -selectbackground] eq "#123456" && [ttk::style lookup TEntry -selectforeground] eq "#ffffff" && [ttk::style lookup TEntry -foreground selected] eq "#ffffff"} "actual Tk selection color roles wrong"
    check {[.defaultMenu cget -background] eq "#203040" && [.defaultMenu cget -foreground] eq "#eeeeee" && [string equal -nocase [.body cget -background] "#FFFFFF"]} "native role menu or semantic content changed incorrectly"
    checkExplicitMenus
    set changed [string map {selected_fg_color:#ffffff selected_fg_color:#eeeeee} $xfce]
    ::bkappearance::monitor_changed [::bkappearance::remember_values $plan [dict create gtkPalette $changed]]
    check {[ttk::style lookup TEntry -selectforeground] eq "#eeeeee"} "actual Tk selection-only live change lost"
    ::bkappearance::monitor_changed [::bkappearance::remember_values $plan [dict create gtkPalette {bg_color:#203040}]]
    check {[ttk::style lookup . -background] eq "#f0f0f0" && [.defaultMenu cget -background] eq "#f0f0f0"} "partial desktop role read did not return to exact hint palette"
    checkExplicitMenus
    .defaultMenu configure -background #ffeeaa
    check {[.defaultMenu cget -background] eq "#ffeeaa" && ![dict exists $::bkappearance::ownedMenus .defaultMenu]} "explicit post-creation menu style not honored"
    destroy .dialog
    set timer $::bkappearance::monitorTimer
    destroy .
    check {$::bkappearance::monitorTimer eq {} && $timer ni [after info]} "root destroy left live theme timer"
    check {$::bkappearance::pendingMenus eq {} && $::bkappearance::ownedMenus eq {}} "root destroy left menu ownership"
} else {
    ::bkappearance::start
    check {[ttk::style theme use] eq $oldTheme} "native platform theme replaced"
    destroy .
}
puts "PASS: real Tk $ws appearance, dialog/root cursor and unchanged legacy content"
exit 0
