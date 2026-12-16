# SPDX-License-Identifier: Apache-2.0
# Merge verified private dependency prefixes for a Windows CLI build.
if {$argc != 4} {error "usage: stage-windows-deps.tcl sources.lock deps-root toolchain-key output"}
lassign $argv manifest root key output
set output [file normalize $output]
if {[file exists $output]} {error "Output prefix already exists: $output"}
proc readBytes {path} {
    set f [open $path rb]
    try {return [read $f]} finally {close $f}
}
set toolchain [readBytes $key]
if {$toolchain eq ""} {error "Empty toolchain key"}
set required [dict create libtommath {tommath.h libtommath.a} libtomcrypt {tomcrypt.h libtomcrypt.a} pcre2 {pcre2.h libpcre2-8.a} lz4 {lz4.h liblz4.a} zlib {zlib.h libz.a}]
set versions {}
foreach line [split [readBytes $manifest] \n] {
    lassign [split [string trimright $line \r] |] name version
    if {![dict exists $required $name]} {continue}
    if {![regexp {^[0-9]+(\.[0-9]+)+$} $version] || [dict exists $versions $name]} {
        error "Invalid or duplicate version for $name"
    }
    dict set versions $name $version
}
proc copyFile {source dest} {
    if {![file isfile $source] || ![file size $source]} {error "Missing or empty file: $source"}
    if {[file exists $dest]} {error "Dependency filename collision: $dest"}
    file copy -- $source $dest
}
file mkdir [file dirname $output]
set f [file tempfile tmp [file join [file dirname $output] .windows-deps.XXXXXX]]
close $f
file delete -- $tmp
try {
    file mkdir [file join $tmp include] [file join $tmp lib] [file join $tmp licenses]
    dict for {name files} $required {
        set version [dict get $versions $name]
        lassign $files header archive
        set src [file join $root $name-$version]
        if {[string trim [readBytes [file join $src .complete]]] ne $version ||
            [readBytes [file join $src .toolchain]] ne $toolchain} {
            error "Incomplete dependency or toolchain mismatch: $name"
        }
        copyFile [file join $src lib $archive] [file join $tmp lib $archive]
        set headers [glob -nocomplain -directory [file join $src include] *.h]
        foreach h $headers {copyFile $h [file join $tmp include [file tail $h]]}
        if {![file isfile [file join $src include $header]]} {error "Missing required header: $name/$header"}
        set notices [glob -nocomplain -directory [file join $src licenses $name] *]
        if {![llength $notices]} {error "Missing license notices: $name"}
        set lic [file join $tmp licenses $name]
        file mkdir $lic
        foreach notice $notices {copyFile $notice [file join $lic [file tail $notice]]}
    }
    copyFile $key [file join $tmp toolchain.txt]
    copyFile $manifest [file join $tmp sources.lock]
    if {[file exists $output]} {error "Output prefix already exists: $output"}
    file rename -- $tmp $output
} finally {file delete -force -- $tmp}
