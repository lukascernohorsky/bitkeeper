# SPDX-License-Identifier: Apache-2.0
# Adapter for the shared nativeui snapshot. Optional settings only; the
# existing BitKeeper theme, fonts, and classic content remain the fallback.
namespace eval ::bkappearance {
    variable started 0
    variable nativeCursor 0
    variable xcursorBridge 0
    variable nativeFont 0
    variable activeProfile {}
    variable lastDesktop {}
    variable settingsValues {}
    variable monitorTimer {}
    variable generation 0
    variable savedCursor
}
proc ::bkappearance::legacy {} {
    expr {[info exists ::env(BK_GUI_THEME)] && $::env(BK_GUI_THEME) eq "legacy"}
}
proc ::bkappearance::probe_plan {} {
    set plan [::nativeui::appearance::probe_plan [tk windowingsystem] [ttk::style theme names] \
        [array get ::env] ::nativeui::cursor::executable]
    if {[dict get $plan desktop] eq "qt"} {
        # KDE stores QFont fields as a comma-separated value. Prefer its
        # matching reader; never load Qt or treat the string as Tcl code.
        foreach version {6 5} {
            if {[dict exists $plan probes scheme$version]} {
                dict set plan probes qtFont [list kreadconfig$version --file kdeglobals --group General --key font]
                break
            }
        }
    }
    return $plan
}
proc ::bkappearance::qtFont {value} {
    if {![regexp {^([^,]+),([1-9][0-9]?)(?:\.0+)?,[-0-9]+,} $value -> family size] ||
        $size < 6 || $size > 48 || [regexp {[[:cntrl:]]} $family]} {return {}}
    return "$family $size"
}
proc ::bkappearance::query {args} {
    ::nativeui::appearance::query {*}$args
}
# Only recognized light/dark preferences (or explicitly named variants)
# are useful as a palette hint. Unknown names do not prove a light theme.
proc ::bkappearance::colorHint {value} {
    set value [::nativeui::cursor::validTheme $value 0]
    set lower [string tolower $value]
    if {$lower in {prefer-dark prefer-light adwaita breeze greybird yaru arc} ||
        [regexp {(^|[^[:alnum:]])(dark|light)($|[^[:alnum:]])|^(breeze|adwaita)(dark|light)$} $lower]} {
        return $value
    }
    return {}
}
proc ::bkappearance::remember_values {plan values} {
    variable lastDesktop
    variable settingsValues
    # Settings are data, never theme names to load or command text.
    foreach key {theme scheme scheme5 scheme6} {
        if {[dict exists $values $key]} {
            dict set values $key [colorHint [dict get $values $key]]
        }
    }
    if {[dict exists $values qtFont]} {
        dict set values font [qtFont [dict get $values qtFont]]
        dict unset values qtFont
    }
    lassign [::nativeui::appearance::remember_values $lastDesktop $settingsValues $plan $values] lastDesktop settingsValues profile
    # An explicit GNOME application color preference takes precedence over
    # the theme-name approximation; other schemes remain shared behavior.
    if {[dict exists $settingsValues scheme] && [dict get $settingsValues scheme] in {prefer-dark prefer-light}} {
        set profile [::nativeui::appearance::profile $plan [dict remove $settingsValues theme]]
    }
    return $profile
}
proc ::bkappearance::hasColor {} {
    variable settingsValues
    expr {[dict exists $settingsValues theme] || [dict exists $settingsValues scheme]}
}
# Prefer whichever of black and white has higher contrast with the accent.
proc ::bkappearance::contrastText {color} {
    if {![regexp {^#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})$} $color -> r g b]} {return black}
    set linear {}
    foreach component [list $r $g $b] {
        scan $component %x value
        set value [expr {$value/255.0}]
        lappend linear [expr {$value <= 0.04045 ? $value/12.92 : pow(($value+0.055)/1.055,2.4)}]
    }
    lassign $linear r g b
    set luminance [expr {0.2126*$r+0.7152*$g+0.0722*$b}]
    expr {($luminance + 0.05)/0.05 >= 1.05/($luminance+0.05) ? "black" : "white"}
}
proc ::bkappearance::themeSettings {palette} {
    lassign $palette surface frame hover fg accent
    set contrast [contrastText $accent]
    set disabled [expr {$fg eq "#eeeeee" ? "#bdbdbd" : "#555555"}]
    ttk::style configure . -background $frame -foreground $fg -fieldbackground $surface \
        -bordercolor $hover -troughcolor $hover -lightcolor $hover -darkcolor $frame \
        -selectbackground $accent -selectforeground $contrast
    ttk::style map . -foreground [list disabled $disabled] \
        -background [list active $hover disabled $frame]
    foreach style {TEntry TCombobox Treeview} {
        ttk::style configure $style -fieldbackground $surface -background $surface -foreground $fg \
            -selectbackground $accent -selectforeground $contrast
        ttk::style map $style -foreground [list disabled $disabled selected $contrast] \
            -background [list selected $accent] -fieldbackground [list readonly $frame]
    }
    ttk::style configure TCheckbutton -indicatorbackground $surface
    ttk::style configure TRadiobutton -indicatorbackground $surface
}
proc ::bkappearance::applyTheme {profile} {
    if {![hasColor] || "clam" ni [ttk::style theme names]} {return 0}
    # Never overwrite an already configured third-party or explicit theme.
    if {[ttk::style theme use] ni {default alt classic clam bkAdaptive}} {return 0}
    # Recolor only our private derived theme, not the existing fallback.
    if {[catch {
        if {"bkAdaptive" ni [ttk::style theme names]} {
            ttk::style theme create bkAdaptive -parent clam
        }
        ttk::style theme settings bkAdaptive [list ::bkappearance::themeSettings [dict get $profile palette]]
        ttk::style theme use bkAdaptive
    }]} {return 0}
    return 1
}
proc ::bkappearance::cursorInit {} {
    # Inherit native pointer from the window system; do not set children
    # or explicit user resources.
    option add *Toplevel.cursor {} widgetDefault
    set spec [. configure -cursor]
    if {[lindex $spec 4] ne {} && [lindex $spec 4] eq [lindex $spec 3] &&
        [option get . cursor Cursor] eq {}} {
        . configure -cursor {}
    }
}
# Wish has already initialized Tk when a BitKeeper tool script starts.
# Reuse nativeui's validated, bounded desktop reads without writing the
# environment at that point. The bridge can select explicit images after
# Tk initialization but before the root/client windows are first mapped.
proc ::bkappearance::sampleCursorHints {} {
    set environment [array get ::env]
    ::nativeui::cursor::capture_provenance $environment
    set result [::nativeui::cursor::hints $::tcl_platform(platform) $::tcl_platform(os) $environment]
    foreach {key validator} {XCURSOR_THEME validTheme XCURSOR_SIZE validSize} {
        if {[dict exists $environment $key]} {
            set value [dict get $environment $key]
            if {$validator eq "validTheme"} {
                set value [::nativeui::cursor::validTheme $value 0]
            } else {
                set value [::nativeui::cursor::validSize $value]
            }
            if {$value ne {}} {dict set result $key $value}
        }
    }
    set ::nativeui::cursor::cursorValues [dict merge $::nativeui::cursor::cursorValues $result]
}
proc ::bkappearance::newToplevel {command code result op} {
    # A leave trace runs after a successful Tk toplevel creation but before
    # the caller's first opportunity to map it. Do not change explicit
    # cursor roles or propagate optional-adapter errors into creation.
    if {$code == 0} {catch {::nativeui::cursor::apply_native $result}}
}
proc ::bkappearance::cursorDestroyed {window} {
    if {$window eq "."} {
        catch {trace remove execution ::toplevel leave ::bkappearance::newToplevel}
        ::nativeui::cursor::stop_cursor_probe
    }
}
proc ::bkappearance::initXcursor {} {
    variable xcursorBridge
    # Load only the module copied into this staged installation, not an
    # auto_path package, environment override, or sibling project.
    set module [file join $::nativeui::cursor::moduleDir nativecursor[info sharedlibextension]]
    if {![file isfile $module] || [catch {load $module Nativecursor}]} {return 0}
    sampleCursorHints
    # Loading a stub extension does not prove that libXcursor or the
    # requested image exists. Test a withdrawn temporary client window
    # before changing any visible window or fallback configuration.
    set probe .bkNativeCursorProbe
    if {[winfo exists $probe]} {return 0}
    set applied 0
    try {
        toplevel $probe -class BkNativeCursorProbe -cursor {}
        wm withdraw $probe
        set applied [::nativeui::cursor::apply_native $probe]
    } on error {message options} {
        set applied 0
    } finally {
        catch {destroy $probe}
    }
    if {!$applied} {return 0}
    cursorInit
    set xcursorBridge 1
    ::nativeui::cursor::init_native
    trace add execution ::toplevel leave ::bkappearance::newToplevel
    bind all <Destroy> +[list ::bkappearance::cursorDestroyed %W]
    return 1
}
proc ::bkappearance::rootBusy {} {
    variable nativeCursor
    variable savedCursor
    if {$nativeCursor && ![info exists savedCursor]} {set savedCursor [. cget -cursor]}
    . configure -cursor watch
}
proc ::bkappearance::rootIdle {} {
    variable nativeCursor
    variable savedCursor
    if {!$nativeCursor} {. configure -cursor left_ptr;return}
    if {[info exists savedCursor]} {
        . configure -cursor $savedCursor
        unset savedCursor
    }
    if {$::bkappearance::xcursorBridge} {::nativeui::cursor::apply_native .}
}
# Retain the legacy paired classic surfaces and diff colors for contrast;
# only Ttk chrome is adapted during this first milestone.
proc ::bkappearance::classicBackground {fallback} {
    if {[ttk::style theme use] eq "bkAdaptive"} {return #eeeeee}
    return $fallback
}
proc ::bkappearance::monitor_enabled {} {
    expr {![legacy] && [winfo exists .] && [tk windowingsystem] eq "x11"}
}
proc ::bkappearance::monitor_begin {epoch} {
    ::nativeui::appearance::monitor_begin ::bkappearance $epoch
}
proc ::bkappearance::monitor_step {epoch plan remaining values} {
    ::nativeui::appearance::monitor_step ::bkappearance $epoch $plan $remaining $values
}
proc ::bkappearance::monitor_changed {profile} {
    variable activeProfile
    # Live colors affect only Ttk chrome; do not overwrite saved fonts/zoom.
    applyTheme $profile
    set activeProfile $profile
    ::nativeui::appearance::schedule_monitor ::bkappearance
}
proc ::bkappearance::destroyed {window} {
    if {$window eq "."} {::nativeui::appearance::stop_monitor ::bkappearance}
}
proc ::bkappearance::start {} {
    variable started
    variable nativeCursor
    variable nativeFont
    variable activeProfile
    if {$started} {return}
    set started 1
    if {[legacy]} {return}
    set ws [tk windowingsystem]
    set current [ttk::style theme use]
    # Keep the native Windows/macOS Ttk theme as provided by Tk.
    if {($ws eq "win32" && $current in {vista xpnative winnative}) ||
        ($ws eq "aqua" && $current eq "aqua")} {
        set nativeCursor 1
        set nativeFont 1
        cursorInit
        return
    }
    if {$ws ne "x11"} {return}
    set plan [probe_plan]
    set values {}
    dict for {key command} [dict get $plan probes] {dict set values $key [query {*}$command]}
    set profile [remember_values $plan $values]
    set activeProfile $profile
    set color [applyTheme $profile]
    set font [dict get $profile fontSpec]
    if {$font ne {} && ![catch {::nativeui::appearance::apply_named_fonts $font {}} changed] && $changed} {
        set nativeFont 1
    }
    if {[initXcursor]} {
        set nativeCursor 1
    } elseif {$color || $nativeFont} {
        set nativeCursor 1
        cursorInit
    }
    # Missing/failed probes leave the exact legacy fallback with no polling.
    if {$color && [dict size [dict get $plan probes]]} {
        bind all <Destroy> +[list ::bkappearance::destroyed %W]
        ::nativeui::appearance::schedule_monitor ::bkappearance
    }
}
