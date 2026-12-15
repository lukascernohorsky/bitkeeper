# SPDX-License-Identifier: Apache-2.0
# Run one of the source generators in the current build directory.
# No POSIX shell is needed for subprocess invocation or failure cleanup.
if {$argc != 2} {error "usage: run-generator.tcl cmd|cmd-if-missing|kw source-directory"}
lassign $argv mode src
set src [file normalize $src]
set out [pwd]
switch -- $mode {
    cmd - cmd-if-missing {
        set outputs {cmd.h cmd.c}
        set command [list [file join $src cmd.tcl] $out]
    }
    kw {
        set outputs {kw2val_lookup.c}
        set command [list [file join $src kw2val.tcl] [file join $src slib.c]]
    }
    default {error "unknown generator: $mode"}
}
proc complete {outputs} {
    foreach path $outputs {
        if {![file isfile $path] || [file size $path] == 0} {return 0}
    }
    return 1
}
if {$mode eq "cmd-if-missing" && [complete $outputs]} {exit 0}
try {
    exec [info nameofexecutable] {*}$command >@ stdout 2>@ stderr
    if {![complete $outputs]} {error "generator did not produce all expected files: $outputs"}
} on error {message options} {
    # Match the previous make recipes: an unsuccessful generator must not
    # leave buildable stale or incomplete outputs. Also remove staging files.
    foreach path $outputs {
        foreach name [list $path ${path}.new] {
            if {[catch {file delete -- $name} problem]} {
                puts stderr "cannot remove $name: $problem"
            }
        }
    }
    puts stderr "generator $mode failed: $message"
    exit 1
}
