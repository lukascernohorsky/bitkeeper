# SPDX-License-Identifier: Apache-2.0
# Inert text files only; image and GUI outputs are never executed.
package require Tcl 8.6-
if {$argc != 1} {error "usage: test-stage-gui-images.tcl stage-gui.tcl"}
set runner [file normalize [lindex $argv 0]]
set fd [file tempfile base]
close $fd
file delete -- $base
file mkdir $base
proc writeBytes {path bytes} {
    file mkdir [file dirname $path]
    set ch [open $path wb]
    try {puts -nonewline $ch $bytes} finally {close $ch}
}
proc readBytes {path} {
    set ch [open $path rb]
    try {return [read $ch]} finally {close $ch}
}
proc inventory {root {relative {}}} {
    set result {}
    foreach path [lsort [glob -nocomplain -directory $root *]] {
        set name [file join $relative [file tail $path]]
        switch -- [file type $path] {
            directory {lappend result {*}[inventory $path $name]}
            file {lappend result $name [readBytes $path]}
            default {error "unexpected fixture output type"}
        }
    }
    return $result
}
set cases 0
proc check {what actual expected} {
    incr ::cases
    if {$actual ne $expected} {error "$what: expected <$expected>, got <$actual>"}
    puts "PASS: $what"
}
proc invoke {platform source output expected {target images}} {
    set rc [catch {exec [info nameofexecutable] $::runner $platform $source $output $target 2>@1} msg]
    check "$platform $target return status" $rc $expected
    if {!$expected && [llength [glob -nocomplain -directory $output .bk-images-*]]} {
        error "successful publication left private staging output"
    }
}
try {
    set src [file join $base {source space} gui]
    set out [file join $base {object space}]
    set data [file join $src imgsrc]
    set icon [file join $src ../win32/data/bk.ico]
    writeBytes [file join $data keep.gif] keep-v1
    writeBytes [file join $data obsolete.png] obsolete
    writeBytes [file join $data nested old.gif] nested-old
    writeBytes $icon win-icon
    writeBytes [file join $out lib unrelated] separate-output
    invoke unix $src $out 0
    check "initial image inventory" [inventory [file join $out images]] {keep.gif keep-v1 nested/old.gif nested-old obsolete.png obsolete}
    file delete -- [file join $data obsolete.png] [file join $data nested old.gif]
    writeBytes [file join $data new.gif] new
    writeBytes [file join $data nested renamed.gif] nested-new
    writeBytes [file join $data keep.gif] keep-v2
    invoke unix $src $out 0
    set current {keep.gif keep-v2 nested/renamed.gif nested-new new.gif new}
    check "retired and renamed image assets no longer published" [inventory [file join $out images]] $current
    check "unrelated generated lib is not touched" [readBytes [file join $out lib unrelated]] separate-output
    invoke win32 $src $out 0
    check "Windows image inventory includes native icon" [inventory [file join $out images]] [concat {bk.ico win-icon} $current]
    invoke unix $src $out 0
    check "switching platform removes obsolete Windows-only icon" [inventory [file join $out images]] $current
    file delete -- $icon
    invoke win32 $src $out 1
    check "missing icon preserves prior image inventory" [inventory [file join $out images]] $current
    check "failed generator cleans private staging without replacing output" [glob -nocomplain -directory $out .bk-images-*] {}
    set empty [file join $base empty gui imgsrc]
    file mkdir $empty
    invoke unix [file dirname $empty] $out 1
    check "empty input cannot replace valid images" [inventory [file join $out images]] $current
    set occupied [file join $base occupied]
    writeBytes [file join $occupied images] unrelated-file
    invoke unix $src $occupied 1
    check "non-directory destination preserved" [readBytes [file join $occupied images]] unrelated-file
    invoke unix $src [file join $data nested] 1
    check "output inside source refused" [file exists [file join $data nested images]] 0
    if {$::tcl_platform(platform) eq "unix"} {
        set link [file join $data invalid-link]
        file link -symbolic $link [file join $data keep.gif]
        invoke unix $src $out 1
        check "nonregular input rejected without replacing output" [inventory [file join $out images]] $current
        file delete -- $link
        set redirected [file join $base redirected]
        file mkdir $redirected
        file link -symbolic [file join $redirected images] [file join $out images]
        invoke unix $src $redirected 1
        check "redirected destination and previous image bytes preserved" [inventory [file join $out images]] $current
    }
    check "original source bytes unchanged" [inventory $data] $current
    puts "PASS: $cases generated image qualification checks"
} finally {file delete -force -- $base}
