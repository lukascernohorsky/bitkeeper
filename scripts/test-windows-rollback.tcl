# SPDX-License-Identifier: Apache-2.0
# Run only against the disposable destination owned by test-windows-install.ps1.
if {[llength $argv] != 3} {error "Expected installer, destination and failure mode"}
lassign $argv installer dest mode
if {$mode ni {activation changed-backup}} {error "Unexpected failure mode"}
source $installer
set dest [::bkinstall::targetPath $dest]
set before [dict get [::bkinstall::verify $dest 1] digest]
set after [dict get [::bkinstall::verify $::bkinstall::root 0] digest]
if {$before eq $after} {error "Expected a distinct replacement"}
set injected 0
# Override only in this test interpreter. Run both real probes before
# simulating a failure specific to the final installation path.
rename ::bkinstall::probe ::bkinstall::realProbe
proc ::bkinstall::probe {dir arch} {
    realProbe $dir $arch
    if {$dir ne $::dest} {return}
    if {[dict get [verify $dir 1] digest] ne $::after} {error "Wrong active payload"}
    set backups [glob -directory [file dirname $dir] -tails -- "[file tail $dir].bk-old-*"]
    if {[llength $backups] != 1} {error "Expected one previous installation"}
    set ::backup [file join [file dirname $dir] [lindex $backups 0]]
    if {$::mode eq "changed-backup"} {
        set ch [open [file join $::backup preserve.txt] {WRONLY CREAT EXCL}]
        try {puts -nonewline $ch preserve} finally {close $ch}
    }
    set ::injected 1
    error "Injected activation failure"
}
if {![catch {::bkinstall::applyPackage Update $dest} message] || !$injected ||
    ![string match "Injected activation failure*" $message]} {
    error "Unexpected activation result: $message"
}
if {[file exists $dest.bk-install.lock]} {error "Leaked installation lock"}
if {$mode eq "activation"} {
    if {[file exists $backup] || [dict get [::bkinstall::verify $dest 1] digest] ne $before ||
        ![string match "*Previous installation restored.*" $message]} {
        error "Original installation was not restored: $message"
    }
} else {
    if {[string first $backup $message] < 0 ||
        ![string match "*Recovery failed*" $message] ||
        [::bkinstall::readText [file join $backup preserve.txt]] ne "preserve" ||
        [dict get [::bkinstall::verify $dest 1] digest] ne $after} {
        error "Changed backup was not preserved: $message"
    }
}
puts "BK_WINDOWS_ROLLBACK_OK mode=$mode"
