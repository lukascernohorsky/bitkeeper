#!/usr/bin/env tclsh
# Copyright 2015-2016 BitMover, Inc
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

namespace eval git2bk {}

proc git2bk::usage {channel} {
    puts $channel {Usage: git2bk.tcl [--branch BRANCH] [--skip GLOB] [--dry-run | --list-revs] [GIT_REPO [BK_REPO]]
Import the history reachable from BRANCH (default HEAD) into a new BK_REPO.
The default destination is GIT_REPO-bk. Source files are left untouched.
Use --skip repeatedly to omit paths and --dry-run to list revisions without writing.}
}

proc git2bk::parse {args} {
    set options [dict create branch HEAD skip {} preview 0 verbose 0]
    while {[llength $args]} {
        set arg [lindex $args 0]
        if {![string match -* $arg]} break
        set args [lrange $args 1 end]
        if {$arg eq "--"} break
        switch -glob -- $arg {
            --branch - --skip {
                if {![llength $args] || [lindex $args 0] eq ""} {
                    error "$arg requires a value"
                }
                set key [string range $arg 2 end]
                set value [lindex $args 0]
                set args [lrange $args 1 end]
            }
            --branch=* - --skip=* {
                set eq [string first = $arg]
                set key [string range $arg 2 [expr {$eq - 1}]]
                set value [string range $arg [expr {$eq + 1}] end]
                if {$value eq ""} { error "$key requires a value" }
            }
            --dry-run - --dryrun - --list-revs {
                dict set options preview 1
                continue
            }
            -v - --verbose {
                dict set options verbose 1
                continue
            }
            --all {
                # The full history is always imported.
                continue
            }
            default { error "unknown option: $arg" }
        }
        if {$key eq "skip"} {
            dict lappend options skip $value
        } else {
            dict set options $key $value
        }
    }
    if {[llength $args] > 2} { error "expected a Git source and an optional BitKeeper destination" }
    set source [file normalize [expr {[llength $args] ? [lindex $args 0] : [pwd]}]]
    set destination [expr {[llength $args] > 1 ? [lindex $args 1] : "${source}-bk"}]
    dict set options source $source
    dict set options destination [file normalize $destination]
    return $options
}

proc git2bk::readMarks {path} {
    set result {}
    set file [open $path r]
    try {
        while {[gets $file line] >= 0} {
            if {![regexp {^(:[0-9]+) (\S+)$} $line -> mark revision]} {
                error "invalid import mark in $path"
            }
            dict set result $mark $revision
        }
    } finally {
        close $file
    }
    return $result
}

proc git2bk::copyTags {source destination gitMarks bkMarks} {
    set revisions {}
    dict for {mark revision} [readMarks $bkMarks] {
        dict set revisions [dict get $gitMarks $mark] $revision
    }
    set refs [exec git -C $source for-each-ref \
        {--format=%(objectname) %(refname) %(*objectname)} refs/tags]
    set names {}
    foreach line [split $refs "\n"] {
        if {$line eq ""} continue
        lassign [split $line] object ref peeled
        if {$peeled ne ""} { set object $peeled }
        if {![dict exists $revisions $object]} continue

        set tag [string map {/ .} [string range $ref 10 end]]
        if {[regexp {^[0-9<>|\-]} $tag]} { set tag "git_$tag" }
        if {[dict exists $names $tag]} {
            error "Git tags [dict get $names $tag] and $ref both map to $tag"
        }
        dict set names $tag $ref
        exec bk --cd=$destination tag -r[dict get $revisions $object] -- $tag >@ stdout 2>@ stderr
    }
}

proc git2bk::import {options} {
    dict with options {}
    if {[regexp {^(?:[<>]|2>)} $branch]} { set branch "refs/heads/$branch" }
    set tip [exec git -C $source rev-parse --verify --end-of-options "${branch}^{commit}"]
    if {$preview} {
        puts [exec git -C $source rev-list --topo-order --reverse $tip --]
        return
    }

    if {![catch {file lstat $destination entry}]} {
        error "destination already exists: $destination"
    }
    set parent [file dirname $destination]
    if {![file isdirectory $parent]} { error "destination parent does not exist: $parent" }

    set lock "$destination.git2bk.lock"
    close [open $lock {WRONLY CREAT EXCL} 0600]
    try {
        set channel [file tempfile marker [file join $parent .git2bk-XXXXXX]]
        close $channel
        set stage "$marker.d"
        file mkdir $stage
        set repo [file join $stage repo]
        set stream [file join $stage stream]
        set gitMarks [file join $stage git.marks]
        set bkMarks [file join $stage bk.marks]

        exec git -C $source fast-export --no-renames --reencode=yes \
            --export-marks=$gitMarks $tip -- > $stream 2>@ stderr

        set flags [list [expr {$verbose ? "-v" : "-q"}] --export-marks=$bkMarks]
        foreach path [concat {BitKeeper/etc/config BitKeeper/etc/ignore BitKeeper/etc/gone} $skip] {
            lappend flags -x$path
        }
        exec bk fast-import {*}$flags $repo < $stream >@ stdout 2>@ stderr
        copyTags $source $repo [readMarks $gitMarks] $bkMarks
        exec bk --cd=$repo -r check -a >@ stdout 2>@ stderr

        if {![catch {file lstat $destination entry}]} {
            error "destination already exists: $destination"
        }
        file rename -- $repo $destination
    } finally {
        if {[info exists stage]} { file delete -force -- $stage }
        if {[info exists marker]} { file delete -- $marker }
        file delete -- $lock
    }
    puts "Imported BitKeeper repository into $destination"
}

if {$argv in {--help -h}} {
    git2bk::usage stdout
} elseif {[catch {git2bk::import [git2bk::parse {*}$argv]} message]} {
    puts stderr "git2bk: $message"
    exit 1
}
