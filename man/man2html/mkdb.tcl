#!/usr/bin/env tclsh

proc main {argv} {
    set words {}
    foreach file $argv {
        if {[catch {open $file r} f]} continue
        while {[gets $f line] >= 0} {
            foreach token [regexp -all -inline {\S+} $line] {
                dict set words $token $file 1
            }
        }
        close $f
    }

    foreach tok [lsort [dict keys $words]] {
        puts -nonewline $tok
        foreach name [lsort [dict keys [dict get $words $tok]]] {
            regsub {^bk-} $name {} name
            regsub -- {-1\.fmt$} $name {} name
            puts -nonewline " $name"
        }
        puts ""
    }
}

main $argv
