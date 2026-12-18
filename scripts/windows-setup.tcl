# SPDX-License-Identifier: Apache-2.0
# Native Tk front end for the existing verified PowerShell installer.
# This script is launched by setup.exe using the private Wish, never PATH.
namespace eval ::bksetup {
    variable root [file normalize [file join [file dirname [info script]] ..]]
    variable destination ""
    variable pwsh ""
    variable status "Ready"
    variable busy 0
    variable testing 0
    variable lastCode 0
    variable lastOutput ""
}

proc ::bksetup::envValue {name} {
    foreach key [array names ::env] {
        if {[string equal -nocase $key $name]} {return $::env($key)}
    }
    return ""
}

proc ::bksetup::defaultPwsh {} {
    # Under WOW64 ProgramFiles denotes x86; the transaction needs host-native
    # PowerShell even when the package is i686.
    foreach name {ProgramW6432 ProgramFiles} {
        set prefix [envValue $name]
        if {$prefix ne ""} {
            set candidate [file join $prefix PowerShell 7 pwsh.exe]
            if {[file isfile $candidate]} {return [file normalize $candidate]}
        }
    }
    return ""
}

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

proc ::bksetup::choosePwsh {} {
    variable pwsh
    set exe [tk_getOpenFile -title "Select native PowerShell 7 (pwsh.exe)" \
        -filetypes {{{Executables} {.exe}} {{All files} *}}]
    if {$exe ne ""} {set pwsh [file normalize $exe]}
}

proc ::bksetup::controls {enabled} {
    set state [expr {$enabled ? "!disabled" : "disabled"}]
    foreach control {.paths.target .paths.parent .paths.pwsh .paths.pick
                     .actions.install .actions.update .actions.uninstall .actions.close} {
        $control state $state
    }
}

proc ::bksetup::closeWindow {} {
    variable busy
    if {!$busy} {exit 0}
}

proc ::bksetup::operation {action} {
    variable root
    variable destination
    variable pwsh
    variable status
    variable busy
    variable testing
    variable lastCode
    variable lastOutput
    if {$busy} {return}
    set lastCode 1
    set lastOutput ""
    if {$pwsh eq "" || ![file isfile $pwsh] ||
        ![string equal -nocase [file tail $pwsh] pwsh.exe]} {
        set status "Select native PowerShell 7 (pwsh.exe)."
        set lastOutput $status
        log $status
        return
    }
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
        # File arguments, not a constructed PowerShell command or cmd.exe.
        # Bypass is process-scoped for this trusted extracted archive only;
        # machine/group policy still takes precedence.
        set args [list [file normalize $pwsh] -NoLogo -NoProfile -NonInteractive \
            -ExecutionPolicy Bypass -File [file join $root install.ps1] \
            -Action $action -Destination $target]
        # Wish is a GUI subsystem executable. Capture the child output in an
        # explicit file rather than relying on inherited console handles.
        set outputChannel [file tempfile outputPath]
        try {
            set lastCode [catch {exec -- {*}$args >@$outputChannel 2>@1} diagnostic]
            seek $outputChannel 0
            set lastOutput [read $outputChannel]
            if {$lastCode && $diagnostic ne ""} {
                append lastOutput "\n" $diagnostic
            }
        } finally {
            ::close $outputChannel
            file delete -- $outputPath
        }
        if {!$lastCode &&
            [string first "BK_WINDOWS_INSTALL_OK action=$action" $lastOutput] < 0} {
            set lastCode 1
            append lastOutput "\nInstaller did not acknowledge the operation."
        }
        log $lastOutput
        if {$lastCode} {
            set status "$action failed. See the details below."
        } else {
            set status "$action completed."
        }
    } finally {
        set busy 0
        controls 1
    }
}

proc ::bksetup::buildWindow {version} {
    variable destination
    variable pwsh
    variable status
    wm title . "BitKeeper Setup"
    wm minsize . 650 420
    wm protocol . WM_DELETE_WINDOW ::bksetup::closeWindow
    ttk::frame .header -padding {18 16 18 6}
    ttk::label .header.title -text "BitKeeper Setup" -font TkHeadingFont
    ttk::label .header.description -text "Install, update or remove BitKeeper for the current Windows user."
    ttk::label .header.runtime -text "Private Tcl/Tk $version - no system Tcl/Tk required."
    pack .header.title .header.description .header.runtime -anchor w -pady 3
    pack .header -fill x
    ttk::separator .sep
    pack .sep -fill x -padx 18 -pady 6
    ttk::frame .paths -padding {18 8}
    ttk::label .paths.targetLabel -text "Installation directory"
    ttk::entry .paths.target -textvariable ::bksetup::destination -width 56
    ttk::button .paths.parent -text "Choose parent..." -command ::bksetup::chooseParent
    ttk::label .paths.pwshLabel -text "PowerShell 7"
    ttk::entry .paths.pwsh -textvariable ::bksetup::pwsh -width 56
    ttk::button .paths.pick -text "Browse..." -command ::bksetup::choosePwsh
    grid .paths.targetLabel -row 0 -column 0 -sticky w -padx {0 12} -pady 5
    grid .paths.target -row 0 -column 1 -sticky ew -pady 5
    grid .paths.parent -row 0 -column 2 -padx {8 0}
    grid .paths.pwshLabel -row 1 -column 0 -sticky w -padx {0 12} -pady 5
    grid .paths.pwsh -row 1 -column 1 -sticky ew -pady 5
    grid .paths.pick -row 1 -column 2 -sticky ew -padx {8 0}
    grid columnconfigure .paths 1 -weight 1
    pack .paths -fill x
    ttk::frame .actions -padding {18 6}
    foreach {id label action} {install Install Install update Update Update uninstall Uninstall Uninstall} {
        ttk::button .actions.$id -text $label -command [list ::bksetup::operation $action]
        pack .actions.$id -side left -padx {0 8}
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
    if {$pwsh eq ""} {
        set status "PowerShell 7 not found. Choose pwsh.exe or install it separately."
        log "The GUI uses private Tcl/Tk. Only installation operations require native PowerShell 7."
    }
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

proc ::bksetup::selfTest {work nativePwsh} {
    variable destination
    variable pwsh
    variable lastCode
    variable lastOutput
    variable testing
    set testing 1
    if {![file isdirectory $work]} {error "Missing diagnostic work directory"}
    set destination [file normalize [file join $work {GUI installed BitKeeper}]]
    if {[file exists $destination]} {error "Diagnostic destination already exists"}
    set pwsh [file normalize $nativePwsh]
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
    variable pwsh
    package require Tk 8.6-
    set version [privateRuntime]
    set local [envValue LOCALAPPDATA]
    if {$local ne ""} {set destination [file join $local BitKeeper]}
    set pwsh [defaultPwsh]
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
            if {[llength $args] != 3} {error "Invalid setup self-test arguments"}
            lassign [lrange $args 1 end] work nativePwsh
            set code [catch {selfTest $work $nativePwsh} message options]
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
