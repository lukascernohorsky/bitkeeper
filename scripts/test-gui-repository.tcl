# SPDX-License-Identifier: Apache-2.0
# Drive the actual installed GUI scripts using their existing test helpers.
# The separate native window smoke also exercises both public bk commands.
proc bgerror {message} {
    puts stderr "GUI callback failed: $message"
    puts stderr $::errorInfo
    exit 1
}

if {[llength $argv] != 4} {
    puts stderr "usage: test-gui-repository.tcl difftool|difftool-close|citool|citool-error-button|citool-error-close FILE OLD NEW"
    exit 2
}
lassign $argv tool file old new
set earlyTools {difftool revtool csettool fmtool fm3tool}
set smokeTools {helptool setuptool installtool msgtool outputtool bugform supportform revtool csettool}
if {[string match startup-* $tool]} {
    set launch [string range $tool 8 end]
    set bare [string match bare-* $launch]
    if {$bare} {set launch [string range $launch 5 end]}
    if {$launch ni $earlyTools} {error "unknown startup test: $tool"}
    switch -- $launch {
        difftool - revtool - csettool {set argv [expr {$bare ? {} : {-S}}]}
        fmtool {set argv {absent-left absent-right absent-output}}
        fm3tool {set argv {absent-merge}}
    }
} elseif {[string match smoke-* $tool]} {
    set launch [string range $tool 6 end]
    if {$launch ni $smokeTools} {error "unknown startup smoke: $tool"}
    switch -- $launch {
        installtool {set argv [list [file join [pwd] unused-install-destination]]}
        msgtool {set argv {"ordinary startup message"}}
        outputtool {set argv {printf "ordinary startup output"}}
        revtool - csettool {set argv [list $file]}
        default {set argv {}}
    }
} else {
    if {$tool ni {difftool difftool-close difftool-local citool citool-error-button citool-error-close renametool-wait}} { error "unknown GUI repo test: $tool" }
    set launch [expr {[string match difftool-* $tool] ? "difftool" : [string match citool-error-* $tool] ? "citool" : $tool eq "renametool-wait" ? "renametool" : $tool}]
    set argv [expr {$tool eq "difftool-local" ? [list $file local-right.txt] : $launch eq "difftool" ? [list $file] : {}}]
}
set argv0 [file join $env(BK_DATA) gui lib $launch]
set argc [llength $argv]

