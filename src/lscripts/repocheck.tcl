#!/usr/bin/env tclsh
#
# Run repository checks, with concurrent component checks in a product.

proc usage {} {
    catch {exec bk help -s repocheck >@ stdout 2>@ stderr}
    exit 1
}

proc checkStatus {options} {
    if {![dict exists $options -errorcode]} {return 0}
    lassign [dict get $options -errorcode] kind pid code
    switch -- $kind {
        CHILDSTATUS {return $code}
        CHILDKILLED - CHILDSUSP {return 250}
        default {return 1}
    }
}

proc runCheck {command} {
    catch {exec {*}$command >@ stdout 2>@ stderr} message options
    set status [checkStatus $options]
    if {$status == 1 && [lindex [dict get $options -errorcode] 0] ne "CHILDSTATUS"} {
        puts stderr $message
    }
    return $status
}

proc collectCheck {channel component errorPath} {
    puts -nonewline [read $channel]
    if {![eof $channel]} {return}

    fileevent $channel readable {}
    fconfigure $channel -blocking 1
    catch {close $channel} message options
    set status [checkStatus $options]
    if {$status} {
        set ::result $status
        if {$status == 250} {
            puts stderr "check in $component killed with signal [lindex [dict get $options -errorcode] 2]"
        } else {
            puts stderr "check in '$component' exited $status, error output:"
        }
    }
    set errors [open $errorPath r]
    puts -nonewline stderr [read $errors]
    close $errors
    file delete $errorPath

    incr ::done
    if {$::verbose} {
        puts stderr [format "%4d/%d %-60s OK" $::done $::total $component]
    }
    incr ::running -1
}

proc startCheck {component args} {
    set errors [file tempfile errorPath]
    set command [list bk --cd=$component {*}$args 2>@ $errors]
    try {
        set channel [open "|$command" r]
    } on error {message options} {
        close $errors
        file delete $errorPath
        return -options $options $message
    }
    close $errors
    fconfigure $channel -blocking 0
    fileevent $channel readable [list collectCheck $channel $component $errorPath]
    incr ::running
}

chan configure stdout -translation lf
chan configure stderr -translation lf
set checkopts {-aBc}
set cold {--cold}
set parallel ""
set verbose 1
set standalone 0

while {[llength $argv]} {
    set arg [lindex $argv 0]
    set argv [lrange $argv 1 end]
    switch -glob -- $arg {
        --hot {set cold {}}
        -j - --parallel {
            if {[string is integer -strict [lindex $argv 0]]} {
                set parallel [lindex $argv 0]
                set argv [lrange $argv 1 end]
            }
        }
        -j* {set parallel [string range $arg 2 end]}
        --parallel=* {set parallel [string range $arg 11 end]}
        -q {set verbose 0}
        -S {set standalone 1}
        --check-opts {
            if {![llength $argv]} {usage}
            lappend checkopts {*}[regexp -all -inline {\S+} [lindex $argv 0]]
            set argv [lrange $argv 1 end]
        }
        --check-opts=* {
            lappend checkopts {*}[regexp -all -inline {\S+} [string range $arg 13 end]]
        }
        -- {break}
        -* {usage}
        default {set argv [linsert $argv 0 $arg]; break}
    }
}
if {$parallel ne "" && ![string is integer -strict $parallel]} {usage}
if {[llength $argv] && [catch {cd [lindex $argv 0]} message]} {
    puts stderr $message
    exit 1
}
runCheck {bk _feature_test}
if {[catch {exec bk repotype} repotype]} {set repotype ""}
switch -- $repotype {
    product {cd [exec bk root]}
    component {
        if {!$standalone} {cd [exec bk root]}
    }
    traditional {set standalone 1}
    default {
        puts stderr "repocheck: not in a repository"
        exit 1
    }
}

set command [list bk {*}$cold]
set flags $checkopts
if {$verbose} {lappend flags -v}
if {$standalone} {
    exit [runCheck [list {*}$command -r check {*}$flags]]
}
if {$parallel eq ""} {set parallel [exec bk _parallel]}
if {$parallel <= 1} {
    exit [runCheck [list {*}$command --each-repo -r check {*}$flags]]
}

set components {.}
foreach component [split [exec bk comps -h] "\n"] {
    if {$component eq ""} {continue}
    regsub {^\./} $component {} component
    lappend components $component
}
set ::env(BK_SFILES_WILLNEED) 1
set done 0
set total [llength $components]
set result 0
set running 0
foreach component $components {
    while {$running >= $parallel} {vwait running}
    if {[catch {startCheck $component {*}$cold -r check --parallel {*}$checkopts} message]} {
        puts stderr $message
        set result 1
    }
}
while {$running} {vwait running}
exit $result
