# SPDX-License-Identifier: Apache-2.0
# Qualification-only guard: a modal dialog needs a real visible toplevel.
# Successful checks are silent: historical GUI fixtures assert empty logs.
namespace eval ::bkDialogGuard {
    variable strict 1
    variable checks 0
}
proc ::bkDialogGuard::violation {detail} {
    variable strict
    if {$strict} {
        puts stderr "BK_GUI_HIDDEN_DIALOG_PARENT: $detail"
        exit 97
    }
    error "BK_GUI_HIDDEN_DIALOG_PARENT: $detail"
}
proc ::bkDialogGuard::checkParent {parent kind} {
    variable checks
    if {![winfo exists $parent]} {
        violation "$kind requested nonexistent parent $parent"
    }
    set top [winfo toplevel $parent]
    if {![winfo viewable $top]} {
        violation "$kind requested hidden toplevel $top"
    }
    incr checks
}
proc ::bkDialogGuard::onModal {command op} {
    set kind [namespace tail [lindex $command 0]]
    set parent .
    if {$kind eq "tk_dialog"} {
        set path [lindex $command 1]
        if {[string last . $path] > 0} {
            set parent [string range $path 0 [expr {[string last . $path]-1}]]
        }
    } else {
        # Tk's optional -parent argument can follow arbitrary text values.
        for {set i 1} {$i+1 < [llength $command]} {incr i 2} {
            if {[lindex $command $i] eq "-parent"} {
                set parent [lindex $command [expr {$i+1}]]
                break
            }
        }
    }
    checkParent $parent $kind
}
proc ::bkDialogGuard::onMap {window} {
    # Setting a transient relation before mapping is legitimate. Reject
    # the actual mapped transient if its parent is still hidden.
    if {![winfo exists $window] || [winfo toplevel $window] ne $window ||
        ![winfo viewable $window]} {return}
    set parent [wm transient $window]
    if {$parent ne ""} {checkParent $parent "transient $window"}
}
proc ::bkDialogGuard::install {} {
    foreach cmd {tk_messageBox tk_dialog tk_getOpenFile tk_getSaveFile tk_chooseDirectory tk_chooseColor} {
        if {![llength [info commands ::$cmd]]} {auto_load ::$cmd}
        if {![llength [info commands ::$cmd]]} {error "Missing Tk dialog command $cmd"}
        trace add execution ::$cmd enter ::bkDialogGuard::onModal
    }
    bind all <Map> {+::bkDialogGuard::onMap %W}
}
