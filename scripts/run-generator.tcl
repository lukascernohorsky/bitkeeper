# SPDX-License-Identifier: Apache-2.0
# Run a source generator in a private directory on the output filesystem.
# Existing build files must never count as newly generated output.
if {$argc != 2} {error "usage: run-generator.tcl cmd|cmd-if-missing|kw source-directory"}
lassign $argv mode src
set src [file normalize $src]
set out [pwd]
switch -- $mode {
    cmd - cmd-if-missing {set outputs {cmd.h cmd.c}}
    kw {set outputs {kw2val_lookup.c}}
    default {error "unknown generator: $mode"}
}
proc regular {path} {
    expr {![catch {file type $path} type] && $type eq "file"}
}
proc complete {directory outputs} {
    foreach name $outputs {
        set path [file join $directory $name]
        if {![regular $path] || [file size $path] == 0} {return 0}
    }
    return 1
}
proc bytes {path} {
    set fd [open $path rb]
    try {return [read $fd]} finally {close $fd}
}
if {$mode eq "cmd-if-missing" && [complete $out $outputs]} {exit 0}
set stage {}
set ownsStage 0
set token {}
try {
    set fd [file tempfile token [file join $out .generator-XXXXXX]]
    close $fd
    set stage "${token}.dir"
    if {![catch {file type $stage}]} {error "generator stage already exists"}
    file mkdir $stage
    set ownsStage 1
    switch -- $mode {
        cmd - cmd-if-missing {set command [list [file join $src cmd.tcl] $stage]}
        kw {set command [list [file join $src kw2val.tcl] [file join $src slib.c]]}
    }
    cd $stage
    exec [info nameofexecutable] {*}$command >@ stdout 2>@ stderr
    cd $out
    if {![complete $stage $outputs]} {error "generator did not produce all expected files: $outputs"}
    # Validate the entire generated set before updating either final file.
    foreach name $outputs {
        set target [file join $out $name]
        if {![catch {file type $target}] && ![regular $target]} {
            error "nonregular generated output: $name"
        }
    }
    foreach name $outputs {
        set from [file join $stage $name]; set target [file join $out $name]
        if {[regular $target] && [file size $target] == [file size $from] &&
            [bytes $target] eq [bytes $from]} {continue}
        file rename -force -- $from $target
    }
} on error {message options} {
    cd $out
    # Match the existing failure semantics: do not leave a buildable stale
    # or partial final set even if generation or publication failed.
    foreach path $outputs {
        foreach name [list $path ${path}.new] {
            if {[catch {file delete -- $name} problem]} {
                puts stderr "cannot remove $name: $problem"
            }
        }
    }
    puts stderr "generator $mode failed: $message"
    set failed 1
} finally {
    cd $out
    if {$ownsStage && $stage ne {} && [file isdirectory $stage] && [file type $stage] eq "directory"} {
        file delete -force -- $stage
    }
    if {$token ne {}} {file delete -- $token}
}
if {[info exists failed]} {exit 1}
