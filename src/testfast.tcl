#!/usr/bin/env tclsh
# Copyright 1997-2000,2016 BitMover, Inc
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

# For each SCCS file specified on stdin
#	copy the file to /tmp/SCCS/<file>
#	foreach rev in that file
#		sccs get the rev and check it into _TEST_SCCS_
#	Then check out all the revs with both tools and compare

proc shellQuote {value} {
    return "'[string map {' '\\''} $value]'"
}

proc emit {command} {
    if {$::debug || $::dryRun} {puts stderr $command}
    if {!$::dryRun} {puts $::runner $command}
}

proc compareRevisions {path silent prefix quiet} {
    set copy _SCCS_COPY
    set rebuilt _SCCS_TEST
    set path [file normalize $path]
    set source [shellQuote $path]
    if {!$quiet} {emit "echo ==== $source ===="}

    set sids [regexp -all -inline {\S+} [exec sids -p $path]]
    set sids [lreverse [lrange $sids 1 end]]
    set branches {}
    set first 1
    foreach {sid parent} $sids {
        if {[regexp {\d+\.\d+\.\d} $sid]} {
            lappend branches $sid $parent
            continue
        }
        set currentRelease [lindex [split $sid .] 0]
        if {$currentRelease ne [lindex [split $parent .] 0]} {
            set parent $currentRelease
        }
        set initial ""
        if {$first} {
            emit "/bin/rm -f SCCS/s.$copy $copy SCCS/s.$rebuilt $rebuilt"
            emit "cp $source SCCS/s.$copy"
            set initial -i
            set first 0
        } else {
            emit "get $silent -ger$parent $rebuilt"
        }
        emit "get $silent -kpr$sid $copy > $rebuilt"
        emit "prs -I$sid $copy > .comment"
        emit "delta $silent $initial -I.comment $rebuilt"
    }
    foreach {sid parent} $branches {
        emit "get $silent -ger$parent $rebuilt"
        emit "get $silent -kpr$sid $copy > $rebuilt"
        emit "prs -I$sid $copy > .comment"
        emit "delta $silent -I.comment $rebuilt"
    }
    foreach {sid parent} $sids {
        emit "${prefix}get $silent -k -p -r$sid SCCS/s.$rebuilt > $rebuilt"
        emit "get -k -p $silent -r$sid SCCS/s.$copy > $copy"
        emit "diff $rebuilt $copy > .comparison"
        emit "if \[ -s .comparison \]; then echo $source $sid; fi"
    }
}

array set flags {-v 0 -sh 0 -sccs 0 -cssc 0 -strace 0 -speedshop 0 -x 0 -d 0 -n 0 -quiet 0}
while {[llength $argv] && [string match -* [lindex $argv 0]]} {
    set flag [lindex $argv 0]
    set argv [lrange $argv 1 end]
    if {$flag eq "--"} {break}
    if {![info exists flags($flag)]} {
        puts stderr "unknown option: $flag"
        exit 1
    }
    set flags($flag) 1
}

set env(PATH) "[pwd]:$env(PATH)"
set silent [expr {$flags(-v) ? "" : "-s"}]
set shell [expr {$flags(-sh) ? "sh" : "sccssh"}]
set prefix ""
if {$flags(-sccs)} {set prefix "/usr/sccs/"}
if {$flags(-cssc)} {set prefix "/usr/cssc/"}
set debug $flags(-d)
set dryRun $flags(-n)

set scratch [file tempfile dir]
close $scratch
file delete $dir
file mkdir [file join $dir SCCS]
set command [list $shell]
if {$flags(-x)} {
    lappend command -x
}
if {$flags(-speedshop) && !$flags(-x)} {
    set command [linsert $command 0 ssrun -ideal]
} elseif {$flags(-strace)} {
    set command [linsert $command 0 strace -o XXX]
}

try {
    if {!$dryRun} {set runner [open "|$command" w]}
    emit "cd [shellQuote $dir]"
    set inputs $argv
    if {![llength $inputs]} {set inputs {-}}
    foreach input $inputs {
        set channel [expr {$input eq "-" ? "stdin" : [open $input r]}]
        try {
            while {[gets $channel path] >= 0} {
                compareRevisions $path $silent $prefix $flags(-quiet)
            }
        } finally {
            if {$channel ne "stdin"} {close $channel}
        }
    }
} finally {
    try {
        if {[info exists runner]} {close $runner}
    } finally {
        file delete -force $dir
    }
}
