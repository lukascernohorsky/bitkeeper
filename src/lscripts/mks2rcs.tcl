# Convert copied MKS archive files for the RCS import path.
set sources {}
while {[gets stdin path] >= 0} {
    if {[regexp -nocase {(^\./BitKeeper/|/SCCS/)} $path]} {
        continue
    }
    if {[regexp -nocase {/rcs/} $path]} {
        lappend sources $path
    } else {
        file delete -- $path
    }
}

foreach source $sources {
    set path $source
    regsub {^\./} $path {} path
    set target [regsub {/rcs/} $path {}],v
    set in [open $source rb]
    set out [file tempfile tmp [file join [file dirname $target] .mks2rcs]]
    fconfigure $out -translation binary
    try {
        set symbols 0
        while {[gets $in line] >= 0} {
            if {[regexp {^symbols\s} $line]} {set symbols 1}
            if {[regexp {^locks\s*;} $line]} {set symbols 0}
            if {$symbols} {set line [string map {%2E .} $line]}
            if {$line eq "ext"} {
                while {[gets $in line] >= 0 && $line ne "@"} {}
            } else {
                puts $out $line
            }
        }
        close $out
        file rename -force -- $tmp $target
        file delete -- $source
        puts $target
    } finally {
        close $in
        file delete -- $tmp
    }
}
