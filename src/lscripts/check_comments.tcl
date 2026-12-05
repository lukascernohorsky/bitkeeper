#!/usr/bin/env tclsh
#
# Tcl translation of check_comments.l
# Compares changeset comments between two repositories.

proc usage {prog} {
    puts stderr "usage: $prog repo [repo2]"
    exit 1
}

proc changeset_hashes {repo} {
    set mapping {}
    set output [exec bk changes {-nd:MD5KEY: :CHASH:} $repo]
    foreach line [split $output "\n"] {
        if {[regexp {^(\S+)\s+(\S+)} $line -> key hash]} {
            dict set mapping $key $hash
        }
    }
    return $mapping
}

if {![llength $argv]} {
    usage check_comments
}
set url1 [lindex $argv 0]
set hashes [changeset_hashes $url1]
if {[llength $argv] > 1} {
    set url2 [lindex $argv 1]
} else {
    if {[catch {exec bk root} root]} {
        usage check_comments
    }
    if {[file exists $url1]} {set url1 [file normalize $url1]}
    set url2 $root
}
set bad {}
dict for {key hash} [changeset_hashes $url2] {
    if {[dict exists $hashes $key] && [dict get $hashes $key] ne $hash} {
        lappend bad $key
    }
}
if {![llength $bad]} {exit 0}

puts [format "Found %d non matching comments:" [llength $bad]]
foreach key $bad {
    puts "Changeset $key"
    flush stdout
    foreach repo [list $url1 $url2] {
        catch {exec bk changes -r$key $repo >@ stdout 2>@ stderr}
    }
}
exit 1
