# SPDX-License-Identifier: Apache-2.0
# Native Tk front end for the shared Tcl installer.
# This script is launched by setup.exe using the private Wish, never PATH.
namespace eval ::bksetup {
    variable root [file normalize [file join [file dirname [info script]] ..]]
    variable destination ""
    variable status "Ready"
    variable busy 0
    variable testing 0
    variable options
    array set options {start 1 desktop 0 path 1 explorer 0 apps 1}
    variable lastCode 0
    variable lastOutput ""
}

proc ::bksetup::envValue {name} {
    foreach key [array names ::env] {
        if {[string equal -nocase $key $name]} {return $::env($key)}
    }
    return ""
}

source [file join $::bksetup::root install.tcl]

proc ::bksetup::inside {base path} {
    set base [string tolower [file normalize $base]]
    set path [string tolower [file normalize $path]]
    return [expr {$base eq $path ||
                  [string first "[string trimright $base /]/" $path] == 0}]
}

# Read the staged release marker without requiring Tk or opening a window.
proc ::bksetup::readRuntimeVersion {} {
    variable root
    set f [open [file join $root runtime version.txt] r]
    try {
        return [string trim [read $f]]
    } finally {
        ::close $f
    }
}

proc ::bksetup::privateRuntime {} {
    variable root
    set expected [file normalize [file join $root runtime bin wish.exe]]
    if {![string equal -nocase $expected [file normalize [info nameofexecutable]]]} {
        error "Use setup.exe from the extracted GUI archive."
    }
    set version [readRuntimeVersion]
    if {[info patchlevel] ne $version || $::tk_patchLevel ne $version} {
        error "The bundled Tcl/Tk versions do not match the archive."
    }
    foreach lib [list [info library] $::tk_library] {
        # The Tcl 9 core scripts may be in the executable's private ZipFS.
        if {![string match -nocase *zipfs:* $lib] &&
            ![inside [file join $root runtime] $lib]} {
            error "Tcl/Tk loaded a script library outside the private runtime: $lib"
        }
    }
    return $version
}

proc ::bksetup::log {message} {
    .log configure -state normal
    .log insert end "$message\n"
    .log see end
    .log configure -state disabled
}

proc ::bksetup::chooseParent {} {
    variable destination
    set parent [tk_chooseDirectory -title "Choose installation parent directory"]
    if {$parent ne ""} {set destination [file join $parent BitKeeper]}
}

proc ::bksetup::controls {enabled} {
    set state [expr {$enabled ? "!disabled" : "disabled"}]
    foreach control {.paths.target .paths.parent
                     .actions.install .actions.update .actions.uninstall .actions.close .actions.portable
                     .features.start .features.desktop .features.path .features.explorer .features.apps} {
        $control state $state
    }
}

proc ::bksetup::closeWindow {} {
    variable busy
    if {!$busy} {exit 0}
}

proc ::bksetup::portable {} {
    variable root
    if {[catch {exec -- [file join $root setup.exe] --portable} msg]} {
        log "Cannot open the portable terminal. Check write access beside the archive. $msg"
    } else {
        log "Portable terminal opened. Run bk help or bk helptool. Data: $root.data"
    }
}

proc ::bksetup::operation {action} {
    variable root
    variable destination
    variable status
    variable busy
    variable testing
    variable lastCode
    variable lastOutput
    if {$busy} {return}
    set lastCode 1
    set lastOutput ""
    if {$destination eq "" || [catch {file normalize $destination} target]} {
        set status "Enter an installation directory."
        set lastOutput $status
        log $status
        return
    }
    if {[inside $target $root] || [inside $root $target]} {
        set status "Use a separate extracted archive outside the installation."
        set lastOutput $status
        log $status
        return
    }
    if {$action eq "Uninstall" && !$testing &&
        [tk_messageBox -type yesno -icon warning -title "Remove BitKeeper" \
            -message "Remove the managed installation at:\n$target\n\nRepositories outside it will not be changed."] ne "yes"} {
        set status "Removal cancelled."
        return
    }
    set busy 1
    controls 0
    set status "$action in progress. Please wait..."
    log "$action: $target"
    update idletasks
    try {
        variable options
        set features {}
        if {$action eq "Install"} {
            foreach key {start desktop path explorer apps} {
                if {$options($key)} {lappend features $key}
            }
        }
        set lastCode [catch {::bkinstall::applyPackage $action $destination $features} lastOutput]
        log $lastOutput
        if {$lastCode} {
            set status "$action failed. See the details below."
        } else {
            set status "$action completed."
            # Report the installed CLI's actual choice. The transaction has
            # committed, so a diagnostic error must not trigger a retry.
            if {$action ne "Uninstall" && [file isfile [file join $target bk.exe]]} {
                if {[catch {exec -- [file join $target bk.exe] tclsh \
                    [file join $target installer runtime-probe.tcl] --report} report]} {
                    log "Could not verify the installed runtime: $report"
                } else {
                    log $report
                }
            }
        }
    } finally {
        set busy 0
        controls 1
    }
}

