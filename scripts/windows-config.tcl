# SPDX-License-Identifier: Apache-2.0
# Explicit native Windows configuration for a prebuilt dependency prefix.
# No shell, installed bk, package manager or implicit download.
if {$argc < 3 || $argc > 4} {error "usage: windows-config.tcl compiler dependency-prefix output ?resource-compiler?"}
lassign $argv compiler prefix output rc
if {$rc eq ""} {
    if {![regsub -- {-(clang|gcc)(\.exe)?$} $compiler {-windres\2} rc]} {
        error "Set BK_WINDOWS_RC for a compiler without a target-prefixed clang/gcc name"
    }
}
if {$prefix eq ""} {error "Set BK_WINDOWS_DEPS to the target dependency prefix"}
set prefix [file normalize $prefix]
# Make and command-shell metacharacters must not enter generated recipes.
foreach value [list $compiler $prefix $rc] {
    if {[regexp {[\r\n"#$%&|<>^!]} $value]} {error "Unsupported character in compiler, resource compiler or dependency path"}
}
if {$compiler eq ""} {error "Missing Windows compiler"}
set inc [file join $prefix include]
set lib [file join $prefix lib]
set data "# Generated native Windows configuration; do not edit.\n"
append data "CC = \"$compiler\" -DWINVER=0x0A00 -D_WIN32_WINNT=0x0A00\nexport CC\n"
append data "LD = \"$compiler\" -Wl,--stack,33554432\nexport LD\n"
append data "BK_WINDRES = $rc\n"
append data "RANLIB = llvm-ranlib\nAR = llvm-ar\n"
append data "XLIBS = -lws2_32 -lole32 -luuid -lpsapi -ladvapi32 -luser32 -lshell32\n"
foreach {name archive header} {
    PCRE pcre2-8 pcre2.h
    TOMCRYPT tomcrypt tomcrypt.h
    TOMMATH tommath tommath.h
    LZ4 lz4 lz4.h
    ZLIB z zlib.h
} {
    set h [file join $inc $header]
    set a [file join $lib lib$archive.a]
    foreach p [list $h $a] {
        if {![file isfile $p] || ![file size $p]} {error "Missing or empty dependency: $p"}
    }
    set flags "-I\"$inc\""
    if {$name eq "PCRE"} {append flags " -DPCRE2_STATIC"}
    append data "${name}_SYSTEM=1\n${name}_ORIGIN=external\n"
    append data "${name}_CPPFLAGS=$flags\n${name}_LDFLAGS=\"$a\"\n"
    append data "export ${name}_SYSTEM ${name}_CPPFLAGS ${name}_LDFLAGS\n"
}
set f [file tempfile tmp [file join [file dirname [file normalize $output]] .conf.XXXXXX]]
try {
    try {
        fconfigure $f -translation lf -encoding utf-8
        puts -nonewline $f $data
    } finally {close $f}
    file rename -force -- $tmp $output
} finally {file delete -- $tmp}
