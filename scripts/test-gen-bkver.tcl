# SPDX-License-Identifier: Apache-2.0
set generator [file normalize [lindex $argv 0]]
set old [pwd]
set f [file tempfile dir]
close $f
file delete $dir
file mkdir $dir
proc generate {platform trial} {
    exec [info nameofexecutable] $::generator $platform $trial Windows_NT nonexistent nonexistent
}
proc content {} {
    set f [open bkver.c rb]
    try {return [read $f]} finally {close $f}
}
try {
    cd $dir
    set env(SOURCE_DATE_EPOCH) 000123
    generate test-platform 3*WEEK
    set expected {#include "sccs.h"
char *bk_platform = "test-platform";
int test_release = 3*WEEK;
time_t bk_build_timet = 123;
char *bk_build_dir = "/usr/src/bitkeeper";
}
    if {[content] ne $expected} {error "unexpected metadata"}
    file mtime bkver.c 100
    generate test-platform 3*WEEK
    if {[file mtime bkver.c] != 100} {error "unchanged output rewritten"}
    set env(SOURCE_DATE_EPOCH) 000
    generate {a"b\c} 0
    if {[string first {a\042b\134c} [content]] < 0 || [string first {bk_build_timet = 0;} [content]] < 0} {error "escaping or zero epoch failed"}
    set before [content]
    set env(SOURCE_DATE_EPOCH) invalid
    if {![catch {generate test 0}] || [content] ne $before} {error "invalid epoch accepted"}
    set env(SOURCE_DATE_EPOCH) 1
    if {![catch {generate {} 0}]} {error "missing Windows target accepted"}
    if {![catch {generate test {0; bad}}]} {error "invalid trial accepted"}
    puts "Build metadata fixtures passed"
} finally {
    cd $old
    file delete -force $dir
}
