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
    variable ownTkFonts {}
    variable ownBkFonts {}
    variable appliedFontSpec {}
    variable chromeStarted 0
    variable chromeActive 0
    variable fallbackTheme {}
    variable chromePalette {}
    variable chromeRoles {}
    variable classicOptionBackground {}
    variable pendingMenus {}
    variable ownedMenus {}
    variable menuApplying {}
}
proc ::bkappearance::legacy {} {
    expr {[info exists ::env(BK_GUI_THEME)] && $::env(BK_GUI_THEME) eq "legacy"}
}
proc ::bkappearance::probe_plan {} {
    set plan [::nativeui::appearance::probe_plan [tk windowingsystem] [ttk::style theme names] \
        [array get ::env] ::nativeui::cursor::executable]
    switch -- [dict get $plan desktop] {
        xfce {
            dict set plan probes iconTheme {xfconf-query -c xsettings -p /Net/IconThemeName}
            dict set plan probes gtkPalette {xfconf-query -c xsettings -p /Gtk/ColorScheme}
        }
        gtk {dict set plan probes iconTheme {gsettings get org.gnome.desktop.interface icon-theme}}
    }
    if {[dict get $plan desktop] eq "qt"} {
        dict set plan probes qtPalette {bk-read-kde-color-roles}
        # KDE stores QFont fields as a comma-separated value. Prefer its
        # matching reader; never load Qt or treat the string as Tcl code.
        foreach version {6 5} {
            if {[dict exists $plan probes scheme$version]} {
                dict set plan probes qtFont [list kreadconfig$version --file kdeglobals --group General --key font]
                dict set plan probes iconTheme [list kreadconfig$version --file kdeglobals --group Icons --key Theme]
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
    if {$args eq {bk-read-kde-color-roles}} {
        if {[catch {kdeColorRoles [array get ::env]} roles]} {return {}}
        return $roles
    }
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
    set previousDesktop $lastDesktop
    set previousHint [dict filter $settingsValues key theme scheme]
    set roles {};set completeRead 0
    if {[dict get $plan desktop] eq "qt" && [dict exists $values qtPalette]} {
        set completeRead [expr {[dict get $values qtPalette] ne {}}]
        set roles [validatedRoles [dict get $values qtPalette]]
    } elseif {[dict get $plan desktop] eq "xfce" && [dict exists $values gtkPalette]} {
        set completeRead [expr {[dict get $values gtkPalette] ne {}}]
        set roles [gtkColorRoles [dict get $values gtkPalette]]
    }
    dict unset values qtPalette
    dict unset values gtkPalette
    if {$roles ne {}} {dict set values nativeRoles $roles}
    # Settings are data, never theme names to load or command text.
    foreach key {theme scheme scheme5 scheme6} {
        if {[dict exists $values $key]} {
            dict set values $key [colorHint [dict get $values $key]]
        }
    }
    if {[dict exists $values iconTheme]} {
        dict set values iconTheme [::nativeui::cursor::validTheme [dict get $values iconTheme] 0]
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
    # On a newly verified theme-name change, do not retain a previous
    # desktop role tuple if the current read could not verify a new one.
    if {$roles eq {} && ($completeRead || $previousDesktop ne $lastDesktop || $previousHint ne [dict filter $settingsValues key theme scheme])} {
        dict unset settingsValues nativeRoles
    }
    if {[dict exists $settingsValues nativeRoles]} {
        set roles [dict get $settingsValues nativeRoles]
        dict set profile nativeRoles $roles
        dict set profile palette [list [dict get $roles surface] [dict get $roles frame] [dict get $roles hover] [dict get $roles frameFg] [dict get $roles selection]]
    }
    # A newly verified light profile can have the same colors as the
    # generic fallback. The shared observer must still notice qualification.
    dict set profile verifiedColor [hasColor]
    dict set profile iconTheme [iconTheme]
    return $profile
}
proc ::bkappearance::hasColor {} {
    variable settingsValues
    expr {[dict exists $settingsValues theme] || [dict exists $settingsValues scheme] || [dict exists $settingsValues nativeRoles]}
}
# Actual exported desktop color roles, all-or-nothing. KDE's user config
# is read locally; Xfce's optional named XSettings scheme is queried via
# the existing bounded adapter. No theme files or executable text loaded.
proc ::bkappearance::kdeColorRoles {environment} {
    set path {}
    if {[dict exists $environment XDG_CONFIG_HOME] && [file pathtype [dict get $environment XDG_CONFIG_HOME]] eq "absolute"} {
        set path [file join [dict get $environment XDG_CONFIG_HOME] kdeglobals]
    } elseif {[dict exists $environment HOME] && [file pathtype [dict get $environment HOME]] eq "absolute"} {
        set path [file join [dict get $environment HOME] .config kdeglobals]
    }
    if {$path eq {} || ![file isfile $path] || [file size $path] > 65536} {return {}}
    set wanted [dict create Colors:Window/BackgroundNormal frame Colors:Window/ForegroundNormal frameFg \
        Colors:Window/BackgroundAlternate hover Colors:Window/ForegroundInactive disabled \
        Colors:View/BackgroundNormal surface Colors:View/ForegroundNormal surfaceFg \
        Colors:View/ForegroundInactive fieldDisabled Colors:Selection/BackgroundNormal selection \
        Colors:Selection/ForegroundNormal selectionFg]
    set ch [open $path rb]
    try {set data [read $ch 65537]} finally {close $ch}
    if {[string length $data] > 65536} {return {}}
    set section {};set roles {}
    foreach line [split $data \n] {
        set line [string trim $line]
        if {[regexp {^\[([^\]]+)\]$} $line -> section]} {continue}
        if {![regexp {^([A-Za-z]+)=(.*)$} $line -> key value] || ![dict exists $wanted $section/$key]} {continue}
        dict set roles [dict get $wanted $section/$key] [kdeRgb $value]
    }
    # A successfully read config with no applicable entries is different
    # from an unavailable file: explicitly discard any previous role tuple.
    if {$roles eq {}} {return [dict create noRoles 1]}
    return $roles
}
proc ::bkappearance::kdeRgb {value} {
    if {![regexp {^\s*(0|[1-9][0-9]{0,2}),\s*(0|[1-9][0-9]{0,2}),\s*(0|[1-9][0-9]{0,2})\s*$} $value -> r g b] || $r>255 || $g>255 || $b>255} {return {}}
    return [format #%02x%02x%02x $r $g $b]
}
proc ::bkappearance::gtkColorRoles {value} {
    set wanted [dict create bg_color frame fg_color frameFg base_color surface text_color surfaceFg \
        selected_bg_color selection selected_fg_color selectionFg]
    set roles {}
    foreach line [split $value "\n;"] {
        if {![regexp {^\s*([a-z_]+)\s*:\s*(#[0-9A-Fa-f]{6})\s*$} $line -> key color] || ![dict exists $wanted $key]} {continue}
        dict set roles [dict get $wanted $key] [string tolower $color]
    }
    return [validatedRoles $roles]
}
proc ::bkappearance::luminance {color} {
    if {![regexp {^#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})$} $color -> r g b]} {error "not a concrete color"}
    set linear {}
    foreach component [list $r $g $b] {
        scan $component %x value
        set value [expr {$value/255.0}]
        lappend linear [expr {$value <= 0.04045 ? $value/12.92 : pow(($value+0.055)/1.055,2.4)}]
    }
    lassign $linear r g b
    expr {0.2126*$r+0.7152*$g+0.0722*$b}
}
proc ::bkappearance::contrastRatio {a b} {
    lassign [lsort -real [list [luminance $a] [luminance $b]]] lo hi
    expr {($hi+0.05)/($lo+0.05)}
}
proc ::bkappearance::blendColor {from to amount} {
    scan $from #%2x%2x%2x r g b
    scan $to #%2x%2x%2x tr tg tb
    format #%02x%02x%02x [expr {round($r+($tr-$r)*$amount)}] [expr {round($g+($tg-$g)*$amount)}] [expr {round($b+($tb-$b)*$amount)}]
}
proc ::bkappearance::validatedRoles {roles} {
    # Reject incomplete or unreadable palette as a whole; never mix a new
    # background with a stale foreground from a separate settings read.
    try {
        set result {}
        foreach key {frame frameFg surface surfaceFg selection selectionFg} {
            set color [dict get $roles $key]
            luminance $color
            dict set result $key [string tolower $color]
        }
        foreach {bg fg} {frame frameFg surface surfaceFg selection selectionFg} {
            if {[contrastRatio [dict get $result $bg] [dict get $result $fg]] < 4.5} {return {}}
        }
        foreach {key bg fg} {hover frame frameFg disabled frame frameFg fieldDisabled surface surfaceFg} {
            set background [dict get $result $bg];set foreground [dict get $result $fg]
            if {$key eq "hover"} {
                set minimum 4.5;set base $foreground;set color $background
                set suggestion [blendColor $background $foreground 0.1]
            } else {
                set minimum 3.0;set base $background;set color $foreground
                set suggestion [blendColor $foreground $background 0.3]
            }
            if {[contrastRatio $base $suggestion] >= $minimum} {set color $suggestion}
            if {[dict exists $roles $key] && ![catch {contrastRatio $base [dict get $roles $key]} ratio] && $ratio >= $minimum} {set color [dict get $roles $key]}
            dict set result $key [string tolower $color]
        }
        return $result
    } on error {message options} {return {}}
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
proc ::bkappearance::themeSettings {profile} {
    lassign [dict get $profile palette] surface frame hover fg accent
    set contrast [contrastText $accent]
    set disabled [expr {$fg eq "#eeeeee" ? "#bdbdbd" : "#555555"}]
    set fieldFg $fg;set fieldDisabled $disabled
    if {[dict exists $profile nativeRoles]} {
        set roles [dict get $profile nativeRoles]
        set contrast [dict get $roles selectionFg]
        set disabled [dict get $roles disabled]
        set fieldFg [dict get $roles surfaceFg]
        set fieldDisabled [dict get $roles fieldDisabled]
    }
    ttk::style configure . -background $frame -foreground $fg -fieldbackground $surface \
        -bordercolor $hover -troughcolor $hover -lightcolor $hover -darkcolor $frame \
        -selectbackground $accent -selectforeground $contrast
    ttk::style map . -foreground [list disabled $disabled] \
        -background [list active $hover disabled $frame]
    foreach style {TEntry TCombobox Treeview} {
        ttk::style configure $style -fieldbackground $surface -background $surface -foreground $fieldFg \
            -selectbackground $accent -selectforeground $contrast
        ttk::style map $style -foreground [list disabled $fieldDisabled selected $contrast] \
            -background [list selected $accent] -fieldbackground [list readonly $frame]
        if {[dict exists $profile nativeRoles]} {
            ttk::style map $style -foreground [list {disabled readonly} $disabled selected $contrast disabled $fieldDisabled readonly $fg]
        }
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
        ttk::style theme settings bkAdaptive [list ::bkappearance::themeSettings $profile]
        ttk::style theme use bkAdaptive
    }]} {return 0}
    return 1
}
# Track only fonts for roles that the adapter owns. Keep exact snapshots,
# not just point size: manual changes of any font attribute relinquish the
# role. Content fonts, explicit config-gui settings and saved zoom stay put.
proc ::bkappearance::captureTkFonts {spec} {
    variable ownTkFonts
    variable appliedFontSpec
    set ownTkFonts {}
    set appliedFontSpec $spec
    set names [font names]
    foreach name {TkDefaultFont TkTextFont TkMenuFont TkHeadingFont TkCaptionFont TkSmallCaptionFont TkIconFont TkTooltipFont} {
        if {$name in $names} {dict set ownTkFonts $name [font configure $name]}
    }
}
proc ::bkappearance::legacyFontSize {name size} {
    variable ownTkFonts
    # initFonts itself may apply the historical default before a valid font
    # preference arrives. Record this known change, not user modifications.
    set before [font configure $name]
    font configure $name -size $size
    if {[dict exists $ownTkFonts $name] && [dict get $ownTkFonts $name] eq $before} {
        dict set ownTkFonts $name [font configure $name]
    }
}
proc ::bkappearance::trackConfiguredFont {role name owned} {
    variable ownBkFonts
    if {$role ni {buttonFont boldFont noticeFont}} {return}
    if {$owned} {
        dict set ownBkFonts $name [list $role [font configure $name]]
    } else {
        dict unset ownBkFonts $name
    }
}
proc ::bkappearance::liveFonts {spec} {
    variable ownTkFonts
    variable ownBkFonts
    variable appliedFontSpec
    variable nativeFont
    if {$spec eq {} || $spec eq $appliedFontSpec} {return}
    lassign $spec family size
    set names [font names]
    dict for {name before} $ownTkFonts {
        if {$name ni $names || [font configure $name] ne $before} {
            dict unset ownTkFonts $name
            continue
        }
        if {![catch {font configure $name -family $family -size $size}]} {
            dict set ownTkFonts $name [font configure $name]
            set nativeFont 1
        }
    }
    dict for {name info} $ownBkFonts {
        lassign $info role before
        if {$name ni $names || [font configure $name] ne $before} {
            dict unset ownBkFonts $name
            continue
        }
        if {![catch {font configure $name -family $family -size $size}]} {
            set actual [font configure $name]
            dict set ownBkFonts $name [list $role $actual]
            if {[info exists ::gc(default.$role)]} {set ::gc(default.$role) $actual}
        }
    }
    set appliedFontSpec $spec
}
# Optional Freedesktop raster subset; no theme text is executed.
proc ::bkappearance::iconTheme {} {
    variable settingsValues
    if {[dict exists $settingsValues iconTheme]} {return [dict get $settingsValues iconTheme]}
    return {}
}
proc ::bkappearance::iconRoots {environment} {
    set roots {}
    if {[dict exists $environment XDG_DATA_HOME] && [file pathtype [dict get $environment XDG_DATA_HOME]] eq "absolute"} {
        lappend roots [file join [dict get $environment XDG_DATA_HOME] icons]
    } elseif {[dict exists $environment HOME] && [file pathtype [dict get $environment HOME]] eq "absolute"} {
        lappend roots [file join [dict get $environment HOME] .local share icons]
    }
    if {[dict exists $environment HOME] && [file pathtype [dict get $environment HOME]] eq "absolute"} {
        lappend roots [file join [dict get $environment HOME] .icons]
    }
    set data {/usr/local/share:/usr/share}
    if {[dict exists $environment XDG_DATA_DIRS] && [dict get $environment XDG_DATA_DIRS] ne {}} {set data [dict get $environment XDG_DATA_DIRS]}
    foreach dir [lrange [split $data :] 0 11] {
        if {[file pathtype $dir] eq "absolute"} {lappend roots [file join $dir icons]}
    }
    set result {}
    foreach root $roots {if {$root ni $result} {lappend result $root}}
    return $result
}
proc ::bkappearance::iconIndex {path} {
    if {![file isfile $path] || [file size $path] > 65536} {return {}}
    set ch [open $path rb]
    try {set data [read $ch 65537]} finally {close $ch}
    if {[string length $data] > 65536} {return {}}
    set result {};set section {}
    foreach line [split $data \n] {
        set line [string trim $line]
        if {[regexp {^\[([^\]]+)\]$} $line -> section]} {continue}
        if {$section eq {} || ![regexp {^([A-Za-z]+)=(.*)$} $line -> key value]} {continue}
        if {$key in {Directories ScaledDirectories Inherits Size Scale}} {dict set result $section $key [string trim $value]}
    }
    if {![dict exists $result {Icon Theme} Directories]} {return {}}
    return $result
}
proc ::bkappearance::iconDirectory {dir} {
    if {[string length $dir] > 128 || ![regexp {^[A-Za-z0-9_+.-]+(/[A-Za-z0-9_+.-]+)*$} $dir]} {return 0}
    foreach part [split $dir /] {if {$part in {. ..}} {return 0}}
    return 1
}
proc ::bkappearance::iconPngSize {path pixels} {
    # Validate ordinary dimensions before Tk decoding; exact bounded raster.
    if {![file isfile $path] || [file size $path] > 262144} {return 0}
    set ch [open $path rb]
    try {set header [read $ch 24]} finally {close $ch}
    binary scan $header H* hex
    if {[string length $hex] != 48 || [string range $hex 0 31] ne "89504e470d0a1a0a0000000d49484452"} {return 0}
    scan [string range $hex 32 39] %x width
    scan [string range $hex 40 47] %x height
    expr {$width == $pixels && $height == $pixels}
}
proc ::bkappearance::systemIconPath {theme icon pixels roots} {
    if {[::nativeui::cursor::validTheme $theme 0] eq {} || $icon ni {go-previous go-next window-close} || $pixels ni {16 32 48 64}} {return {}}
    set queue [list $theme];set visited {};set known 0
    while {[llength $visited] < 8} {
        if {![llength $queue]} {
            if {!$known || "hicolor" in $visited} {break}
            set queue {hicolor}
        }
        set current [lindex $queue 0];set queue [lrange $queue 1 end]
        if {$current in $visited || [::nativeui::cursor::validTheme $current 0] eq {}} {continue}
        lappend visited $current
        # First valid index in user/system precedence describes this theme.
        set index {}
        foreach root $roots {
            if {![catch {iconIndex [file join $root $current index.theme]} value] && $value ne {}} {set index $value;break}
        }
        if {$index eq {}} {continue}
        set known 1
        set dirs [split [dict get $index {Icon Theme} Directories] ,]
        if {[dict exists $index {Icon Theme} ScaledDirectories]} {lappend dirs {*}[split [dict get $index {Icon Theme} ScaledDirectories] ,]}
        foreach dir [lrange $dirs 0 255] {
            set dir [string trim $dir]
            if {![iconDirectory $dir] || ![dict exists $index $dir Size]} {continue}
            set size [dict get $index $dir Size];set scale 1
            if {[dict exists $index $dir Scale]} {set scale [dict get $index $dir Scale]}
            if {![regexp {^[1-9][0-9]{0,2}$} $size] || ![regexp {^[1-4]$} $scale] || $size*$scale != $pixels} {continue}
            foreach root $roots {
                set path [file join $root $current $dir $icon.png]
                if {![catch {iconPngSize $path $pixels} valid] && $valid} {return $path}
            }
        }
        if {[dict exists $index {Icon Theme} Inherits]} {
            foreach inherited [lrange [split [dict get $index {Icon Theme} Inherits] ,] 0 7] {lappend queue [string trim $inherited]}
        }
    }
    return {}
}
proc ::bkappearance::systemControlImage {file name} {
    set theme [iconTheme]
    if {[legacy] || $theme eq {} || [tk windowingsystem] ne "x11"} {return {}}
    set role [dict create previous.gif go-previous next.gif go-next close.png window-close]
    set tail [file tail $file]
    if {![dict exists $role $tail]} {return {}}
    set pixels [expr {16 * [::nativeui::appearance::icon_extent 1 [tk scaling]]}]
    set path [systemIconPath $theme [dict get $role $tail] $pixels [iconRoots [array get ::env]]]
    if {$path eq {}} {return {}}
    # Successful decoding is the final capability check; caller falls
    # back to the original bundled image if this raises an error.
    if {$name eq {}} {return [image create photo -file $path]}
    return [image create photo $name -file $path]
}
# Tk photo pixels do not follow typographic scaling automatically. Scale
# only specifically identified small bundled navigation/close controls,
# never logos, semantic history graphics or caller-supplied content images.
proc ::bkappearance::controlImage {file {name {}}} {
    if {![catch {systemControlImage $file $name} system] && $system ne {}} {return $system}
    if {$name eq {}} {
        set photo [image create photo -file $file]
    } else {
        set photo [image create photo $name -file $file]
    }
    if {[legacy] || !($::bkappearance::nativeFont || $::bkappearance::xcursorBridge || [ttk::style theme use] eq "bkAdaptive")} {return $photo}
    if {[catch {tk scaling} factor]} {return $photo}
    set zoom [::nativeui::appearance::icon_extent 1 $factor]
    if {$zoom <= 1 || [image width $photo] > 64 || [image height $photo] > 64} {return $photo}
    # Integer enlargement preserves the original pixels and transparency;
    # no external scaler or system setting change. Keep the image name.
    if {[catch {image create photo} original]} {return $photo}
    try {
        if {[catch {$original copy $photo}]} {return $photo}
        try {
            $photo copy $original -zoom $zoom $zoom
        } on error {message options} {
            catch {
                $photo configure -width [image width $original] -height [image height $original]
                $photo blank
                $photo copy $original
            }
        }
    } finally {image delete $original}
    return $photo
}
# Adapt classic menus only when their complete color tuple is owned.
# Explicit resource, constructor or entry colors keep the legacy surface.
proc ::bkappearance::menuColors {} {
    return {-background -foreground -activebackground -activeforeground -disabledforeground -selectcolor}
}
proc ::bkappearance::menuSnapshot {w} {
    set snapshot {}
    foreach opt [menuColors] {dict set snapshot $opt [$w cget $opt]}
    return $snapshot
}
proc ::bkappearance::explicitMenuSetOptions {args} {
    set found {}
    foreach {opt value} $args {
        if {$opt eq "-bg"} {set opt -background}
        if {$opt eq "-fg"} {set opt -foreground}
        foreach color [menuColors] {
            if {$opt ne {} && [string first $opt $color] == 0} {lappend found $color}
        }
    }
    return $found
}
proc ::bkappearance::explicitMenuColors {args} {
    expr {[llength [explicitMenuSetOptions {*}$args]] != 0}
}
proc ::bkappearance::menuEntriesDefault {w} {
    set end [$w index end]
    if {$end eq "none"} {return 1}
    for {set i 0} {$i <= $end} {incr i} {
        if {[$w type $i] in {separator tearoff}} {continue}
        foreach opt {-background -foreground -activebackground -activeforeground -selectcolor} {
            if {![catch {$w entrycget $i $opt} value] && $value ne {}} {return 0}
        }
    }
    return 1
}
proc ::bkappearance::menuHasResource {w} {
    variable classicOptionBackground
    foreach opt [menuColors] {
        set config [$w configure $opt]
        set resource [option get $w [lindex $config 1] [lindex $config 2]]
        if {$resource eq {}} {continue}
        # bk_initTheme supplies its own classic *background resource. All
        # other resource colors remain explicit, including UI overrides.
        if {$opt eq "-background" && $classicOptionBackground ne {} && $resource eq $classicOptionBackground} {continue}
        return 1
    }
    return 0
}
proc ::bkappearance::menuPalette {} {
    variable chromePalette
    variable chromeRoles
    lassign $chromePalette surface frame hover fg accent
    set disabled [expr {$fg eq "#eeeeee" ? "#bdbdbd" : "#555555"}]
    if {$chromeRoles ne {}} {set disabled [dict get $chromeRoles disabled]}
    # A single check/radio indicator color must work on normal and active
    # surfaces. Use the paired hover tone rather than a conflicting accent.
    return [dict create -background $frame -foreground $fg -activebackground $hover \
        -activeforeground $fg -disabledforeground $disabled -selectcolor $fg]
}
proc ::bkappearance::menuConfigure {w options} {
    variable menuApplying
    dict set menuApplying $w 1
    try {$w configure {*}$options} finally {dict unset menuApplying $w}
}
proc ::bkappearance::forgetMenu {w} {
    variable pendingMenus
    variable ownedMenus
    if {[dict exists $pendingMenus $w]} {
        after cancel [lindex [dict get $pendingMenus $w] 0]
        dict unset pendingMenus $w
    }
    if {[dict exists $ownedMenus $w]} {
        catch {trace remove execution $w leave ::bkappearance::menuChanged}
        dict unset ownedMenus $w
    }
}
proc ::bkappearance::relinquishMenu {w current {explicit {}}} {
    variable ownedMenus
    lassign [dict get $ownedMenus $w] original applied
    # Restore only values still owned; never overwrite explicit new ones.
    set restore {}
    dict for {opt before} $original {
        if {$opt ni $explicit && [dict get $current $opt] eq [dict get $applied $opt]} {dict set restore $opt $before}
    }
    forgetMenu $w
    if {$restore ne {}} {menuConfigure $w $restore}
}
proc ::bkappearance::menuChanged {command code result op} {
    variable menuApplying
    variable ownedMenus
    if {$code != 0} {return}
    set w [lindex $command 0]
    if {[dict exists $menuApplying $w] || ![dict exists $ownedMenus $w]} {return}
    set sub [lindex $command 1]
    set modifying 0
    foreach kind {add insert configure entryconfigure} {
        if {$sub ne {} && [string first $sub $kind] == 0} {set modifying 1}
    }
    if {!$modifying} {return}
    catch {
        set current [menuSnapshot $w]
        set explicit {}
        set args [lrange $command 2 end]
        if {[string first $sub configure] == 0 && [llength $args] > 0 && [llength $args] % 2 == 0} {
            set explicit [explicitMenuSetOptions {*}$args]
        }
        if {$explicit ne {} || $current ne [lindex [dict get $ownedMenus $w] 1] || ![menuEntriesDefault $w]} {relinquishMenu $w $current $explicit}
    }
}
proc ::bkappearance::adoptMenu {w} {
    variable pendingMenus
    variable ownedMenus
    if {![dict exists $pendingMenus $w]} {return}
    lassign [dict get $pendingMenus $w] timer original
    dict unset pendingMenus $w
    # Optional decoration must not throw from an idle callback, even if a
    # menu was destroyed/replaced or the toolkit rejects a color option.
    if {[catch {
        if {![winfo exists $w] || [menuSnapshot $w] ne $original || [menuHasResource $w] || ![menuEntriesDefault $w]} {return}
        set desired [menuPalette]
        if {[catch {menuConfigure $w $desired}]} {catch {menuConfigure $w $original};return}
        dict set ownedMenus $w [list $original [menuSnapshot $w]]
        if {[catch {trace add execution $w leave ::bkappearance::menuChanged}]} {
            forgetMenu $w
            catch {menuConfigure $w $original}
        }
    }]} {return}
}
proc ::bkappearance::menuCreated {command code result op} {
    variable pendingMenus
    variable chromeActive
    if {$code != 0 || !$chromeActive} {return}
    catch {
        forgetMenu $result
        if {[explicitMenuColors {*}[lrange $command 2 end]] || [menuHasResource $result]} {return}
        set original [menuSnapshot $result]
        set timer [after idle [list ::bkappearance::adoptMenu $result]]
        dict set pendingMenus $result [list $timer $original]
    }
}
proc ::bkappearance::refreshMenus {} {
    variable ownedMenus
    dict for {w pair} $ownedMenus {
        if {![winfo exists $w]} {forgetMenu $w;continue}
        lassign $pair original applied
        catch {
            set current [menuSnapshot $w]
            if {$current ne $applied || ![menuEntriesDefault $w]} {
                relinquishMenu $w $current
            } else {
                menuConfigure $w [menuPalette]
                dict set ownedMenus $w [list $original [menuSnapshot $w]]
            }
        }
    }
}
proc ::bkappearance::chromeDestroyed {w} {
    variable pendingMenus
    variable ownedMenus
    variable chromeStarted
    variable chromeActive
    if {$w ne "."} {forgetMenu $w;return}
    foreach pending [dict keys $pendingMenus] {forgetMenu $pending}
    foreach owned [dict keys $ownedMenus] {forgetMenu $owned}
    catch {trace remove execution ::menu leave ::bkappearance::menuCreated}
    set chromeStarted 0
    set chromeActive 0
}
proc ::bkappearance::stopClassicChrome {} {
    variable chromeActive
    variable pendingMenus
    variable ownedMenus
    set chromeActive 0
    foreach w [dict keys $pendingMenus] {forgetMenu $w}
    foreach w [dict keys $ownedMenus] {
        if {[winfo exists $w]} {catch {relinquishMenu $w [menuSnapshot $w]}}
        forgetMenu $w
    }
}
proc ::bkappearance::classicChrome {profile} {
    variable chromeStarted
    variable chromeActive
    variable chromePalette
    variable chromeRoles
    set chromeActive 1
    set chromePalette [dict get $profile palette]
    set chromeRoles {}
    if {[dict exists $profile nativeRoles]} {set chromeRoles [dict get $profile nativeRoles]}
    if {!$chromeStarted && [llength [info commands ::menu]]} {
        trace add execution ::menu leave ::bkappearance::menuCreated
        bind all <Destroy> +[list ::bkappearance::chromeDestroyed %W]
        set chromeStarted 1
    }
    refreshMenus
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
    variable fallbackTheme
    # Font-only changes need not rebuild the Ttk theme or owned menus.
    if {![dict exists $activeProfile palette] || [dict get $profile palette] ne [dict get $activeProfile palette] ||
        [dict filter $profile key nativeRoles] ne [dict filter $activeProfile key nativeRoles] ||
        ![dict exists $activeProfile verifiedColor] || [dict get $profile verifiedColor] != [dict get $activeProfile verifiedColor]} {
        if {[applyTheme $profile]} {
            classicChrome $profile
        } elseif {![hasColor] && [ttk::style theme use] eq "bkAdaptive" && $fallbackTheme in [ttk::style theme names]} {
            stopClassicChrome
            ttk::style theme use $fallbackTheme
        }
    }
    liveFonts [dict get $profile fontSpec]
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
    variable fallbackTheme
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
    set fallbackTheme $current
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
    if {$color || $nativeFont} {captureTkFonts $font}
    if {$color} {classicChrome $profile}
    if {[initXcursor]} {
        set nativeCursor 1
    } elseif {$color || $nativeFont} {
        set nativeCursor 1
        cursorInit
    }
    # Missing/failed probes leave the exact legacy fallback with no polling.
    if {($color || $nativeFont || [iconTheme] ne {}) && [dict size [dict get $plan probes]]} {
        bind all <Destroy> +[list ::bkappearance::destroyed %W]
        ::nativeui::appearance::schedule_monitor ::bkappearance
    }
}
