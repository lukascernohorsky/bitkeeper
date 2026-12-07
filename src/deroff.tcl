#!/usr/bin/env tclsh
# Tcl rewrite of deroff.pl

set ignore 0
set sa ""
set format 1
set formatcountdown -1
set lineList {}

# The Perl converter operates on bytes. Match only ASCII whitespace so
# formatting cannot split a UTF-8 character at one of its continuation bytes.
set outChan [file tempfile]
fconfigure $outChan -translation binary

# The Perl parser treated an unquoted "0" like an empty argument.
proc getargs {str} {
    set chars [split $str {}]
    set args {}
    set arg ""
    set quote 0
    set bs 0
    foreach c $chars {
        if {$bs} {
            set bs 0
            if {[regexp {[ \t\n\r\v\f]} $c]} {
                append arg $c
                continue
            } else {
                append arg "\\"
            }
        }
        if {$c eq {"}} {
            if {$quote} {
                lappend args $arg
                set arg ""
                set quote 0
            } else {
                set quote 1
            }
            continue
        } elseif {$quote} {
            append arg $c
        } elseif {[regexp {[ \t\n\r\v\f]} $c]} {
            if {$arg ni {"" 0}} {
                lappend args $arg
                set arg ""
            }
        } elseif {$c eq "\\"} {
            set bs 1
        } else {
            append arg $c
        }
    }
    if {$arg ni {"" 0}} {
        lappend args $arg
    }
    return $args
}

proc shouldBreak {w} {
    if {[regexp {^.\.$} $w]} {return 0}
    if {[regexp {^\.\.\.$} $w]} {return 0}
    if {[regexp -nocase {^mr\.$} $w]} {return 0}
    if {[regexp -nocase {^ms\.$} $w]} {return 0}
    return 1
}

proc flush {} {
    global lineList outChan
    if {[llength $lineList] == 0} {
        return
    }
    set len 0
    set cont 0
    foreach w $lineList {
        if {$len > 0 && $len + [string length $w] > 65} {
            puts $outChan ""
            set len 0
        }
        if {$len} {
            if {!$cont} {
                puts -nonewline $outChan " "
                incr len
            } else {
                set cont 0
            }
        }
        if {[string match {*\\c} $w]} {
            set w [string range $w 0 end-2]
            set cont 1
        }
        puts -nonewline $outChan $w
        incr len [string length $w]
    }
    if {$len} {
        puts $outChan ""
    }
    set lineList {}
}

proc fmt {str} {
    global lineList outChan
    if {$str in {"" "\n"}} {
        flush
        puts $outChan ""
        return
    }
    set str [string trimright $str " \t\n\r\v\f"]
    set words [split [regsub -all {[ \t\n\r\v\f]+} $str " "] " "]
    set count [llength $words]
    for {set i 0} {$i < $count} {incr i} {
        set w [lindex $words $i]
        lappend lineList $w
        if {[regexp {[.!?]$} $w] && [shouldBreak $w]} {
            flush
            continue
        }
        if {[string match {*;} $w]} {
            if {!(($i < ($count - 1)) && ([lindex $words [expr {$i + 1}]] in {or and}))} {
                flush
            }
        }
    }
}

fconfigure stdin -translation binary
set files [expr {[llength $argv] ? $argv : {"-"}}]
foreach f $files {
    if {$f eq "-"} {
        set chan stdin
    } else {
        set chan [open $f rb]
    }
    while {[gets $chan line] >= 0} {
        if {![eof $chan]} {append line "\n"}

        if {[regexp {^\.[ \t\n\r\v\f]*\.} $line]} {
            set ignore 0
            continue
        } elseif {$ignore} {
            continue
        } elseif {[regexp {^\.[ \t\n\r\v\f]*(ig|de)} $line]} {
            set ignore 1
            continue
        }

        if {[regexp {^\.[ \t\n\r\v\f]*SA[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*SA[ \t\n\r\v\f]*} $line ""]
            set line [string trimright $line "\n"]
            if {$sa ne ""} {
                append sa ", bk $line"
            } else {
                set sa "bk $line"
            }
            continue
        } else {
            if {$sa ne ""} {
                fmt "$sa."
                set sa ""
            }
        }

        regsub -all {\\\|} $line "" line
        regsub -all {\\-} $line "-" line
        regsub -all {\\<} $line "<" line
        regsub -all {\\>} $line ">" line
        regsub -all {\\\*<} $line "<" line
        regsub -all {\\\*>} $line ">" line
        regsub -all {\\\*\[<]} $line "<" line
        regsub -all {\\\*\[>]} $line ">" line
        regsub -all {\\er} $line {\r} line
        regsub -all {\\en} $line {\n} line
        regsub -all {\\\*\(lq} $line {"} line
        regsub -all {\\\*\(rq} $line {"} line
        regsub -all {\\fB} $line "" line
        regsub -all {\\fI} $line "" line
        regsub -all {\\fP} $line "" line
        regsub -all {\\fR} $line "" line
        regsub -all {\\f\(CB} $line "" line
        regsub -all {\\f\[CB]} $line "" line
        regsub -all {\\f\(CW} $line "" line
        regsub -all {\\f\(CR} $line "" line
        regsub -all {\\f\[CW]} $line "" line
        regsub -all {\\f\[CR]} $line "" line
        regsub -all {\\s+[0-9]} $line "" line
        regsub -all {\\s-[0-9]} $line "" line
        regsub -all {\\s0} $line "" line
        regsub -all {\\\(em} $line {--} line
        regsub -all {\\\*\(BK} $line {BitKeeper} line
        regsub -all {\\\*\[BK]} $line {BitKeeper} line
        regsub -all {\\\*\(BM} $line {BitMover} line
        regsub -all {\\\*\[BM]} $line {BitMover} line
        regsub -all {\\\*\[ATT]} $line {AT\&T SCCS} line
        regsub -all {\\\*\(UN} $line {UNIX} line
        regsub -all {\\\*\[UN]} $line {UNIX} line
        regsub -all {\\\*\[UNIX]} $line {UNIX} line
        regsub -all {\\\*\(R} $line {RCS} line
        regsub -all {\\\*\[R]} $line {RCS} line
        regsub -all {\\\*\(SC} $line {SCCS} line
        regsub -all {\\\*\[SC]} $line {SCCS} line
        regsub -all {\\\*\(CV} $line {CVS} line
        regsub -all {\\\*\[CV]} $line {CVS} line

        if {[regexp {^\.(?:\\"|[ \t\n\r\v\f]*(?:Id|TH|\}|_SA|ad|box|ce|ds|fi|ft|hy|if|in|ne|nh|nr|ns|so|sp|ta|ti|xx))} $line]} {
            continue
        }

        if {[regexp {^\.[ \t\n\r\v\f]*(LP|PP|RS|RE|SP|Sp|br|head)} $line]} {
            set line ""
            flush
        }

        if {[regexp {^\.[ \t\n\r\v\f]*(CS|DS|FS|GS|TS|WS|nf)} $line]} {
            set line "\n"
            set format 0
            flush
        }

        if {[regexp {^\.[ \t\n\r\v\f]*(CE|DE|FE|GE|TE|WE|fi)} $line]} {
            set line ""
            set format 1
        }

        set matched 0
        if {[regexp {^\.[ \t\n\r\v\f]*Bc[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*Bc[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "[lindex $args 0][lindex $args 1]\\c"
            set matched 1
        }
        if {!$matched && [regexp {^\.[ \t\n\r\v\f]*Ic[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*Ic[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "[lindex $args 0][lindex $args 1]\\c"
        }

        if {[regexp {^\.[ \t\n\r\v\f]*ARGc[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*ARGc[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "<[lindex $args 0]>[lindex $args 1]\\c"
        }

        if {[regexp {^\.[ \t\n\r\v\f]*(BI|BR|IB|IP|IR|CR|RB|RI|V)[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*(BI|BR|IB|IP|IR|CR|RB|RI|V)[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "[lindex $args 0][lindex $args 1]\n"
        }

        if {[regexp {^\.[ \t\n\r\v\f]*ARG[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*ARG[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "<[lindex $args 0]>[lindex $args 1]\n"
        }

        if {[regexp {^\.[ \t\n\r\v\f]*(QI|QR)[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*(QI|QR)[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "\"[lindex $args 0]\"[lindex $args 1]\n"
        }

        if {[regexp {^\.[ \t\n\r\v\f]*Qreq[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*Qreq[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "\"[lindex $args 0]<[lindex $args 1]>\"\n"
        }

        if {[regexp {^\.[ \t\n\r\v\f]*OPTequal[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*OPTequal[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "[lindex $args 0]<[lindex $args 1]>=<[lindex $args 2]>\n"
        }
        if {[regexp {^\.[ \t\n\r\v\f]*OPTopt[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*OPTopt[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "[format {%s[<%s>]} [lindex $args 0] [lindex $args 1]]\n"
        }
        if {[regexp {^\.[ \t\n\r\v\f]*OPTreq[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*OPTreq[ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "[lindex $args 0]<[lindex $args 1]>[lindex $args 2]\n"
        }

        if {[regexp {^\.[ \t\n\r\v\f]*\[ARGc][ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*\[ARGc][ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "\[<[lindex $args 0]>][lindex $args 1]\\c"
        }

        if {[regexp {^\.[ \t\n\r\v\f]*\[ARG][ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*\[ARG][ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "\[<[lindex $args 0]>[lindex $args 1]]\n"
        }
        regsub {^\.[ \t\n\r\v\f]*\[B][ \t\n\r\v\f]*([^\n]*)} $line {[\1]} line

        if {[regexp {^\.[ \t\n\r\v\f]*\[OPTequal][ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*\[OPTequal][ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "\[[lindex $args 0]<[lindex $args 1]>=<[lindex $args 2]>]\n"
        }
        if {[regexp {^\.[ \t\n\r\v\f]*\[OPTopt][ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*\[OPTopt][ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "\[[lindex $args 0]\[<[lindex $args 1]>]]\n"
        }
        if {[regexp {^\.[ \t\n\r\v\f]*\[OPTreq][ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*\[OPTreq][ \t\n\r\v\f]*} $line ""]
            set args [getargs $line]
            set line "\[[lindex $args 0]<[lindex $args 1]>[lindex $args 2]]\n"
        }

        regsub {^\.[ \t\n\r\v\f]*BKARGS[ \t\n\r\v\f]*} $line {[file ... | -]} line
        regsub {^\.[ \t\n\r\v\f]*FILESreq[ \t\n\r\v\f]*} $line {file [file ...]} line
        regsub {^\.[ \t\n\r\v\f]*FILES[ \t\n\r\v\f]*} $line {[file ...]} line

        if {[regexp {^\.[ \t\n\r\v\f]*LI[ \t\n\r\v\f]*} $line]} {
            set line "=>  "
            flush
            puts $outChan ""
        }

        if {[regexp {^\.[ \t\n\r\v\f]*li[ \t\n\r\v\f]*} $line]} {
            set line "=>  "
            flush
        }

        if {[regexp {^\.[ \t\n\r\v\f]*(TP|tp)} $line]} {
            set line "\n"
            set format 0
            set formatcountdown 1
            flush
        }

        if {[regexp {^\.[ \t\n\r\v\f]*EV[ \t\n\r\v\f]*} $line]} {
            set line [regsub {^\.[ \t\n\r\v\f]*EV[ \t\n\r\v\f]*} $line ""]
            set line "\n$line"
            set format 0
            set formatcountdown 0
            flush
        }

        regsub {^\.[ \t\n\r\v\f]*B[ \t\n\r\v\f]*} $line "" line
        regsub {^\.[ \t\n\r\v\f]*C[ \t\n\r\v\f]*} $line "" line
        regsub {^\.[ \t\n\r\v\f]*I[ \t\n\r\v\f]*} $line "" line
        regsub {^\.[ \t\n\r\v\f]*SB[ \t\n\r\v\f]*} $line "" line
        regsub {^\.[ \t\n\r\v\f]*SM[ \t\n\r\v\f]*} $line "" line

        regsub {^\.[ \t\n\r\v\f]*Q[ \t\n\r\v\f]*([^\n]*)} $line {"\1"} line

        if {[regsub {^\.[ \t\n\r\v\f]*(SH|SS)[ \t\n\r\v\f]*} $line "" line]} {
            regsub -all {\"} $line "" line
            set line "\n$line"
            set format 0
            set formatcountdown 0
            flush
        }

        regsub -all {\\ } $line { } line

        if {$format} {
            fmt $line
        } else {
            puts -nonewline $outChan $line
            if {$formatcountdown == 0} {
                set format 1
                set formatcountdown -1
            } elseif {$formatcountdown > 0} {
                incr formatcountdown -1
            }
        }
    }
    if {$chan ne "stdin"} {
        close $chan
    }
}

flush
seek $outChan 0
set inChan $outChan
fconfigure stdout -translation binary
set blank 0
while {[gets $inChan l] >= 0} {
    if {![regexp {^$} $l]} {
        if {$blank} {set blank 0}
    } elseif {$blank} {
        continue
    } else {
        set blank 1
    }
    if {![eof $inChan]} {append l "\n"}
    puts -nonewline $l
}
close $inChan