proc ::bksetup::buildWindow {version} {
    variable destination
    variable status
    wm title . "BitKeeper Setup"
    wm minsize . 650 420
    wm protocol . WM_DELETE_WINDOW ::bksetup::closeWindow
    ttk::frame .header -padding {18 16 18 6}
    ttk::label .header.title -text "BitKeeper Setup" -font TkHeadingFont
    ttk::label .header.description -text "Install, update or remove BitKeeper for the current Windows user."
    ttk::label .header.runtime -text "Installed tools prefer compatible system Tcl/Tk 8.6+. Setup and fallback use Tcl/Tk $version."
    pack .header.title .header.description .header.runtime -anchor w -pady 3
    pack .header -fill x
    ttk::separator .sep
    pack .sep -fill x -padx 18 -pady 6
    ttk::frame .paths -padding {18 8}
    ttk::label .paths.targetLabel -text "Installation directory"
    ttk::entry .paths.target -textvariable ::bksetup::destination -width 56
    ttk::button .paths.parent -text "Choose parent..." -command ::bksetup::chooseParent
    grid .paths.targetLabel -row 0 -column 0 -sticky w -padx {0 12} -pady 5
    grid .paths.target -row 0 -column 1 -sticky ew -pady 5
    grid .paths.parent -row 0 -column 2 -padx {8 0}
    grid columnconfigure .paths 1 -weight 1
    pack .paths -fill x
    ttk::labelframe .features -text "New installation only · current user" -padding 8
    set i 0
    foreach {id label} {start {Start menu} desktop {Desktop shortcut} path {Add to user PATH}
                        explorer {Explorer folder menu} apps {Register in Installed apps}} {
        ttk::checkbutton .features.$id -text $label -variable ::bksetup::options($id)
        grid .features.$id -row [expr {$i / 3}] -column [expr {$i % 3}] -sticky w -padx 8 -pady 2
        incr i
    }
    pack .features -fill x -padx 18 -pady 6
    ttk::frame .actions -padding {18 6}
    foreach {id label action} {install Install Install update Update Update uninstall Uninstall Uninstall} {
        ttk::button .actions.$id -text $label -command [list ::bksetup::operation $action]
        pack .actions.$id -side left -padx {0 8}
    }
    ttk::button .actions.portable -text "Portable terminal" -command ::bksetup::portable
    # A self-extracting installer deletes its runtime when the UI exits.
    if {[envValue BK_SETUP_TEMPORARY] ne "1"} {
        pack .actions.portable -side left -padx 8
    }
    ttk::button .actions.close -text Close -command ::bksetup::closeWindow
    pack .actions.close -side right
    pack .actions -fill x
    ttk::label .status -textvariable ::bksetup::status -padding {18 8}
    pack .status -fill x
    text .log -height 9 -width 80 -wrap word -state disabled -font TkFixedFont \
        -yscrollcommand {.scroll set}
    ttk::scrollbar .scroll -orient vertical -command {.log yview}
    pack .scroll -side right -fill y -padx {0 18} -pady {0 16}
    pack .log -side left -fill both -expand 1 -padx {18 0} -pady {0 16}
}

proc ::bksetup::assertIsolated {} {
    foreach name {TCL_LIBRARY TK_LIBRARY TCLLIBPATH TCL_PACKAGE_PATH BK_TCLSH BK_WISH} {
        if {[info exists ::env($name)]} {error "Inherited interpreter override: $name"}
    }
    if {[llength [split $::env(PATH) {;}]] != 2} {
        error "Expected isolated Windows-only PATH."
    }
    foreach dir [split $::env(PATH) {;}] {
        if {![inside [envValue SystemRoot] $dir]} {error "Non-system PATH directory: $dir"}
    }
    update
    if {![winfo viewable .] || ![winfo exists .actions.install]} {
        error "The real setup window did not appear."
    }
}

