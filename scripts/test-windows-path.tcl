# SPDX-License-Identifier: Apache-2.0
# Run the installed integration code in a child interpreter with no real
# registry calls. A missing key raises an error, just as on Windows.
proc fixtureRegistry {op args} {
    global db
    lassign $args key name value type
    switch -- $op {
        values {return [dict keys [dict get $db $key]]}
        keys {return {}}
        set {
            if {$type eq ""} {set type sz}
            dict set db $key $name [list $value $type]
        }
        get {return [lindex [dict get $db $key $name] 0]}
        type {return [lindex [dict get $db $key $name] 1]}
        delete {dict unset db {*}$args}
        broadcast {return}
        default {error "Unexpected registry operation $op"}
    }
}

set child [interp create]
interp alias $child ::tcl::registry {} fixtureRegistry
$child eval [list source [lindex $argv 0]]
set owner [$child eval {set ::bkinstall::owner}]
set envKey [$child eval {set ::bkinstall::environment}]
set apps [$child eval {set ::bkinstall::apps}]
set target [file normalize [file join [pwd] {BitKeeper Path Fixture}]]
set native [file nativename $target]
set alternate "\"[string toupper $native]/\""
foreach scenario {absent empty unchanged preexisting edited duplicate respelled type legacy} {
    set db [dict create $envKey {}]
    set before "first;;last"
    if {$scenario eq "empty"} {set before ""}
    if {$scenario eq "preexisting"} {append before ";$alternate"}
    if {$scenario ne "absent"} {fixtureRegistry set $envKey Path $before expand_sz}
    $child eval [list ::bkinstall::addIntegration $target path]
    set current [fixtureRegistry get $envKey Path]
    set expected $before
    set warning 0
    set type expand_sz
    if {$scenario ne "preexisting" && [lindex [split $current {;}] end] ne $native} {
        error "PATH was not extended for $scenario"
    }
    switch -- $scenario {
        edited {append current ";extra"; append expected ";extra"}
        duplicate {append current ";$alternate"; set expected $current; set warning 1}
        respelled {set current "$before;$alternate"; set expected $current; set warning 1}
        type {set type sz; set expected $current; set warning 1}
        legacy {fixtureRegistry delete $owner PathType}
        preexisting {if {$current ne $before} {error "Duplicated existing entry"}}
    }
    fixtureRegistry set $envKey Path $current $type
    set message [$child eval [list ::bkinstall::removeIntegration $target]]
    if {[dict exists $db $owner] || ($message ne "") != $warning} {
        error "Unexpected cleanup for $scenario ($message)"
    }
    if {$scenario eq "absent"} {
        if {[dict exists $db $envKey Path]} {error "Invented a PATH value"}
    } elseif {[fixtureRegistry get $envKey Path] ne $expected ||
              [fixtureRegistry type $envKey Path] ne $type} {
        error "PATH or registry type changed for $scenario"
    }
}
$child eval [list ::bkinstall::addIntegration $target apps]
fixtureRegistry set $apps NoRepair 1 sz
set message [$child eval [list ::bkinstall::removeIntegration $target]]
if {[fixtureRegistry values $apps] ne "NoRepair" || $message eq ""} {
    error "A modified registration was removed"
}
interp delete $child
puts BK_WINDOWS_PATH_OWNERSHIP_OK
