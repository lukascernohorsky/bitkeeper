# SPDX-License-Identifier: Apache-2.0
# Generate build metadata in the current object directory.
if {$argc != 5} {error "usage: gen-bkver.tcl platform trial host compiler platform-script"}
lassign $argv platform trial host compiler probe
if {$platform eq ""} {
    if {$host eq "Windows_NT"} {
        error "Native Windows requires an explicit BK_TARGET_PLATFORM"
    }
    set env(CC_FOR_BUILD) $compiler
    set platform [exec sh $probe]
}
if {[info exists env(SOURCE_DATE_EPOCH)] && $env(SOURCE_DATE_EPOCH) ne ""} {
    set stamp $env(SOURCE_DATE_EPOCH)
    if {![regexp {^[0-9]+$} $stamp]} {error "Invalid SOURCE_DATE_EPOCH"}
    set stamp [string trimleft $stamp 0]
    if {$stamp eq ""} {set stamp 0}
    set dir /usr/src/bitkeeper
} else {
    set stamp [clock seconds]
    set dir [pwd]
}
# Preserve historical arithmetic trial expressions, not arbitrary C text.
if {![regexp {^[0-9]+(\*(WEEK|MONTH))?$} $trial]} {error "Invalid TRIAL"}
proc cquote {value} {
    set result \"
    binary scan [encoding convertto utf-8 $value] cu* bytes
    foreach b $bytes {
        if {$b >= 32 && $b <= 126 && $b != 34 && $b != 92 && $b != 63} {
            append result [format %c $b]
        } else {
            append result [format {\%03o} $b]
        }
    }
    append result \"
    return $result
}
set data [format {#include "sccs.h"
char *bk_platform = %s;
int test_release = %s;
time_t bk_build_timet = %s;
char *bk_build_dir = %s;
} [cquote $platform] $trial $stamp [cquote $dir]]
set target bkver.c
if {[file isfile $target]} {
    set f [open $target rb]
    try {set previous [read $f]} finally {close $f}
    if {$previous eq $data} {exit 0}
}
set f [file tempfile tmp [file join [pwd] bkver.tmp.XXXXXX]]
try {
    try {
        fconfigure $f -translation binary
        puts -nonewline $f $data
    } finally {close $f}
    file rename -force -- $tmp $target
} finally {
    file delete -- $tmp
}
