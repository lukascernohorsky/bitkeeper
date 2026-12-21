# SPDX-License-Identifier: Apache-2.0
# Per-user shell integration. Only a managed installation may opt in.
namespace eval ::bkinstall {
    variable owner {HKEY_CURRENT_USER\Software\BitKeeperSetup1}
    variable environment {HKEY_CURRENT_USER\Environment}
    variable apps {HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\BitKeeperNative}
    variable context {HKEY_CURRENT_USER\Software\Classes\Directory\shell\BitKeeperNative}
}

proc ::bkinstall::folder {which} {
    variable root
    set cmd [list [file join $root setup.exe] --$which]
    set ch [open [linsert $cmd 0 |] r]
    try {
        fconfigure $ch -encoding utf-8
        set path [read $ch]
    } finally {close $ch}
    if {[file pathtype $path] ne "absolute" || ![file isdirectory $path]} {
        error "Cannot locate Windows $which folder"
    }
    return $path
}

proc ::bkinstall::shortcuts {features} {
    set links {}
    if {"start" in $features} {
        set programs [folder programs]
        dict set links Terminal [file join $programs {BitKeeper Terminal.lnk}]
        dict set links Help [file join $programs {BitKeeper Help.lnk}]
    }
    if {"desktop" in $features} {
        dict set links Desktop [file join [folder desktop] {BitKeeper Terminal.lnk}]
    }
    return $links
}

proc ::bkinstall::entries {target features} {
    variable apps
    variable context
    set exe [file nativename [file join $target setup.exe]]
    set result {}
    if {"apps" in $features} {
        dict set result $apps [dict create DisplayName BitKeeper InstallLocation [file nativename $target] \
            DisplayIcon "$exe,0" UninstallString "\"$exe\" --remove" NoModify 1 NoRepair 1]
    }
    if {"explorer" in $features} {
        dict set result $context [dict create "" "Open BitKeeper Terminal here"]
        dict set result "$context\\command" [dict create "" "\"$exe\" --terminal \"%1\""]
    }
    return $result
}

proc ::bkinstall::bytes {path} {
    set ch [open $path rb]
    try {return [read $ch]} finally {close $ch}
}

proc ::bkinstall::hasKey {key} {
    return [expr {![catch {::tcl::registry values $key}]}]
}

