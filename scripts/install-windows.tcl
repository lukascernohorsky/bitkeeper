# SPDX-License-Identifier: Apache-2.0
# Shared per-user installer for the bundled tclsh and Wish.
namespace eval ::bkinstall {
    variable root [file dirname [file normalize [info script]]]
}

source [file join $::bkinstall::root installer integration.tcl]

proc ::bkinstall::inventory {dir {mode --inventory}} {
    variable root
    set cmd [list [file join $root setup.exe] $mode [file nativename $dir]]
    try {
        set ch [open [linsert $cmd 0 |] r]
        try {
            fconfigure $ch -translation lf -encoding utf-8
            set data [read $ch]
        } finally {
            close $ch
        }
    } trap CHILDSTATUS {msg opts} {
        if {[lindex [dict get $opts -errorcode] 2] == 2} {
            error "Reparse point is not supported in $dir"
        }
        error "Cannot verify directory or read its files: $dir ($msg)"
    }
    return [split [string trimright $data "\n"] "\n"]
}

proc ::bkinstall::readText {path} {
    set ch [open $path r]
    try {
        fconfigure $ch -encoding utf-8 -translation auto
        return [read $ch]
    } finally { close $ch }
}

proc ::bkinstall::receipt {arch digest} {
    return [format {{"format":"BK-WINDOWS-INSTALL-1","architecture":"%s","payloadSha256":"%s"}} $arch $digest]
}

proc ::bkinstall::verify {dir installed} {
    set rows {}
    set digest ""
    set hasReceipt 0
    set files {}
    set dirs {}
    # Only use names enumerated on disk for copying, never paths from the ledger.
    foreach row [inventory $dir] {
        if {[regexp {^F\t([0-9a-f]{64})\t([^\t]+)$} $row -> hash name]} {
            if {$name eq "payload.tsv"} {set digest $hash; continue}
            if {$name eq ".bk-installed.json"} {
                if {!$installed} {error "Unexpected installation receipt"}
                set hasReceipt 1
                continue
            }
            lappend files $name
        } elseif {[regexp {^D\t([^\t]+)$} $row -> name]} {
            lappend dirs $name
        } else {error "Malformed inventory record"}
        lappend rows $row
    }
    if {$digest eq ""} {error "Missing payload.tsv in $dir"}
    set lines [split [string trimright [readText [file join $dir payload.tsv]] "\n"] "\n"]
    if {![regexp {^BK-WINDOWS-PAYLOAD\t1\t(x86_64|i686|aarch64)$} [lindex $lines 0] -> arch]} {
        error "Invalid payload ledger header"
    }
    if {[lsort $rows] ne [lsort [lrange $lines 1 end]]} {
        error "Payload inventory differs from delivered files: $dir"
    }
    foreach name {bk.exe runtime/bin/tclsh.exe runtime/bin/wish.exe runtime/version.txt gui/lib/helptool} {
        if {$name ni $files} {error "Required payload file missing: $name"}
    }
    if {$installed} {
        if {!$hasReceipt || [readText [file join $dir .bk-installed.json]] ne [receipt $arch $digest]} {
            error "Installation receipt does not match the payload: $dir"
        }
    } elseif {"install.tcl" ni $files || "setup.exe" ni $files || "installer/setup.tcl" ni $files} {
        error "Incomplete Tcl setup package"
    }
    return [dict create arch $arch digest $digest dirs $dirs files [linsert $files 0 payload.tsv]]
}

proc ::bkinstall::checkMachine {path arch} {
    set ch [open $path rb]
    try {
        if {[read $ch 2] ne "MZ"} {error "Invalid executable: $path"}
        seek $ch 60
        if {![binary scan [read $ch 4] iu offset]} {error "Missing PE offset"}
        seek $ch $offset
        if {[read $ch 4] ne "PE\x00\x00" || ![binary scan [read $ch 2] su machine] ||
            $machine != [dict get {x86_64 34404 i686 332 aarch64 43620} $arch]} {
            error "Expected $arch executable: $path"
        }
    } finally { close $ch }
}

proc ::bkinstall::probe {dir arch} {
    foreach name {bk.exe setup.exe runtime/bin/tclsh.exe runtime/bin/wish.exe} {
        checkMachine [file join $dir $name] $arch
    }
    set version [string trim [readText [file join $dir runtime version.txt]]]
    set tcl [file join $dir runtime bin tclsh.exe]
    if {![regexp {^[0-9]+\.[0-9]+\.[0-9]+$} $version] ||
        [exec -- $tcl << "puts \[info patchlevel\]\nexit 0\n"] ne $version} {
        error "Staged Tcl loader or version check failed"
    }
}

