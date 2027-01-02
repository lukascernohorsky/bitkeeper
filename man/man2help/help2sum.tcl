#!/usr/bin/env tclsh

set ::env(GROFF_NO_SGR) 1
set helpSrc [file dirname [file normalize [info script]]]

proc inputLines {paths} {
    yield
    foreach path $paths {
        set channel [expr {$path eq "-" ? "stdin" : [open $path r]}]
        try {
            while {[gets $channel line] >= 0} {
                yield [list $line]
            }
        } finally {
            if {$channel ne "stdin"} { close $channel }
        }
    }
    return {}
}

proc nextLine {name} {
    upvar 1 $name line
    if {[namespace which summaryInput] eq ""} { return 0 }
    set result [summaryInput]
    if {$result eq ""} { return 0 }
    set line [lindex $result 0]
    return 1
}

if {![llength $argv]} { set argv {-} }
coroutine summaryInput inputLines $argv
set all [open "All.summaries" w]
set catHandles [dict create]
proc summary {section} {
    set roff "$section.roff"
    set out [open $roff w]

    set macros [open [file join $::helpSrc .. bk-macros] r]
    set macroText [read $macros]
    close $macros
    if {[info exists ::env(HELP_MACRO_FILE)] && $::env(HELP_MACRO_FILE) eq "bkver-macro"} {
        set macroText [string map {".so ../bkver-macro" ".so bkver-macro"} $macroText]
    }
    puts -nonewline $out $macroText
    if {![string match "*\n" $macroText]} {puts $out ""}

    puts $out ".pl 1000i"
    puts $out ".TH \"$section\" sum \"\" \"\\*(BC\" \"\\*(UM\""
    puts $out ".SH NAME"
    puts -nonewline $out "$section \\- summary of "
    if {[regexp {^[0-9a-zA-Z]$} $section]} {
        puts $out "commands in section $section"
    } elseif {$section eq "All"} {
        puts $out "all commands and topics"
    } else {
        puts $out "the $section category"
    }

    set description [file join $::helpSrc "$section.description"]
    if {[file readable $description]} {
        set desc [open $description r]
        puts -nonewline $out [read $desc]
        close $desc
    }

    puts $out ".SH COMMANDS"
    puts $out ".nf"

    set summaries [open "$section.summaries" r]
    puts -nonewline $out [read $summaries]
    close $summaries
    file delete "$section.summaries"
    close $out

    set includedir ..
    if {[info exists ::env(HELP_INCLUDE)]} {
        set includedir $::env(HELP_INCLUDE)
    }
    set formatted [exec groff -w escape -rhelpdoc=1 -I$includedir -P-u -P-b -Tascii < $roff 2>@ stderr]
    set done [open "$section.done" w]
    puts $done "help://$section"
    puts $done "help://$section.sum"
    if {$section eq "All"} {
        puts $done "help://topics"
        puts $done "help://topic"
        puts $done "help://command"
        puts $done "help://commands"
    }

    set nl 0
    foreach line [split $formatted "\n"] {
        if {$line eq ""} {
            set nl 1
            continue
        }
        if {$nl} {
            puts $done ""
        }
        regsub {^\s+} $line "  " line
        puts $done $line
        set nl 0
    }
    puts $done {$}
    close $done
}

set current ""
while {[nextLine line]} {
    if {[regexp {^NAME\s*$} $line]} {
        set current ""
        if {![nextLine line]} {
            break
        }
        while {$line ne ""} {
            if {$current ne "" && [regexp {^\s*bk } $line]} {
                append current "\n"
            }
            set trimmed [string trim $line]
            regsub -all { \s+} $trimmed " " trimmed
            append current $trimmed " "
            if {![nextLine line]} {
                set line ""
                break
            }
        }
        append current "\n"
        regsub -all {Bit- Keeper} $current {BitKeeper} current
        regsub -all {\s+\n} $current "\n" current
        puts -nonewline $all $current
    }

    if {[regexp {^CATEGORY\s*$} $line]} {
        if {![nextLine line]} {
            break
        }
        while {$line ne ""} {
            set trimmed [string trimleft $line]
            if {![dict exists $catHandles $trimmed]} {
                set handle [open "$trimmed.summaries" a]
                dict set catHandles $trimmed $handle
            }
            puts -nonewline [dict get $catHandles $trimmed] $current
            if {![nextLine line]} {
                set line ""
                break
            }
        }
    }
}

close $all

summary "All"
foreach section [dict keys $catHandles] {
    close [dict get $catHandles $section]
    summary $section
}
