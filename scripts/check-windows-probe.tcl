# SPDX-License-Identifier: Apache-2.0
# Validate llvm-readobj --file-headers --coff-imports output for the selected
# UCRT toolchain smoke executable. This is not a general application allowlist.
if {$argc < 1 || $argc > 2} {error "usage: check-windows-probe.tcl readobj-report ?architecture?"}
set arch [expr {$argc == 2 ? [lindex $argv 1] : "x86_64"}]
set targets [dict create x86_64 {COFF-x86-64 AMD64 0x8664} i686 {COFF-i386 I386 0x14C} aarch64 {COFF-ARM64 ARM64 0xAA64} armv7 {COFF-ARM ARMNT 0x1C4}]
if {![dict exists $targets $arch]} {error "unsupported architecture: $arch"}
lassign [dict get $targets $arch] format machine code
set f [open [lindex $argv 0] r]
fconfigure $f -encoding utf-8
try {set report [read $f]} finally {close $f}
if {![regexp -line [format {^Format: %s\s*$} $format] $report] ||
    ![regexp -nocase -line [format {^\s*Machine: IMAGE_FILE_MACHINE_%s \(%s\)\s*$} $machine $code] $report]} {
    error "expected $arch COFF executable"
}
set imports {}
set inImport 0
set names 0
foreach line [split $report \n] {
    set line [string trim $line]
    if {$line eq "Import \{" || $line eq "DelayImport \{"} {
        if {$inImport} {error "nested import block"}
        set inImport 1
        set names 0
    } elseif {$inImport && $line eq "\}"} {
        if {$names != 1} {error "invalid import block"}
        set inImport 0
    } elseif {$inImport && [regexp {^Name: ([^[:space:]]+)$} $line -> dll]} {
        lappend imports [string tolower $dll]
        incr names
    }
}
if {$inImport || ![llength $imports]} {error "missing or incomplete import table"}
set ucrt 0
foreach dll $imports {
    if {$dll eq "ucrtbase.dll" || [regexp {^api-ms-win-crt-[a-z0-9-]+\.dll$} $dll]} {
        set ucrt 1
    } elseif {$dll ni {kernel32.dll kernelbase.dll ntdll.dll}} {
        error "unexpected smoke executable import: $dll"
    }
}
if {!$ucrt} {error "missing UCRT import"}
puts "$arch UCRT imports: [join [lsort -unique $imports] {, }]"
