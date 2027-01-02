# SPDX-License-Identifier: Apache-2.0
# Assemble BitKeeper GUI scripts and images using Tcl alone (8.6+).
# Usage: tclsh stage-gui.tcl unix|win32 GUI-SOURCE OUTPUT ?all|images|TOOL?
# An open-ended requirement accepts Tcl 9 as well as Tcl 8.6.
package require Tcl 8.6-
if {$argc ni {3 4}} {
    puts stderr "usage: [file tail [info script]] unix|win32 GUI-SOURCE OUTPUT ?all|images|TOOL?"
    exit 2
}
lassign $argv platform src out target
if {$platform ni {unix win32}} { error "unsupported GUI platform: $platform" }
if {$target eq ""} { set target all }
set src [file normalize $src]
set out [file normalize $out]
set pf ../port/${platform}_platform.tcl
set appearance [list nativeui/cursor.tcl nativeui/appearance.tcl bkappearance.tcl]
set common [concat [list $pf config.tcl bktheme.tcl tooltip.tcl] $appearance common.tcl]
set tools [dict create \
    bugform     {search.tcl appState.tcl buglib.tcl bugform.tcl} \
    supportform {search.tcl appState.tcl supportlib.tcl supportform.tcl} \
    citool      {appState.tcl ciedit.tcl search-l.tcl citool.tcl} \
    csettool    {search.tcl appState.tcl difflib.tcl csettool.tcl} \
    difftool    {search.tcl appState.tcl difflib.tcl difftool.tcl} \
    fmtool      {appState.tcl difflib.tcl fmlib.tcl fmtool.tcl} \
    fm3tool     {appState.tcl difflib.tcl fm3tool.tcl} \
    helptool    {appState.tcl helptool.tcl} \
    msgtool     {msgtool.tcl} \
    renametool  {appState.tcl renametool.tcl} \
    revtool     {search.tcl appState.tcl revtool.tcl} \
    setuptool   {tkwizard.tcl setuptool.tcl} \
    installtool {} \
    outputtool  {outputtool.tcl}]
if {$target ni {all images} && ![dict exists $tools $target]} {
    error "unknown GUI target: $target"
}

proc copyImages {src out} {
    file mkdir $out
    foreach entry [glob -directory $src *] {
        set dest [file join $out [file tail $entry]]
        if {[file isdirectory $entry]} {
            copyImages $entry $dest
        } else {
            file copy -force -- $entry $dest
            if {$::tcl_platform(platform) eq "unix"} {
                file attributes $dest -permissions u+w
            }
        }
    }
}

if {$target in {all images}} {
    set images [file join $out images]
    copyImages [file join $src imgsrc] $images
    if {$platform eq "win32"} {
        file copy -force -- [file join $src ../win32/data/bk.ico] $images
    }
}
if {$target eq "images"} { exit 0 }
file mkdir [file join $out lib]

proc readBytes {path} {
    set ch [open $path rb]
    try { return [read $ch] } finally { close $ch }
}

foreach tool [expr {$target eq "all" ? [dict keys $tools] : [list $target]}] {
    set dest [file join $out lib $tool]
    set tmp $dest.[pid].tmp
    set inputs [concat $common [dict get $tools $tool]]
    if {$tool eq "installtool"} {
        set inputs [concat [list $pf ../utils/installtool.tcl tkwizard.tcl bktheme.tcl] $appearance common.tcl]
    }
    try {
        set ch [open $tmp {WRONLY CREAT EXCL}]
        try {
            fconfigure $ch -translation binary
            puts $ch {wm withdraw .}
            if {$tool ni {bugform supportform outputtool}} {
                puts $ch [list set ::tool_name $tool]
            }
            foreach input $inputs {
                puts -nonewline $ch [readBytes [file join $src $input]]
                if {$input eq "nativeui/cursor.tcl"} {puts $ch {set ::nativeui::cursor::moduleDir [file join [file dirname [file normalize [info script]]] nativeui]}}
                if {$input eq "common.tcl"} {puts $ch {::bkappearance::start}}
            }
            if {$tool eq "installtool"} {
                set logo [binary encode base64 [readBytes [file join $src imgsrc bklogo.gif]]]
                puts $ch "image create photo bklogo -data {$logo}"
                puts $ch main
            }
        } finally { close $ch }
        file rename -force -- $tmp $dest
    } finally { file delete -force -- $tmp }
}
