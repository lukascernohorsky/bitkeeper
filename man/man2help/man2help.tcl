#!/usr/bin/env tclsh

proc usage {} {
    puts stderr {Usage: man2help.tcl [-debug] macros [prefix] page...}
    exit 1
}

proc readFile {path} {
    if {![file readable $path]} {
        puts stderr "Cannot read $path"
        exit 1
    }
    set fd [open $path r]
    set data [read $fd]
    close $fd
    return $data
}

proc writeBkverMacro {bkver} {
    if {[regexp {\s} $bkver]} {
        puts stderr "Spaces not allowed in BKVER='$bkver'"
        exit 1
    }
    set path "../bkver-macro"
    if {[info exists ::env(HELP_MACRO_FILE)]} {
        set path $::env(HELP_MACRO_FILE)
    }
    set fd [open $path w]
    puts $fd ".ds BKVER \\\\s-2$bkver\\\\s0"
    close $fd
}

proc detectBkver {} {
    if {[info exists ::env(BK_VERSION_FILE)] && $::env(BK_VERSION_FILE) ne ""} {
        set data [readFile $::env(BK_VERSION_FILE)]
        if {![regexp {(?m)^@VERS\r?\n([^\r\n]+)} $data -> v]} {
            error "Missing @VERS in $::env(BK_VERSION_FILE)"
        }
        regsub {^bk-} $v {} v
        return $v
    }
    set candidates {../../src/bk ../../src/bk.exe bk}
    if {[info exists ::env(BK)] && $::env(BK) ne ""} {
        set candidates [linsert $candidates 0 $::env(BK)]
    }
    foreach candidate $candidates {
        if {![catch {exec -- $candidate version -s} out]} {
            return [string trimright $out "\r\n"]
        }
    }
    puts stderr "Unable to determine bk version"
    exit 1
}

proc normalizeBkver {bkver} {
    if {[regexp {^([0-9]{4})([0-9]{2})([0-9]{2})} $bkver -> y m d]} {
        return "$y-$m-$d"
    }
    return $bkver
}

proc man2help {page macros prefix bkver debug} {
    set basename [file tail $page]
    if {![regexp {^(.*)\.([^.]+)$} $basename -> name section]} {
        puts stderr "Invalid manpage name: $page"
        return
    }
    set output "$name-$section.fmt"
    if {$debug} {
        puts stderr "Format $page ( $name . $section )"
    }

    set aliases {}
    if {$prefix ne "" && [string first $prefix $name] == 0} {
        set tail [string range $name [string length $prefix] end]
        lappend aliases $tail $tail.$section
    }
    lappend aliases $name $name.$section

    set input ".pl 10000i\n$macros"
    set din [open $page r]
    try {
        while {[gets $din line] >= 0} {
            if {[string match "*bk-macros*" $line]} {
                continue
            }
            append input $line "\n"
            if {[regexp {^\.\\"\s+help://(.*)} $line -> help]} {
                lappend aliases $help
            }
        }
    } finally {
        close $din
    }
    set includedir ..
    if {[info exists ::env(HELP_INCLUDE)]} {
        set includedir $::env(HELP_INCLUDE)
    }
    set formatted [exec groff -w escape -I$includedir -dBKVER=$bkver -rhelpdoc=1 -rNESTED=1 \
        -P-u -P-b -Tascii << $input 2>@ stderr]
    if {[string trim $formatted "\n"] eq ""} {
        file delete -- $output
        return
    }

    set out [open $output w]
    try {
        foreach alias $aliases {
            puts $out "help://$alias"
        }
        set blank 0
        foreach line [split $formatted "\n"] {
            if {$line eq ""} {
                set blank 1
                continue
            }
            if {$blank} { puts $out "" }
            puts $out $line
            set blank 0
        }
        if {$blank} { puts $out "" }
        puts $out {$}
    } finally {
        close $out
    }
}

# --- main ---
set ::env(GROFF_NO_SGR) 1
set debug 0
set args $argv
if {[llength $args] == 0} {
    usage
}
if {[string equal [lindex $args 0] "-debug"]} {
    set debug 1
    set args [lrange $args 1 end]
}
if {[llength $args] < 2} {
    usage
}
set macroFile [lindex $args 0]
set remaining [lrange $args 1 end]
set prefix ""
if {[string first "." [lindex $remaining 0]] == -1} {
    set prefix [lindex $remaining 0]
    set remaining [lrange $remaining 1 end]
}
if {[llength $remaining] == 0} {
    usage
}
set macros [readFile $macroFile]
if {[info exists ::env(HELP_MACRO_FILE)] && $::env(HELP_MACRO_FILE) eq "bkver-macro"} {
    set macros [string map {".so ../bkver-macro" ".so bkver-macro"} $macros]
}
set bkver [normalizeBkver [detectBkver]]
writeBkverMacro $bkver

foreach page $remaining {
    man2help $page $macros $prefix $bkver $debug
}
