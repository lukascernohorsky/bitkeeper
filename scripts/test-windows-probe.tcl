# SPDX-License-Identifier: Apache-2.0
if {$argc != 1} {error "usage: test-windows-probe.tcl checker"}
set checker [file normalize [lindex $argv 0]]
set f [file tempfile report]
close $f
proc check {contents expected {arch x86_64}} {
    set f [open $::report w]
    try {puts $f $contents} finally {close $f}
    set failed [catch {exec [info nameofexecutable] $::checker $::report $arch} msg]
    if {$failed != $expected} {error "unexpected checker result: $msg"}
}
set header "Format: COFF-x86-64\nImageFileHeader \{\n  Machine: IMAGE_FILE_MACHINE_AMD64 (0x8664)\n\}"
set kernel "Import \{\n  Name: KERNEL32.dll\n  Symbol: GetCurrentProcessId (0)\n\}"
set ucrt "Import \{\n  Name: api-ms-win-crt-stdio-l1-1-0.dll\n\}"
try {
    check "$header\n$kernel\n$ucrt" 0
    check "$header\n$kernel\n[string map {api-ms-win-crt-stdio-l1-1-0.dll ucrtbase.dll} $ucrt]" 0
    check "$header\n$kernel" 1
    check "[string map {COFF-x86-64 COFF-ARM64} $header]\n$kernel\n$ucrt" 1
    foreach dll {msys-1.0.dll msys-2.0.dll cygwin1.dll msvcrt.dll libgcc_s_seh-1.dll} {
        check "$header\n$kernel\n$ucrt\nImport \{\n  Name: $dll\n\}" 1
        check "$header\n$kernel\n$ucrt\nDelayImport \{\n  Name: $dll\n\}" 1
    }
    check "$header\n$kernel\nImport \{\n  Name: ucrtbase.dll" 1
    check "$header\n$kernel\n$ucrt\nImport \{\n  Name: ucrtbase.dll\n  Name: cygwin1.dll\n\}" 1
    foreach {arch format machine code} {
        i686 COFF-i386 I386 0x14C
        aarch64 COFF-ARM64 ARM64 0xAA64
        armv7 COFF-ARM ARMNT 0x1C4
    } {
        set h "Format: $format\nImageFileHeader \{\n  Machine: IMAGE_FILE_MACHINE_$machine ($code)\n\}"
        check "$h\n$kernel\n$ucrt" 0 $arch
        check "$h\n$kernel\n$ucrt" 1 x86_64
        check "$header\n$kernel\n$ucrt" 1 $arch
        check "$h\n$kernel" 1 $arch
    }
    check "$header\n$kernel\n$ucrt" 1 unknown
    puts "Windows import checker fixtures passed"
} finally {file delete -- $report}
