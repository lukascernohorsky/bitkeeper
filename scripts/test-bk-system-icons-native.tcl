# SPDX-License-Identifier: Apache-2.0
if {$argc != 1} {error "usage: test-bk-system-icons-native.tcl fixture-directory"}
set root [file dirname [file dirname [file normalize [info script]]]]
set gui [file join $root src gui]
foreach component {nativeui/cursor.tcl nativeui/appearance.tcl bkappearance.tcl} {source [file join $gui $component]}
proc check {condition message} {if {![uplevel 1 [list expr $condition]]} {error $message}}
proc writeFile {path data} {
    file mkdir [file dirname $path]
    set ch [open $path w];try {puts -nonewline $ch $data} finally {close $ch}
}
set work [file normalize [lindex $argv 0]]
set user [file join $work {user data} icons];set system [file join $work {system data} icons]
set roots [list $user $system]
set png [file join $gui imgsrc close.png]
set baseIndex {[Icon Theme]
Name=Fixture
Directories=16/actions,32/actions,scalable/actions
ScaledDirectories=16@2/actions
Inherits=Parent
[16/actions]
Size=16
[32/actions]
Size=32
[scalable/actions]
Size=16
Type=Scalable
[16@2/actions]
Size=16
Scale=2
}
writeFile [file join $system Fixture index.theme] $baseIndex
writeFile [file join $system Parent index.theme] [string map {Inherits=Parent Inherits=Fixture} $baseIndex]
writeFile [file join $system hicolor index.theme] [string map {Inherits=Parent Inherits=Missing} $baseIndex]
foreach path [list [file join $user Fixture 16/actions go-next.png] [file join $system Fixture 16/actions go-next.png] [file join $system Parent 16/actions go-previous.png] [file join $system hicolor 16/actions window-close.png]] {
    file mkdir [file dirname $path];file copy -force $png $path
}
check {[::bkappearance::iconRoots [dict create HOME $work XDG_DATA_HOME [file dirname $user] XDG_DATA_DIRS "relative:[file dirname $system]:[file dirname $system]"]] eq [list $user [file join $work .icons] $system]} "XDG order, spaces or dedup lost"
check {[::bkappearance::systemIconPath Fixture go-next 16 $roots] eq [file join $user Fixture 16/actions go-next.png]} "user icon priority lost"
check {[::bkappearance::systemIconPath Fixture go-previous 16 $roots] eq [file join $system Parent 16/actions go-previous.png]} "theme inheritance lost"
check {[::bkappearance::systemIconPath Fixture window-close 16 $roots] eq [file join $system hicolor 16/actions window-close.png]} "hicolor fallback lost"
check {[::bkappearance::systemIconPath Missing window-close 16 $roots] eq {}} "missing theme did not retain bundled fallback"
check {[::bkappearance::systemIconPath Fixture go-next 32 $roots] eq {}} "incorrect raster size accepted"
set wrong [file join $system Fixture 32/actions go-next.png]
file mkdir [file dirname $wrong];file copy -force $png $wrong
check {[::bkappearance::systemIconPath Fixture go-next 32 $roots] eq {}} "wrong declared pixel geometry accepted"
check {[::bkappearance::systemIconPath Fixture semantic-history 16 $roots] eq {}} "non-chrome icon accepted"
writeFile [file join $system Fixture 16/actions go-previous.png] {not a PNG}
check {[::bkappearance::systemIconPath Fixture go-previous 16 $roots] eq [file join $system Parent 16/actions go-previous.png]} "unavailable raster blocked inherited valid icon"
set plan [dict create desktop xfce nativeTheme clam accent #3584e4 probes {}]
set profile [::bkappearance::remember_values $plan [dict create iconTheme Fixture]]
check {[dict get $profile iconTheme] eq "Fixture"} "verified icon preference not retained"
set profile [::bkappearance::remember_values $plan [dict create iconTheme {}]]
check {[dict get $profile iconTheme] eq "Fixture"} "failed query changed preference"
set profile [::bkappearance::remember_values [dict replace $plan desktop generic] {}]
check {[dict get $profile iconTheme] eq {}} "old desktop icon preference leaked"
puts "PASS: actual freedesktop raster lookup, XDG precedence, inheritance/cycle, exact pixel geometry, theme preference/fallback"
