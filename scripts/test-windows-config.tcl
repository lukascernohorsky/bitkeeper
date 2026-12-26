# SPDX-License-Identifier: Apache-2.0
set scripts [file dirname [file normalize [info script]]]
set old [pwd]
set f [file tempfile work]
close $f
file delete $work
file mkdir $work
proc put {path value} {
    set f [open $path w]
    try {puts -nonewline $f $value} finally {close $f}
}
proc get {path} {
    set f [open $path r]
    try {return [read $f]} finally {close $f}
}
try {
    file mkdir [file join $work src]
    cd [file join $work src]
    set prefix [file join $work "deps with spaces"]
    file mkdir [file join $prefix include] [file join $prefix lib]
    foreach {archive header} {pcre2-8 pcre2.h lz4 lz4.h z zlib.h} {
        put [file join $prefix include $header] header
        put [file join $prefix lib lib$archive.a] archive
    }
    set tcl [info nameofexecutable]
    set gen [file join $scripts windows-config.tcl]
    exec $tcl $gen x86_64-w64-mingw32-clang $prefix conf.mk
    set before [get conf.mk]
    foreach expected [list "LEGACY_DIGEST_PROVIDER=cng" "-lbcrypt" "-D_WIN32_WINNT=0x0A00" "PCRE_SYSTEM=1" "ZLIB_SYSTEM=1" "deps with spaces" "-DPCRE2_STATIC" "BK_WINDRES = x86_64-w64-mingw32-windres"] {
        if {[string first $expected $before] < 0} {error "Missing $expected"}
    }
    foreach arch {aarch64 i686} {
        set compiler [file join $work "toolchain with spaces" $arch-w64-mingw32-clang.exe]
        set rc [file join $work "toolchain with spaces" $arch-w64-mingw32-windres.exe]
        exec $tcl $gen $compiler $prefix alternate.mk
        if {[string first "BK_WINDRES = $rc\n" [get alternate.mk]] < 0} {error "Wrong resource compiler for $arch"}
    }
    exec $tcl $gen i686-w64-mingw32-gcc $prefix alternate.mk
    if {[string first "BK_WINDRES = i686-w64-mingw32-windres\n" [get alternate.mk]] < 0} {error "Wrong GCC resource compiler"}
    set rc [file join $work "custom tools" custom-windres.exe]
    exec $tcl $gen clang $prefix alternate.mk $rc
    if {[string first "BK_WINDRES = $rc\n" [get alternate.mk]] < 0} {error "Explicit resource compiler ignored"}
    if {![catch {exec $tcl $gen clang $prefix conf.mk}]} {error "Missing resource compiler accepted"}
    if {![catch {exec $tcl $gen clang $prefix conf.mk {bad&rc}}]} {error "Unsafe resource compiler accepted"}
    if {[get conf.mk] ne $before} {error "Failed resource configuration overwrote output"}
    file delete [file join $prefix lib libz.a]
    if {![catch {exec $tcl $gen x86_64-w64-mingw32-clang $prefix conf.mk}]} {error "Missing archive accepted"}
    if {[get conf.mk] ne $before} {error "Failed configuration overwrote output"}
    set env(SOURCE_DATE_EPOCH) 000123
    exec $tcl [file join $scripts gen-version.tcl] version
    if {[get version] ne "@VERS\nnone\n@UTC\n19700101000203\n@TIME\n123\n@TAG\nnone\n@BUILD_USER\nreproducible@build\n"} {error "Wrong version metadata"}
    set before [get version]
    set env(SOURCE_DATE_EPOCH) invalid
    if {![catch {exec $tcl [file join $scripts gen-version.tcl] version}]} {error "Invalid epoch accepted"}
    if {[get version] ne $before} {error "Failed version generation overwrote output"}
    puts "Native Windows configuration and version fixtures passed"
} finally {
    cd $old
    file delete -force $work
}
