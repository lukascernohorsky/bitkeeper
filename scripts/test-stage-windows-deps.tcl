# SPDX-License-Identifier: Apache-2.0
if {$argc != 1} {error "usage: test-stage-windows-deps.tcl staging-script"}
set tool [file normalize [lindex $argv 0]]
set tcl [info nameofexecutable]
proc put {path value} {
    file mkdir [file dirname $path]
    set f [open $path wb]
    try {puts -nonewline $f $value} finally {close $f}
}
set f [file tempfile work]
close $f
file delete -- $work
try {
    set root [file join $work "deps with spaces"]
    set key [file join $work key]
    put $key "target=x86_64-w64-windows-gnu\n"
    set manifest [file join $work sources.lock]
    set data ""
    foreach {name header archive} {libtommath tommath.h libtommath.a libtomcrypt tomcrypt.h libtomcrypt.a pcre2 pcre2.h libpcre2-8.a lz4 lz4.h liblz4.a zlib zlib.h libz.a} {
        append data "$name|1.2.3|unused|unused|unused\n"
        set src [file join $root $name-1.2.3]
        put [file join $src .complete] "1.2.3\n"
        file copy -- $key [file join $src .toolchain]
        put [file join $src include $header] header
        put [file join $src lib $archive] archive
        put [file join $src licenses $name LICENSE] notice
    }
    put $manifest $data
    set out [file join $work "staged prefix"]
    exec $tcl $tool $manifest $root $key $out
    foreach name {libtommath libtomcrypt pcre2 lz4 zlib} {
        if {![file isfile [file join $out licenses $name LICENSE]]} {error "Lost license: $name"}
    }
    if {[llength [glob -directory [file join $out lib] *.a]] != 5 ||
        [llength [glob -directory [file join $out include] *.h]] != 5} {error "Wrong staged libraries or headers"}
    if {![catch {exec $tcl $tool $manifest $root $key $out}]} {error "Existing output overwritten"}
    set bad [file join $work rejected]
    set z [file join $root zlib-1.2.3]
    put [file join $z .toolchain] wrong
    if {![catch {exec $tcl $tool $manifest $root $key $bad}] || [file exists $bad]} {error "Wrong toolchain accepted"}
    file copy -force -- $key [file join $z .toolchain]
    file delete -- [file join $z lib libz.a]
    if {![catch {exec $tcl $tool $manifest $root $key $bad}] || [file exists $bad]} {error "Missing archive accepted"}
    put [file join $z lib libz.a] archive
    put [file join $z include tommath.h] collision
    if {![catch {exec $tcl $tool $manifest $root $key $bad}] || [file exists $bad]} {error "Header collision accepted"}
    if {[llength [glob -nocomplain -directory $work .windows-deps.*]]} {error "Temporary prefix leaked"}
    puts "Windows dependency staging fixtures passed"
} finally {file delete -force -- $work}
