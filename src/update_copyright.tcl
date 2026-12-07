#!/usr/bin/env tclsh
# Copyright 2016 BitMover, Inc
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

proc dateRange {file} {
    set years [lsort -integer -unique [regexp -all -inline {\d+} [exec bk prs -fhnd:Dy: -- $file]]]
    set ranges {}
    set first ""
    set last 0
    foreach year $years {
        if {$first ne "" && $year > $last + 1} {
            lappend ranges [expr {$first == $last ? $last : "$first-$last"}]
            set first ""
        }
        if {$first eq ""} { set first $year }
        set last $year
    }
    if {$first ne ""} {
        lappend ranges [expr {$first == $last ? $last : "$first-$last"}]
    }
    return [join $ranges ,]
}

set copyright {Copyright [0-9,-]+ BitMover, Inc}

try {
    set matches [exec bk -U grep -l $copyright]
} trap CHILDSTATUS {message options} {
    if {[lindex [dict get $options -errorcode] 2] != 1 ||
        $message ne "child process exited abnormally"} {
        return -options $options $message
    }
    exit 0
}

foreach file [lsort -unique [split $matches "\n"]] {
    if {$file eq ""} { continue }
    set years [dateRange $file]
    if {$years eq ""} { continue }
    set channel [open $file rb]
    try {
        set original [read $channel]
    } finally {
        close $channel
    }
    set updated [regsub -all $copyright $original "Copyright $years BitMover, Inc"]
    if {$updated eq $original} { continue }

    puts "$file: $years"
    exec bk edit -qS -- $file
    set channel [open $file wb]
    try {
        puts -nonewline $channel $updated
    } finally {
        close $channel
    }
}