# Preserve the original spelling. Normalize only for duplicate detection.
proc ::bkinstall::pathMatches {value native} {
    set matches {}
    set i 0
    foreach part [split $value {;}] {
        set part [string trim [string trim $part] {"}]
        set part [string map [list \\ /] [string trimright $part "\\/"]]
        if {[string equal -nocase $part [string map [list \\ /] $native]]} {
            lappend matches $i
        }
        incr i
    }
    return $matches
}

proc ::bkinstall::addIntegration {target features} {
    variable root
    variable owner
    variable environment
    if {![llength $features]} {return}
    if {[hasKey $owner]} {error "A Windows integration already exists for this user."}
    foreach item $features {
        if {$item ni {start desktop path explorer apps}} {error "Unknown integration option"}
    }
    set native [file nativename $target]
    if {[regexp {[;%]} $native]} {error "Use a folder without percent or semicolon for Windows integration."}
    set links [shortcuts $features]
    dict for {id path} $links {
        if {[file exists $path]} {error "Shortcut already exists: $path"}
    }
    set keys [entries $target $features]
    foreach key [dict keys $keys] {
        if {[hasKey $key]} {error "Existing Windows registration: $key"}
    }
    set reg ::tcl::registry
    $reg set $owner Location $native
    try {
        $reg set $owner Features $features
        dict for {id path} $links {
            if {$id eq "Help"} {
                set cmd bk.exe
                set arg helptool
            } else {
                set cmd setup.exe
                set arg --terminal
            }
            exec -- [file join $root setup.exe] --shortcut [file nativename $path] \
                [file nativename [file join $target $cmd]] $arg
            $reg set $owner $id [bytes $path] binary
        }
        dict for {key fields} $keys {
            dict for {name value} $fields {
                set type [expr {$name in {NoModify NoRepair} ? "dword" : "sz"}]
                $reg set $key $name $value $type
            }
        }
        if {"path" in $features} {
            set type expand_sz
            set original ""
            set exists [expr {[lsearch -nocase -exact [$reg values $environment] Path] >= 0}]
            if {$exists} {
                set original [$reg get $environment Path]
                set type [$reg type $environment Path]
                if {$type ni {sz expand_sz}} {error "Unsupported user PATH type"}
            }
            if {[llength [pathMatches $original $native]]} {return}
            set updated [expr {$original eq "" ? $native : "$original;$native"}]
            $reg set $owner PathType $type
            $reg set $owner HadPath $exists dword
            $reg set $owner Before $original
            $reg set $owner After $updated
            $reg set $environment Path $updated $type
            catch {$reg broadcast Environment -timeout 250}
        }
    } on error {msg opts} {
        if {[catch {removeIntegration $target} why]} {append msg "\nCheck Windows integration: $why"}
        return -options $opts $msg
    }
}

proc ::bkinstall::removeIntegration {target} {
    variable owner
    variable environment
    set reg ::tcl::registry
    set native [file nativename $target]
    if {![hasKey $owner] || ![string equal -nocase [$reg get $owner Location] $native]} {return ""}
    set features [$reg get $owner Features]
    set kept {}
    dict for {id path} [shortcuts $features] {
        if {![file exists $path]} {continue}
        if {[file type $path] eq "file" && ![catch {$reg get $owner $id} saved] && [bytes $path] eq $saved} {
            file delete -- $path
        } else {lappend kept $path}
    }
    set keys [entries $target $features]
    foreach key [lreverse [dict keys $keys]] {
        if {![hasKey $key]} {continue}
        dict for {name value} [dict get $keys $key] {
            set expected [expr {$name in {NoModify NoRepair} ? "dword" : "sz"}]
            if {![catch {$reg get $key $name} current] && $current eq $value &&
                [$reg type $key $name] eq $expected} {
                $reg delete $key $name
            }
        }
        if {![llength [$reg values $key]] && ![llength [$reg keys $key]]} {
            $reg delete $key
        } else {lappend kept $key}
    }
    if {![catch {$reg get $owner After} after] && ![catch {$reg get $environment Path} current]} {
        set type [$reg type $environment Path]
        # Older installations did not save PathType.
        set changedType [expr {"PathType" in [$reg values $owner] &&
            [$reg get $owner PathType] ne $type}]
        set changed 0
        if {$type ni {sz expand_sz} || $changedType} {
            lappend kept "user PATH (type changed)"
        } elseif {$current eq $after} {
            if {[$reg get $owner HadPath]} {
                $reg set $environment Path [$reg get $owner Before] $type
            } else {
                $reg delete $environment Path
            }
            set changed 1
        } else {
            set parts [split $current {;}]
            set matches [pathMatches $current $native]
            if {[llength $matches] == 1 && [lindex $parts [lindex $matches 0]] eq $native} {
                set index [lindex $matches 0]
                $reg set $environment Path [join [lreplace $parts $index $index] {;}] $type
                set changed 1
            } elseif {[llength $matches]} {
                lappend kept "user PATH (modified or duplicate entry)"
            }
        }
        if {$changed} {catch {$reg broadcast Environment -timeout 250}}
    }
    foreach name {Location Features Terminal Help Desktop Before After HadPath PathType} {
        if {$name in [$reg values $owner]} {$reg delete $owner $name}
    }
    if {![llength [$reg values $owner]] && ![llength [$reg keys $owner]]} {$reg delete $owner}
    if {[llength $kept]} {return "\nPreserved modified Windows entries: [join $kept {, }]"}
    return ""
}