proc ::bkinstall::targetPath {path} {
    set path [string map [list \\ /] $path]
    if {![regexp {^[A-Za-z]:/} $path]} {error "Expected a local drive path"}
    set path [string trimright $path /]
    foreach part [lrange [split $path /] 1 end] {
        if {$part eq "" || [regexp {[<>:"|?*\x00-\x1f]|[. ]$} $part] ||
            [regexp -nocase {^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)} $part]} {
            error "Invalid installation directory name"
        }
    }
    if {[string length $path] <= 2} {error "Cannot manage a drive root"}
    inventory [file dirname $path] --check-directory
    return $path
}

# Never discard the failed tree or publish a changed backup during recovery.
# The caller holds the installation lock throughout this operation.
proc ::bkinstall::restorePrevious {target old prior activated failed} {
    set expected [dict get $prior digest]
    if {[dict get [verify $old 1] digest] ne $expected} {
        error "Backup contents changed"
    }
    if {$activated} {
        if {[file exists $failed]} {error "Recovery directory already exists"}
        file rename $target $failed
    }
    if {[file exists $target]} {error "Destination occupied during recovery"}
    file rename $old $target
    if {[dict get [verify $target 1] digest] ne $expected} {
        error "Restored installation failed verification"
    }
}

proc ::bkinstall::applyPackage {action destination {features {}}} {
    variable root
    if {$action ni {Install Update Uninstall}} {error "Invalid installation action"}
    set target [targetPath $destination]
    set a [string tolower [file normalize $root]]/
    set b [string tolower [file normalize $target]]/
    if {[string first $a $b] == 0 || [string first $b $a] == 0} {
        error "The extracted archive and installation must not overlap."
    }
    set lock $target.bk-install.lock
    set handle [open $lock {WRONLY CREAT EXCL}]
    set suffix [pid]-[clock clicks]
    set new $target.bk-new-$suffix
    set old $target.bk-old-$suffix
    set failed $target.bk-failed-$suffix
    set activated 0
    set staged 0
    set moved 0
    set warning ""
    try {
        if {$action eq "Install"} {
            if {[file exists $target]} {error "Destination already exists. Use Update."}
        } else {
            set prior [verify $target 1]
        }
        if {$action ne "Uninstall"} {
            set pkg [verify $root 0]
            set arch [dict get $pkg arch]
            if {$action eq "Update" && $arch ne [dict get $prior arch]} {
                error "Architecture changes require a separate installation."
            }
            if {[file exists $new]} {error "Unexpected staging directory"}
            file mkdir $new
            set staged 1
            foreach name [dict get $pkg dirs] {file mkdir [file join $new $name]}
            foreach name [dict get $pkg files] {
                file copy [file join $root $name] [file join $new $name]
            }
            set digest [dict get $pkg digest]
            if {[dict get [verify $new 0] digest] ne $digest} {error "Source changed during copy"}
            probe $new $arch
            set ch [open [file join $new .bk-installed.json] {WRONLY CREAT EXCL}]
            try {puts -nonewline $ch [receipt $arch $digest]} finally {close $ch}
            if {[dict get [verify $new 1] digest] ne $digest} {error "Staged package changed"}
        }
        if {$action ne "Install"} {
            if {[dict get [verify $target 1] digest] ne [dict get $prior digest]} {
                error "Installation changed during operation"
            }
            if {[file exists $old]} {error "Unexpected backup directory"}
            file rename $target $old
            set moved 1
        }
        if {$action ne "Uninstall"} {
            try {
                if {[file exists $target]} {error "Destination appeared during installation"}
                file rename $new $target
                if {$action eq "Update"} {
                    set staged 0
                    set activated 1
                    if {[dict get [verify $target 1] digest] ne $digest} {
                        error "Activated package changed"
                    }
                    probe $target $arch
                }
                if {$action eq "Install" && [llength $features]} {
                    try {
                        addIntegration $target $features
                    } on error {why details} {
                        file rename $target $new
                        return -options $details $why
                    }
                }
                set staged 0
            } on error {msg opts} {
                if {$moved} {
                    if {[catch {restorePrevious $target $old $prior $activated $failed} why]} {
                        error "$msg. Recovery failed ($why). Inspect $target and $old before retrying. Failed package path: $failed"
                    }
                    append msg ". Previous installation restored."
                    if {$activated} {append msg " Inspect failed package at $failed"}
                }
                return -options $opts $msg
            }
        }
        if {$action eq "Uninstall"} {
            try {
                set warning [removeIntegration $target]
            } on error {msg opts} {
                if {[file exists $target] || [catch {file rename $old $target}]} {
                    error "$msg. Restore previous installation from $old manually."
                }
                return -options $opts $msg
            }
        }
        if {$moved && [catch {
            if {[dict get [verify $old 1] digest] ne [dict get $prior digest]} {
                error "Backup contents changed"
            }
            file delete -force -- $old
        } why]} {
            append warning "\nInspect previous installation at $old before removal: $why"
        }
    } finally {
        try {
            if {$staged} {
                inventory $new
                file delete -force -- $new
            }
        } finally {
            close $handle
            file delete -- $lock
        }
    }
    return "BK_WINDOWS_INSTALL_OK action=$action destination=$target$warning"
}

if {[file normalize $argv0] eq [file normalize [info script]]} {
    if {[catch {
        set action Install
        set destination ""
        if {[llength $argv] % 2} {error "Expected -Action or -Destination with a value"}
        foreach {flag value} $argv {
            switch -- $flag {
                -Action {set action $value}
                -Destination {set destination $value}
                default {error "Unknown option: $flag"}
            }
        }
        if {$destination eq ""} {
            if {[lsearch -exact $argv -Destination] >= 0} {error "Empty destination"}
            set destination [file join $::env(LOCALAPPDATA) BitKeeper]
        }
        puts [::bkinstall::applyPackage $action $destination]
    } msg]} {
        puts stderr $msg
        exit 1
    }
}
