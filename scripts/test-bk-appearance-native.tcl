# SPDX-License-Identifier: Apache-2.0
# Exact production Tcl modules; widget/settings commands modeled headlessly.
if {$argc != 1} {error "usage: test-bk-appearance-native.tcl staging-directory"}
set root [file dirname [file dirname [file normalize [info script]]]]
set gui [file join $root src gui]
foreach source {nativeui/cursor.tcl nativeui/appearance.tcl bkappearance.tcl config.tcl} {source [file join $gui $source]}
proc check {condition message} {if {![uplevel 1 [list expr $condition]]} {error $message}}
namespace eval ttk {}
proc tk {sub} {check {$sub eq "windowingsystem"} "unexpected tk call";return $::ws}
proc ttk::style {sub args} {
    switch -- $sub {
        theme {
            switch -- [lindex $args 0] {
                names {return $::themes}
                use {if {[llength $args] == 2} {set ::theme [lindex $args 1]};return $::theme}
                create {lappend ::themes [lindex $args 1]}
                settings {uplevel #0 [lindex $args 2]}
                default {error "unsupported theme command $args"}
            }
        }
        configure {set style [lindex $args 0];dict for {k v} [lrange $args 1 end] {dict set ::styles $style $k $v}}
        map {set style [lindex $args 0];dict for {k v} [lrange $args 1 end] {dict set ::maps $style $k $v}}
        lookup {return [dict get $::styles {*}$args]}
        default {error "unsupported style command $sub"}
    }
}
proc font {sub args} {
    switch -- $sub {
        names {return [dict keys $::fonts]}
        configure {
            set name [lindex $args 0]
            if {[llength $args] == 1} {return [dict get $::fonts $name]}
            dict for {k v} [lrange $args 1 end] {dict set ::fonts $name $k $v}
        }
        create {dict set ::fonts [lindex $args 0] [lrange $args 1 end]}
        actual {return [dict get $::fonts [lindex $args 0]]}
        default {error "unsupported font command $sub"}
    }
}
proc bind {args} {}
proc getScreenSize {} {return 1920x1080}
proc winfo {sub window} {check {$sub eq "exists" && $window eq "."} "unexpected winfo";return 1}
proc option {sub args} {
    if {$sub eq "get"} {return $::resourceCursor}
    if {$sub eq "add"} {lappend ::optionWrites $args;return}
    error "unexpected option command"
}
proc . {sub args} {
    if {$sub eq "cget"} {return $::cursor}
    if {$sub eq "configure" && [llength $args] == 1} {return [list -cursor cursor Cursor $::defaultCursor $::cursor]}
    if {$sub eq "configure" && [llength $args] == 2} {set ::cursor [lindex $args 1];return}
    error "unexpected root command"
}
# Settings commands are modeled only in this test, not in production.
rename ::nativeui::cursor::executable ::nativeui::cursor::realExecutable
proc ::nativeui::cursor::executable {name} {expr {$name in {kreadconfig6 kreadconfig5} ? "/fixture/$name" : {}}}
rename ::bkappearance::query ::bkappearance::realQuery
proc ::bkappearance::query {args} {
    lappend ::queries $args
    set key [join $args " "]
    if {[dict exists $::queryValues $key]} {return [dict get $::queryValues $key]}
    return {}
}
proc reset {{windowing x11} {desktop {}} {initial default}} {
    ::nativeui::appearance::stop_monitor ::bkappearance
    foreach var {started nativeCursor nativeFont} {set ::bkappearance::$var 0}
    foreach var {activeProfile lastDesktop settingsValues monitorTimer ownTkFonts ownBkFonts appliedFontSpec chromePalette chromeRoles fallbackTheme} {set ::bkappearance::$var {}}
    set ::bkappearance::chromeStarted 0
    set ::bkappearance::chromeActive 0
    unset -nocomplain ::gc ::usergc ::State
    unset -nocomplain ::bkappearance::savedCursor ::env(BK_GUI_THEME) ::env(DESKTOP_SESSION)
    set ::env(XDG_CURRENT_DESKTOP) $desktop
    set ::ws $windowing; set ::theme $initial
    set ::themes [list default clam alt classic bk $initial]
    set ::styles [dict create . {-background #d9d9d9 -foreground black}]
    set ::maps {};set ::fonts {}
    foreach named {TkDefaultFont TkTextFont TkFixedFont TkMenuFont} {
        dict set ::fonts $named {-family Sans -size 12 -weight normal -slant roman -underline 0 -overstrike 0}
    }
    set ::queries {};set ::optionWrites {};set ::queryValues {}
    set ::resourceCursor {};set ::defaultCursor left_ptr;set ::cursor left_ptr
}
reset
::bkappearance::start
check {$theme eq "default" && !$::bkappearance::nativeFont && !$::bkappearance::nativeCursor && $queries eq {} && $::bkappearance::monitorTimer eq {}} "unknown desktop changed fallback"
initFonts fixture defaults
check {[dict get $fonts TkTextFont -size] == -14 && [dict get $fonts TkDefaultFont -size] == -14} "legacy X11 font fallback changed"
::bkappearance::rootBusy; ::bkappearance::rootIdle
check {$cursor eq "left_ptr" && $optionWrites eq {}} "legacy cursor fallback changed"
reset x11 XFCE
set queryValues [dict create {xfconf-query -c xsettings -p /Net/ThemeName} {;}]
::bkappearance::start
check {$theme eq "default" && $::bkappearance::monitorTimer eq {} && !$::bkappearance::nativeCursor} "failed/malformed probe was treated as native"
reset x11 XFCE
set queryValues [dict create {xfconf-query -c xsettings -p /Net/ThemeName} {Unknown Custom Theme}]
::bkappearance::start
check {$theme eq "default" && $::bkappearance::monitorTimer eq {}} "unknown theme was presumed light"
reset x11 KDE
set ::env(BK_GUI_THEME) legacy
::bkappearance::start
check {$queries eq {} && $theme eq "default"} "legacy override probed settings"
reset x11 XFCE
set queryValues [dict create {xfconf-query -c xsettings -p /Net/ThemeName} {Adwaita-dark} {xfconf-query -c xsettings -p /Gtk/FontName} {Noto Sans 13}]
::bkappearance::start
check {$theme eq "bkAdaptive" && $::bkappearance::nativeFont && $::bkappearance::nativeCursor} "verified XFCE settings not applied"
check {[dict get $styles . -background] eq "#303030" && [dict get $styles TEntry -fieldbackground] eq "#242424" && [dict get $styles . -foreground] eq "#eeeeee"} "dark palette not applied"
check {[dict get $fonts TkTextFont -family] eq "Noto Sans" && [dict get $fonts TkTextFont -size] == 13 && [dict get $fonts TkFixedFont -size] == 12} "system font or content font changed unexpectedly"
initFonts fixture defaults
check {[dict get $fonts bkButtonFont -size] == 13 && [dict get $fonts bkFixedFont -size] == 12} "initFonts overwrote verified system font"
array set gc [array get defaults]
# Tool-specific explicit config, fixed font saved zoom, manual Tk customization.
set usergc(buttonFont) {-family Sans -size 15 -weight normal -slant roman -underline 0 -overstrike 0}
set usergc(fixture.buttonFont) {-family Sans -size 16 -weight normal -slant roman -underline 0 -overstrike 0}
set ::State(fixedFont@1920x1080) {-family Mono -size 19 -weight normal -slant roman -underline 0 -overstrike 0}
configureFonts fixture
font configure TkMenuFont -size 18
check {[dict get $fonts bkButtonFont -size] == 16 && [dict get $fonts bkFixedFont -size] == 19} "explicit/saved font precedence changed"
check {[::bkappearance::classicBackground red] eq "#eeeeee"} "mixed legacy surfaces lost contrast pair"
check {$cursor eq {} && [lindex $optionWrites 0] eq {*Toplevel.cursor {} widgetDefault}} "root inherited cursor not initialized"
::bkappearance::rootBusy;::bkappearance::rootBusy;::bkappearance::rootIdle
check {$cursor eq {}} "repeated busy operation lost inherited cursor"
set cursor crosshair
::bkappearance::rootBusy;::bkappearance::rootIdle
check {$cursor eq "crosshair"} "explicit cursor not restored"
set plan [::bkappearance::probe_plan]
set previous  $::bkappearance::activeProfile
set new [::bkappearance::remember_values $plan [dict create theme {} font {}]]
check {$new eq $previous} "failed live reads reset theme"
check {[::bkappearance::remember_values $plan [dict create theme {Unknown Custom Theme}]] eq $previous} "unknown live theme lost verified palette"
set n [::bkappearance::remember_values $plan [dict create theme Adwaita font {Noto Sans 20}]]
::bkappearance::monitor_changed $n
check {[dict get $styles . -foreground] eq "#202020" && [dict get $styles . -background] eq "#f0f0f0" && [dict get $fonts TkTextFont -size] == 20} "live color/font update did not apply"
check {[dict get $fonts bkButtonFont -size] == 16 && [dict get $fonts bkFixedFont -size] == 19 && [dict get $fonts TkMenuFont -size] == 18} "explicit or manual font was overwritten"
check {[dict get $fonts bkBoldFont -size] == 20 && [dict get $fonts bkBoldFont -weight] eq "bold" && [dict get $fonts bkNoticeFont -size] == 20} "owned UI font not updated"
set timer $::bkappearance::monitorTimer
::nativeui::appearance::schedule_monitor ::bkappearance
check {$timer ne {} && $::bkappearance::monitorTimer eq $timer} "duplicate timer"
::bkappearance::destroyed .
check {$::bkappearance::monitorTimer eq {} && $timer ni [after info]} "timer not cleaned on root destroy"
reset x11 GNOME
set queryValues [dict create {gsettings get org.gnome.desktop.interface color-scheme} prefer-light {gsettings get org.gnome.desktop.interface gtk-theme} Adwaita-dark]
::bkappearance::start
check {[dict get $styles . -background] eq "#f0f0f0"} "explicit GNOME preference lost precedence"
reset x11 KDE
set queryValues [dict create {kreadconfig6 --file kdeglobals --group General --key ColorScheme} {Breeze Dark} {kreadconfig5 --file kdeglobals --group General --key ColorScheme} Breeze]
::bkappearance::start
check {[dict get $styles . -background] eq "#303030" && !$::bkappearance::nativeFont} "KDE 6 scheme or independent font fallback failed"
reset x11 KDE
set queryValues [dict create {kreadconfig6 --file kdeglobals --group General --key font} {Noto Sans,11,-1,5,50,0,0,0,0,0}]
::bkappearance::start
check {$theme eq "default" && $::bkappearance::nativeFont && [dict get $fonts TkDefaultFont -size] == 11 && $::bkappearance::monitorTimer ne {}} "KDE font-only capability changed fallback theme or lost monitor/font"
set plan [::bkappearance::probe_plan]
set previous $::bkappearance::activeProfile
set next [::bkappearance::remember_values $plan [dict create scheme6 Breeze]]
check {$next ne $previous && [dict get $next palette] eq [dict get $previous palette] && [dict get $next verifiedColor]} "newly verified light preference was not observed"
::bkappearance::monitor_changed $next
check {$theme eq "bkAdaptive"} "font-only monitor ignored newly verified theme"
check {[::bkappearance::qtFont {Noto Sans,-1,16,5,50}] eq {} && [::bkappearance::qtFont {Noto Sans,99,-1,5,50}] eq {}} "invalid QFont was accepted"
reset x11 KDE gtkbridge
set queryValues [dict create {kreadconfig5 --file kdeglobals --group General --key ColorScheme} {Breeze Dark}]
::bkappearance::start
check {$theme eq "gtkbridge"} "user-configured theme was overwritten"
foreach {windowing initial} {win32 vista aqua aqua} {
    reset $windowing {} $initial
    ::bkappearance::start
    check {$theme eq $initial && $::queries eq {}} "unexpected query"
    check {$::bkappearance::nativeFont && $::bkappearance::nativeCursor && [dict get $styles . -background] eq "#d9d9d9"} "OS theme modified"
}
# Real local KDE configuration, not a guessed color scheme name.
set configdir [file join [lindex $argv 0] {kde fixture}]
file mkdir $configdir
set chan [open [file join $configdir kdeglobals] w]
puts $chan {[Colors:Window]
BackgroundNormal=238,236,230
ForegroundNormal=17,34,51
BackgroundAlternate=218,216,210
ForegroundInactive=90,91,92
[Colors:View]
BackgroundNormal=250,248,245
ForegroundNormal=34,51,68
ForegroundInactive=112,112,112
[Colors:Selection]
BackgroundNormal=18,52,86
ForegroundNormal=245,245,245}
close $chan
set kde [::bkappearance::kdeColorRoles [dict create XDG_CONFIG_HOME $configdir]]
check {[dict get $kde frame] eq "#eeece6" && [dict get $kde surfaceFg] eq "#223344" && [dict get $kde selectionFg] eq "#f5f5f5"} "actual KDE config roles not read"
check {[::bkappearance::kdeColorRoles [dict create XDG_CONFIG_HOME [file join $configdir absent]]] eq {}} "missing KDE config did not fall back"
reset x11 KDE
set queryValues [dict create {bk-read-kde-color-roles} $kde]
::bkappearance::start
check {$theme eq "bkAdaptive" && [dict get $styles . -background] eq "#eeece6" && [dict get $styles TEntry -fieldbackground] eq "#faf8f5" && [dict get $styles TEntry -foreground] eq "#223344" && [dict get $styles Treeview -selectforeground] eq "#f5f5f5"} "complete desktop roles not applied"
set plan [::bkappearance::probe_plan]
set previous $::bkappearance::activeProfile
set current [::bkappearance::remember_values $plan [dict create qtPalette [dict replace $kde selectionFg #ffffff]]]
check {[dict get $current palette] eq [dict get $previous palette] && $current ne $previous} "selection-only role change not observed"
::bkappearance::monitor_changed $current
check {[dict get $styles TEntry -selectforeground] eq "#ffffff"} "selection-only role live update lost"
check {[::bkappearance::remember_values $plan [dict create qtPalette {}]] eq $current} "transient read failure erased last verified roles"
set invalid [::bkappearance::remember_values $plan [dict create qtPalette [dict replace $kde selectionFg #123456]]]
check {![dict exists $invalid nativeRoles] && ![dict get $invalid verifiedColor]} "unreadable complete selection accepted"
::bkappearance::monitor_changed $invalid
check {$theme eq "default"} "color-only invalid update did not restore original theme"
reset x11 XFCE
set xfce {bg_color:#203040;fg_color:#eeeeee;base_color:#fafafa;text_color:#223344;selected_bg_color:#123456;selected_fg_color:#ffffff}
set queryValues [dict create {xfconf-query -c xsettings -p /Gtk/ColorScheme} $xfce]
::bkappearance::start
check {$theme eq "bkAdaptive" && [dict get $styles . -background] eq "#203040" && [dict get $styles TEntry -fieldbackground] eq "#fafafa" && [dict get $styles . -foreground] eq "#eeeeee" && [dict get $styles TEntry -foreground] eq "#223344"} "complete XSettings color roles not applied"
set plan [::bkappearance::probe_plan]
set invalid [::bkappearance::remember_values $plan [dict create theme Greybird gtkPalette {bg_color:#203040}]]
check {![dict exists $invalid nativeRoles] && [dict get $invalid palette] eq [list #ffffff #f0f0f0 #e0e0e0 #202020 #3584e4]} "partial XSettings set mixed with old role tuple"
::bkappearance::monitor_changed $invalid
check {[dict get $styles . -background] eq "#f0f0f0"} "valid theme hint fallback lost"
reset x11 KDE gtkbridge
set queryValues [dict create {bk-read-kde-color-roles} $kde]
::bkappearance::start
check {$theme eq "gtkbridge"} "actual system role palette overwrote explicit user theme"
foreach {color expected} {#000000 white #ffffff black #3584e4 black #3daee9 black} {
    check {[::bkappearance::contrastText $color] eq $expected} "contrast calculation wrong for $color"
}
# Both packaging paths embed pinned sources and adapter into all tools.
set tools {bugform citool csettool difftool fm3tool fmtool helptool installtool msgtool outputtool renametool revtool setuptool supportform}
foreach platform {unix win32} {
    set dest [file join [lindex $argv 0] $platform]
    exec [info nameofexecutable] [file join $root scripts stage-gui.tcl] $platform $gui $dest all
    foreach tool $tools {
        set fd [open [file join $dest lib $tool] r];set data [read $fd];close $fd
        check {[info complete $data] && [regexp -all -line {^::bkappearance::start$} $data] == 1} "missing bootstrap in $platform/$tool"
        foreach source {nativeui/cursor.tcl nativeui/appearance.tcl bkappearance.tcl} {
            set fd [open [file join $gui $source] r];set contents [read $fd];close $fd
            check {[string first $contents $data] >= 0} "snapshot missing from $platform/$tool"
        }
    }
}
puts "PASS: exact nativeui/bk appearance profiles, fallback, fonts, cursor, monitor, and 28 staged GUI scripts"
