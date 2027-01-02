# SPDX-License-Identifier: Apache-2.0
# Exact production menu/image helpers with inert Tk object models. No GUI
# display or desktop service is required; actual Tk is tested separately.
set root [file dirname [file dirname [file normalize [info script]]]]
set gui [file join $root src gui]
foreach component {nativeui/cursor.tcl nativeui/appearance.tcl bkappearance.tcl} {source [file join $gui $component]}
proc check {condition message} {if {![uplevel 1 [list expr $condition]]} {error $message}}
set ::palette {#242424 #303030 #414141 #eeeeee #3584e4}
set ::legacyColors {-background #eeeeee -foreground black -activebackground #ececec -activeforeground black -disabledforeground #888888 -selectcolor black}
set ::menus {};set ::resources {};set ::entries {};set ::created {};set ::images {};set ::nextImage 0
proc winfo {sub w} {check {$sub eq "exists"} "unexpected winfo"; expr {$w eq "." || [dict exists $::menus $w]}}
proc option {sub w key class} {check {$sub eq "get"} "unexpected option"; if {[dict exists $::resources $w $key]} {return [dict get $::resources $w $key]};return {}}
proc bind {args} {}
proc menu {w args} {
    dict set ::menus $w $::legacyColors
    dict set ::entries $w {}
    foreach {opt val} $args {
        if {$opt eq "-bg"} {set opt -background}
        if {$opt eq "-fg"} {set opt -foreground}
        if {[dict exists $::legacyColors $opt]} {dict set ::menus $w $opt $val}
    }
    interp alias {} $w {} menuWidget $w
    return $w
}
proc menuWidget {w sub args} {
    switch -- $sub {
        cget {return [dict get $::menus $w [lindex $args 0]]}
        configure {
            if {[llength $args] == 1} {
                set opt [lindex $args 0];set resource [string range $opt 1 end]
                return [list $opt $resource $resource [dict get $::legacyColors $opt] [dict get $::menus $w $opt]]
            }
            foreach {opt val} $args {dict set ::menus $w $opt $val}
        }
        index {set n [llength [dict get $::entries $w]];return [expr {$n ? $n-1 : "none"}]}
        type {return command}
        add {dict lappend ::entries $w [lrange $args 1 end]}
        entrycget {
            lassign $args i opt
            set entry [lindex [dict get $::entries $w] $i]
            if {[dict exists $entry $opt]} {return [dict get $entry $opt]};return {}
        }
        default {error "unexpected menu command $sub"}
    }
}
proc destroyMenu {w} {::bkappearance::chromeDestroyed $w;rename $w {};dict unset ::menus $w;dict unset ::entries $w}
set ::bkappearance::classicOptionBackground #eeeeee
::bkappearance::classicChrome [dict create palette $::palette]
menu .default -tearoff 0
.default add command -label Ordinary
menu .explicit -bg #ffeeaa -foreground black
menu .entry
.entry add command -background #ffeeaa -foreground black
# Simulate a user-specific resource that must not be overwritten.
set resource [dict create background #ffeeaa]
dict set ::resources .resource $resource
menu .resource
menu .changed
.changed configure -background #ccddcc
update idletasks
check {[dict get $::menus .default -background] eq "#303030" && [dict get $::menus .default -foreground] eq "#eeeeee" && [dict get $::menus .default -activebackground] eq "#414141"} "default menu dark pair not installed"
check {[dict get $::menus .explicit -background] eq "#ffeeaa" && [dict get $::menus .entry -background] eq "#eeeeee" && [dict get $::menus .resource -background] eq "#eeeeee" && [dict get $::menus .changed -background] eq "#ccddcc"} "explicit creation/entry/resource or late styling altered"
# User chooses same background as current; opt out without touching it.
.default configure -background #303030
check {![dict exists $::bkappearance::ownedMenus .default] && [dict get $::menus .default -background] eq "#303030" && [dict get $::menus .default -foreground] eq "black"} "explicit same-value choice overwritten"
menu .next
.next add command -label More
update idletasks
check {[dict exists $::bkappearance::ownedMenus .next]} "new default menu not owned"
# An explicit entry added after adoption relinquishes menu-level adaptation.
.next add command -foreground black -background white
check {![dict exists $::bkappearance::ownedMenus .next] && [dict get $::menus .next] eq $::legacyColors} "explicit new entry did not retain former menu defaults"
menu .live
.live add command -label Ordinary
update idletasks
::bkappearance::classicChrome [dict create palette {#ffffff #f0f0f0 #e0e0e0 #202020 #3584e4}]
check {[dict get $::menus .live -background] eq "#f0f0f0" && [dict get $::menus .live -foreground] eq "#202020"} "owned menu did not follow live palette"
check {[dict get $::menus .default -background] eq "#303030"} "user menu was recolored"
# Losing the complete system role capability releases only owned menu
# colors, cancels adoption, and leaves user changes untouched.
menu .beforeFallback
::bkappearance::stopClassicChrome
update idletasks
check {[dict get $::menus .live] eq $::legacyColors && [dict get $::menus .beforeFallback] eq $::legacyColors && [dict get $::menus .default -background] eq "#303030" && $::bkappearance::ownedMenus eq {}} "return to original chrome altered explicit menu or retained owned style"
menu .fallback
update idletasks
check {![dict exists $::bkappearance::ownedMenus .fallback]} "legacy fallback still adopted new menu"
::bkappearance::classicChrome [dict create palette $::palette]
menu .pending
set pending [lindex [dict get $::bkappearance::pendingMenus .pending] 0]
destroyMenu .pending
check {$pending ni [after info]} "destroyed menu left idle timer"
foreach w {.default .explicit .entry .resource .changed .next .live .beforeFallback .fallback} {destroyMenu $w}
::bkappearance::chromeDestroyed .
check {[trace info execution ::menu] eq {} && $::bkappearance::ownedMenus eq {} && $::bkappearance::pendingMenus eq {}} "root cleanup left menu trace/timer"
# Model image copying and actual bounded Tk scaling arithmetic. Explicit
# legacy and unsupported desktop never change bundled image dimensions.
namespace eval ttk {}
proc ttk::style {sub args} {return $::theme}
proc tk {sub} {check {$sub eq "scaling"} "unexpected tk scaling";return $::scaling}
proc image {sub args} {
    switch -- $sub {
        create {
            set id [lindex $args 1]
            if {$id eq {} || [string index $id 0] eq "-"} {set id "photo[incr ::nextImage]"}
            set size [expr {[lsearch -exact $args -file] >= 0 ? 16 : 0}]
            dict set ::images $id [list $size $size]
            interp alias {} $id {} photoWidget $id
            return $id
        }
        width {return [lindex [dict get $::images [lindex $args 0]] 0]}
        height {return [lindex [dict get $::images [lindex $args 0]] 1]}
        delete {set id [lindex $args 0];rename $id {};dict unset ::images $id}
    }
}
proc photoWidget {id sub args} {
    check {$sub eq "copy"} "unexpected photo command"
    lassign [dict get $::images [lindex $args 0]] w h
    set zoom [expr {[llength $args] == 4 ? [lindex $args 2] : 1}]
    dict set ::images $id [list [expr {$w*$zoom}] [expr {$h*$zoom}]]
}
set ::bkappearance::nativeFont 1
set ::theme default
foreach {scaling expected} {1.333333 16 2.0 32 2.666667 32 4.0 48 10.0 64 invalid 16} {
    set ::scaling $scaling
    set id [::bkappearance::controlImage previous.gif]
    check {[image width $id] == $expected && [dict size $::images] == 1} "DPI icon size or temporary image leak for $scaling"
    image delete $id
}
set ::scaling 2.666667
set ::env(BK_GUI_THEME) legacy
set id [::bkappearance::controlImage close.png iconClose]
check {$id eq "iconClose" && [image width $id] == 16} "legacy DPI icon changed"
image delete $id
unset ::env(BK_GUI_THEME)
set ::bkappearance::nativeFont 0
set ::bkappearance::xcursorBridge 0
set id [::bkappearance::controlImage next.gif]
check {[image width $id] == 16} "unknown desktop DPI fallback changed"
image delete $id
puts "PASS: default classic menu contrast and ownership, explicit styles, callback cleanup, bounded bundled DPI icons"
