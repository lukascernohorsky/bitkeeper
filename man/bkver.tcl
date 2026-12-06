#!/usr/bin/env tclsh

proc main {} {
    set bk bk
    foreach candidate {../src/bk ../src/bk.exe} {
        if {[file executable $candidate]} {
            set bk $candidate
            break
        }
    }
    set bkver [exec $bk version -s 2>@ stderr]

    if {[regexp {^(\d\d\d\d)(\d\d)(\d\d)} $bkver -> y m d]} {
        set bkver "$y-$m-$d"
    }

    puts $bkver
}

main