if {[catch {
    package require Tk 8.6-
    source [file join [file dirname [file normalize [info script]]] .. src t gui-dialog-guard.tcl]
    ::bkDialogGuard::install
    if {[string match smoke-* $tool]} {
        # Startup only, no submit/setup/install actions. For an installer
        # that enters its own event loop, this observer runs from there.
        proc observeStartup {deadline} {
            if {[winfo viewable .]} {
                puts "BK_GUI_STARTUP_VISIBLE_$::launch"
                flush stdout
                exit 0
            }
            if {[clock milliseconds] >= $deadline} {error "Startup did not show a window: $::launch"}
            after 50 [list observeStartup $deadline]
        }
        after 50 [list observeStartup [expr {[clock milliseconds]+5000}]]
    }
    if {$tool eq "renametool-wait"} {
        after 250 {
            if {![winfo viewable .] || $::renameInputDone ||
                [.menu.deleteAll cget -state] ne "disabled" ||
                [.menu.createAll cget -state] ne "disabled"} {
                error "Rename Tool did not wait responsively with mutation controls disabled"
            }
            set closeCommand [wm protocol . WM_DELETE_WINDOW]
            if {$closeCommand eq ""} {error "Rename Tool lacks a close handler"}
            puts "BK_GUI_RENAMETOOL_WAIT_CLOSE_OK"
            flush stdout
            uplevel #0 $closeCommand
            error "Rename Tool close did not exit while stdin remained open"
        }
    }
    source $argv0
    update
    if {[string match smoke-* $tool]} {
        # The scheduled observer needs the normal event loop when source
        # returned before it fired. It exits after visibility or timeout.
        vwait ::startupDone
    }
    if {[string match startup-* $tool]} {
        if {![winfo exists .bkStartupError] || ![winfo viewable .bkStartupError] ||
            [wm state .] ne "withdrawn"} {error "Hidden-root startup error for $launch"}
        if {$old eq "expect-scope-boundary" &&
            ![string match {*across Git checkout*} [.bkStartupError.detail cget -text]]} {
            error "Startup error did not diagnose the checkout boundary: $launch"
        }
        set closeCommand [wm protocol .bkStartupError WM_DELETE_WINDOW]
        if {$closeCommand eq ""} {error "Startup window cannot be closed: $launch"}
        puts "BK_GUI_STARTUP_ERROR_VISIBLE_$launch"
        flush stdout
        uplevel #0 $closeCommand
        error "Startup error did not exit: $launch"
    }
    switch -- $tool {
        difftool - difftool-close - difftool-local {
            if {![winfo viewable .]} { error "Diff Tool window is not visible" }
            test_diffCount 1
            set left [test_getLeftDiffs]
            set right [test_getRightDiffs]
            if {[string first $old $left] < 0 || [string first $new $right] < 0 ||
                [string first $new $left] >= 0 || [string first $old $right] >= 0} {
                error "Diff Tool showed unexpected contents:\nLeft: $left\nRight: $right"
            }
            if {$tool eq "difftool-close"} {
                set closeCommand [wm protocol . WM_DELETE_WINDOW]
                if {$closeCommand eq ""} {error "Diff Tool has no window-manager close handler"}
                puts "BK_GUI_REPO_DIFF_CLOSE_OK"
                flush stdout
                uplevel #0 $closeCommand
                error "Diff Tool window-manager close did not exit"
            }
            if {$tool eq "difftool-local"} {
                puts "BK_GUI_DIFFTOOL_LOCAL_OK"
            } else {
                puts "BK_GUI_REPO_DIFF_OK"
            }
            flush stdout
            .menu.quit invoke
            error "Diff Tool Quit did not exit"
        }
        citool-error-button - citool-error-close {
            if {[winfo exists .citool] || ![winfo exists .citoolError] ||
                ![winfo viewable .citoolError] || [wm state .] ne "withdrawn"} {
                error "Startup error did not create an independent visible window"
            }
            if {![string match {*Cannot find a BitKeeper repository*} [.citoolError.detail cget -text]]} {
                error "Startup error did not explain repository discovery failure"
            }
            if {$tool eq "citool-error-button"} {
                set closeCommand [list .citoolError.ok invoke]
            } else {
                set closeCommand [wm protocol .citoolError WM_DELETE_WINDOW]
                if {$closeCommand eq ""} { error "No window-manager close handler" }
            }
            # The callback must run through the normal Tk event loop.
            set ::heartbeat 0
            after 25 {set ::heartbeat 1}
            vwait ::heartbeat
            puts "BK_GUI_CITOOL_STARTUP_[string range $tool 13 end]_OK"
            flush stdout
            uplevel #0 $closeCommand
            error "Startup error window did not exit"
        }
        citool {
            if {![winfo viewable .citool]} { error "Check In Tool window is not visible" }
            test_selectFile $file
            if {[tk windowingsystem] eq "x11"} {
                set button $::citool::buttons.quit
                focus -force $button
                update
                if {[focus] ne $button} {error "Citool stole focus from the Quit button"}
                focus -force $::citool::tree
                update
                if {[focus] ne $::citool::tree} {error "Citool stole focus from the file tree"}
                puts "BK_GUI_REPO_CITOOL_FOCUS_OK"
            }
            set editor $::citool::editor
            focus $editor
            $editor delete 1.0 end
            $editor insert 1.0 "native GUI file revision"
            update
            test_selectFile ChangeSet
            $editor delete 1.0 end
            $editor insert 1.0 "native GUI changeset"
            update
            set button $::citool::buttons.checkin
            if {[$button cget -text] ne "Commit" || [$button instate disabled]} {
                error "Check In Tool did not offer to commit the edited file"
            }
            $button invoke
            if {$::citool::confirmation ne "commit"} {
                error "Check In Tool did not request commit confirmation"
            }
            puts "BK_GUI_REPO_COMMIT_CONFIRMED"
            flush stdout
            # Successful invocation closes the GUI via its normal finish path.
            # The caller independently verifies the changeset and file history.
            $button invoke
            error "Check In Tool did not finish: [test_getDiffs]"
        }
    }
} message options]} {
    puts stderr [dict get $options -errorinfo]
    exit 1
}