proc ::bksetup::selfTest {work} {
    variable destination
    variable lastCode
    variable lastOutput
    variable testing
    set testing 1
    # Shell writes are tested separately against disposable keys and folders.
    variable options
    foreach key [array names options] {set options($key) 0}
    if {([winfo manager .actions.portable] eq "pack") != ([envValue BK_SETUP_TEMPORARY] ne "1")} {
        error "Unexpected portable action visibility"
    }
    if {![file isdirectory $work]} {error "Missing diagnostic work directory"}
    set destination [file normalize [file join $work {GUI installed BitKeeper}]]
    if {[file exists $destination]} {error "Diagnostic destination already exists"}
    assertIsolated
    .actions.install invoke
    if {$lastCode || ![file isfile [file join $destination bk.exe]]} {
        error "GUI install failed: $lastOutput"
    }
    .actions.install invoke
    if {!$lastCode || ![file isfile [file join $destination bk.exe]]} {
        error "GUI accepted duplicate install or lost its files: $lastOutput"
    }
    .actions.update invoke
    if {$lastCode || ![file isfile [file join $destination .bk-installed.json]]} {
        error "GUI update failed: $lastOutput"
    }
    .actions.uninstall invoke
    if {$lastCode || [file exists $destination]} {
        error "GUI uninstall failed: $lastOutput"
    }
}

proc ::bksetup::report {path message} {
    set f [open $path {WRONLY CREAT EXCL}]
    try {puts $f $message} finally {::close $f}
}

proc ::bksetup::main {args} {
    variable destination
    package require Tk 8.6-
    set version [privateRuntime]
    if {[lindex $args 0] in {--remove --finish-remove}} {
        wm withdraw .
        variable root
        if {[catch {
            if {[lindex $args 0] eq "--remove"} {
                # Move execution outside the tree before attempting to rename it.
                set pkg [::bkinstall::verify $root 1]
                set ch [file tempfile tmp]
                ::close $ch
                file delete -- $tmp
                set tmp "$tmp.bk-maintenance"
                if {[file exists $tmp] || [inside $root $tmp]} {error "Invalid maintenance directory"}
                file mkdir $tmp
                foreach dir [dict get $pkg dirs] {file mkdir [file join $tmp $dir]}
                foreach name [dict get $pkg files] {
                    file copy [file join $root $name] [file join $tmp $name]
                }
                if {[dict get [::bkinstall::verify $tmp 0] digest] ne [dict get $pkg digest]} {
                    error "Invalid temporary maintenance copy"
                }
                exec -- [file join $tmp setup.exe] --finish-remove $root &
            } else {
                set target [lindex $args 1]
                if {[tk_messageBox -type yesno -default no -icon warning -title "Remove BitKeeper" \
                    -message "Remove this managed installation and its Windows integration?\n$target"] eq "yes"} {
                    set result [::bkinstall::applyPackage Uninstall $target]
                    tk_messageBox -title "BitKeeper" -message "Removal complete.\n$result"
                }
            }
        } why]} {
            tk_messageBox -icon error -title "BitKeeper" -message $why
            exit 1
        }
        exit 0
    }
    set local [envValue LOCALAPPDATA]
    if {$local ne ""} {set destination [file join $local BitKeeper]}
    buildWindow $version
    if {[llength $args] == 0} {return}
    switch -- [lindex $args 0] {
        --smoke {
            if {[llength $args] != 2} {error "Invalid setup smoke arguments"}
            set report [lindex $args 1]
            set code [catch {assertIsolated} message]
            report $report [expr {$code ? $message : "BK_SETUP_PRIVATE_GUI_OK $version"}]
            exit $code
        }
        --self-test {
            if {[llength $args] != 2} {error "Invalid setup self-test arguments"}
            set work [lindex $args 1]
            set code [catch {selfTest $work} message options]
            if {$code} {set message [dict get $options -errorinfo]}
            report [file join $work result.txt] [expr {$code ? $message : "BK_SETUP_GUI_LIFECYCLE_OK"}]
            exit $code
        }
        default {error "Unknown setup argument"}
    }
}

# Sourcing from tclsh for pure Tcl tests does not open or modify anything.
if {[file normalize $argv0] eq [file normalize [info script]]} {
    if {[catch {::bksetup::main {*}$argv} message options]} {
        if {[llength $argv] == 0 && [llength [info commands tk_messageBox]]} {
            tk_messageBox -icon error -title "BitKeeper Setup" -message $message
        } elseif {[llength $argv] > 1} {
            # Fail without modal dialogs in CI, preserving diagnostic details.
            set path [lindex $argv 1]
            if {[lindex $argv 0] eq "--self-test"} {set path [file join $path result.txt]}
            catch {::bksetup::report $path [dict get $options -errorinfo]}
        }
        exit 1
    }
}
