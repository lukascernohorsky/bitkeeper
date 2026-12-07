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

namespace eval git2bk {
    variable systemFiles {BitKeeper/etc/config BitKeeper/etc/ignore BitKeeper/etc/gone}
}

proc git2bk::usage {channel} {
    puts $channel {Usage: git2bk.tcl [OPTIONS] [GIT_REPO [BK_REPO]]
Import the history reachable from --branch BRANCH (default HEAD).
The default destination is GIT_REPO-bk. Full-history imports append first-parent updates.
  --skip GLOB            Omit matching paths (repeatable)
  --all                  Import full history, even with tag filters
  --tagged               Import only snapshots at matching tags
  --tag REGEXP           Include matching tags (repeatable, implies --tagged for a new repository)
  --tagskip REGEXP       Exclude matching tags (repeatable, implies --tagged for a new repository)
  --verify[=N]           Compare every Nth imported tree with Git (default 1)
  --resume-from COMMIT   Verify the existing repository against this Git commit
  --dry-run, --list-revs  List revisions without writing}
}

proc git2bk::parse {args} {
    set options [dict create branch HEAD mode {} skip {} tag {} tagskip {} verify 0 resume-from {} preview 0 verbose 0]
    while {[llength $args]} {
        set arg [lindex $args 0]
        if {![string match -* $arg]} break
        set args [lrange $args 1 end]
        if {$arg eq "--"} break
        switch -glob -- $arg {
            --branch - --skip - --tag - --tagskip - --resume-from {
                if {![llength $args] || [lindex $args 0] eq ""} {
                    error "$arg requires a value"
                }
                set key [string range $arg 2 end]
                set value [lindex $args 0]
                set args [lrange $args 1 end]
            }
            --branch=* - --skip=* - --tag=* - --tagskip=* - --resume-from=* {
                set eq [string first = $arg]
                set key [string range $arg 2 [expr {$eq - 1}]]
                set value [string range $arg [expr {$eq + 1}] end]
                if {$value eq ""} { error "$key requires a value" }
            }
            --verify - --verify=* {
                set count [expr {$arg eq "--verify" ? 1 : [string range $arg 9 end]}]
                if {![string is entier -strict $count] || $count < 1} {
                    error "--verify requires a positive integer"
                }
                dict set options verify $count
                continue
            }
            --dry-run - --dryrun - --list-revs {
                dict set options preview 1
                continue
            }
            -v - --verbose {
                dict set options verbose 1
                continue
            }
            --all - --tagged {
                dict set options mode [string range $arg 2 end]
                continue
            }
            default { error "unknown option: $arg" }
        }
        if {$key in {tag tagskip}} { regexp -- $value "" }
        if {$key in {skip tag tagskip}} {
            dict lappend options $key $value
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

proc git2bk::matches {patterns name} {
    foreach pattern $patterns {
        if {[regexp -- $pattern $name]} { return 1 }
    }
    return 0
}

proc git2bk::selection {options state} {
    dict with options {}
    if {$state eq ""} {
        if {$mode eq ""} {
            set mode [expr {[llength $tag] || [llength $tagskip] ? "tagged" : "all"}]
        }
    } else {
        set previousMode all
        if {[dict exists $state mode]} { set previousMode [dict get $state mode] }
        if {$mode ne "" && $mode ne $previousMode} {
            error "the BitKeeper destination was imported in --$previousMode mode"
        }
        set mode $previousMode
        if {$mode eq "tagged" && $tag eq "" && $tagskip eq ""} {
            set tag [dict get $state tag]
            set tagskip [dict get $state tagskip]
        }
    }
    return [list $mode $tag $tagskip]
}

proc git2bk::tagRefs {source include exclude} {
    set refs [exec git -C $source for-each-ref \
        {--format=%(objectname) %(refname) %(*objectname)} refs/tags]
    set tags {}
    foreach line [split $refs "\n"] {
        if {$line eq ""} continue
        lassign [split $line] object ref peeled
        if {$peeled ne ""} { set object $peeled }

        set name [string range $ref 10 end]
        if {([llength $include] && ![matches $include $name]) || [matches $exclude $name]} {
            continue
        }
        dict set tags $name $object
    }
    return $tags
}

proc git2bk::taggedHistory {source tip before tags} {
    set tagged {}
    foreach sha [dict values $tags] { dict set tagged $sha 1 }
    set range $tip
    set scores {}
    if {$before ne ""} {
        set range "$before..$tip"
        dict set scores $before 0
    }

    # The legacy importer prefers a path with more tagged revisions. Git
    # returns parents before children, so find that path in one pass.
    set pathParents {}
    set graph [exec git -C $source rev-list --topo-order --reverse --parents $range --]
    foreach line [split $graph "\n"] {
        if {$line eq ""} continue
        set parents [lassign [split $line] commit]
        set parent ""
        set score -1
        foreach candidate $parents {
            if {[dict exists $scores $candidate] && [dict get $scores $candidate] > $score} {
                set parent $candidate
                set score [dict get $scores $candidate]
            }
        }
        if {$before ne "" && $score < 0} continue
        dict set scores $commit [expr {max(0, $score) + ([dict exists $tagged $commit] ? 100 : 1)}]
        dict set pathParents $commit $parent
    }
    if {![dict exists $scores $tip]} {
        error "the previous Git commit is not an ancestor of the selected branch"
    }

    set history {}
    for {set commit $tip} {$commit ne $before} {set commit [dict get $pathParents $commit]} {
        if {[dict exists $tagged $commit]} { lappend history $commit }
    }
    return [lreverse $history]
}

proc git2bk::copyTags {destination revisions tags} {
    set names {}
    set changed 0
    dict for {name object} $tags {
        if {![dict exists $revisions $object]} continue
        set tag [string map {/ .} $name]
        if {$tag eq "&" || [regexp {^[0-9<>|\-]} $tag]} { set tag "git_$tag" }
        if {[dict exists $names $tag]} {
            error "Git tags [dict get $names $tag] and $name both map to $tag"
        }
        dict set names $tag $name
        set revision [dict get $revisions $object]
        try {
            set existing [exec bk --cd=$destination prs -hr$tag -d:REV: ChangeSet]
        } trap CHILDSTATUS {message details} {
            if {[lindex [dict get $details -errorcode] 2] != 1 ||
                $message ne "child process exited abnormally"} {
                return -options $details $message
            }
            set existing ""
        }
        if {$existing eq $revision} continue
        if {$existing ne ""} { error "existing BitKeeper tag $tag points to $existing" }
        exec bk --cd=$destination tag -r$revision -- $tag >@ stdout 2>@ stderr
        set changed 1
    }
    return $changed
}

proc git2bk::tree {source revision skip} {
    variable systemFiles
    set result {}
    set entries [exec -keepnewline git -C $source ls-tree -rz $revision]
    foreach entry [split $entries "\0"] {
        if {$entry eq ""} continue
        if {![regexp {^([0-9]+) (?:blob|commit) ([0-9a-f]+)\t(.*)$} $entry -> mode object path]} {
            error "could not read Git tree entry"
        }
        if {$path in $systemFiles} continue
        set excluded 0
        foreach pattern $skip {
            # Prefix both arguments so Tcl exec passes leading redirection characters literally.
            if {![catch {exec bk glob ./$pattern ./$path} output details]} {
                set excluded 1
                break
            }
            if {[lindex [dict get $details -errorcode] 0] ne "CHILDSTATUS" ||
                [lindex [dict get $details -errorcode] 2] != 1 ||
                ![string match "No match.*" $output]} {
                error $output
            }
        }
        if {!$excluded} { dict set result $path [list $mode $object] }
    }
    return $result
}

proc git2bk::verifyFiles {source directory tree {subdir ""}} {
    variable systemFiles
    set verified {}
    foreach name [glob -nocomplain -tails -directory $directory -- * .*] {
        if {$name in {. ..}} continue
        set file [file join $directory $name]
        set path [expr {$subdir eq "" ? $name : "$subdir/$name"}]
        if {$path in $systemFiles || $path in {BitKeeper/etc/collapsed BitKeeper/deleted}} continue
        file lstat $file stat
        if {$stat(type) eq "directory"} {
            set verified [concat $verified [verifyFiles $source $file $tree $path]]
            continue
        }
        if {![dict exists $tree $path]} {
            # Export also includes metadata generated by BitKeeper itself.
            if {[string match BitKeeper/* $path]} continue
            error "unexpected BitKeeper file: $path"
        }
        lassign [dict get $tree $path] mode object
        if {$stat(type) eq "link" && $mode eq "120000"} {
            set actual [file readlink $file]
            set expected [exec -keepnewline git -C $source cat-file blob $object]
        } elseif {$stat(type) eq "file" && $mode in {100644 100755}} {
            if {$::tcl_platform(platform) eq "unix" &&
                !!($stat(mode) & 0100) != ($mode eq "100755")} {
                error "executable bit differs: $path"
            }
            set actual [exec git -C $source hash-object --no-filters -- $file]
            set expected $object
        } else {
            error "file type differs: $path (Git mode $mode, BitKeeper $stat(type))"
        }
        if {$actual ne $expected} { error "file contents differ: $path" }
        lappend verified $path
    }
    return $verified
}

proc git2bk::verifyTree {source sha repo revision skip stage} {
    set snapshot [file join $stage snapshot]
    try {
        set tree [tree $source $sha $skip]
        exec bk --cd=$repo export -atplain -kr$revision $snapshot
        foreach path [verifyFiles $source $snapshot $tree] { dict unset tree $path }
        if {[dict size $tree]} { error "missing BitKeeper file: [lindex [dict keys $tree] 0]" }
    } on error {message} {
        error "verification of Git $sha against BitKeeper $revision failed: $message"
    } finally {
        file delete -force -- $snapshot
    }
}

proc git2bk::verifyHistory {source repo revisions history interval skip stage} {
    if {!$interval} return
    set index 0
    set total [llength $history]
    foreach sha $history {
        incr index
        if {$index % $interval && $index != $total} continue
        verifyTree $source $sha $repo [dict get $revisions $sha] $skip $stage
    }
}

proc git2bk::checkpoint {destination} {
    exec bk --cd=$destination changes -r+ -nd:KEY:
}

proc git2bk::saveState {file state} {
    set channel [file tempfile tmp [file join [file dirname $file] .git2bk-XXXXXX]]
    try {
        try {
            puts $channel $state
        } finally {
            close $channel
        }
        file rename -force -- $tmp $file
    } finally {
        file delete -- $tmp
    }
}

proc git2bk::loadState {file key} {
    # A previous invocation may have stopped after pushing the staged changes.
    foreach candidate [list $file.pending $file] {
        if {![file isfile $candidate]} continue
        set channel [open $candidate r]
        try {
            set state [string trimright [read $channel] "\n"]
        } finally {
            close $channel
        }
        if {[dict get $state key] eq $key} {
            if {$candidate eq "$file.pending"} { file rename -force -- $candidate $file }
            return $state
        }
    }
    if {[file exists $file] || [file exists $file.pending]} {
        error "the BitKeeper destination has diverged from its last import"
    }
    return {}
}

proc git2bk::renamedPaths {source before sha previous current} {
    if {$before eq ""} { return {} }
    set changes [exec -keepnewline git -C $source diff-tree --no-commit-id \
        -r -M --diff-filter=R --name-status -z $before $sha --]
    set result {}
    foreach {status from to} [lrange [split $changes "\0"] 0 end-1] {
        if {[dict exists $previous $from] && [dict exists $current $to]} {
            checkPath $from
            checkPath $to
            dict set result $from $to
        }
    }
    return $result
}

proc git2bk::applyRenames {bk repo renames stage} {
    set deferred {}
    set moveDir [file tail $stage].moves
    dict for {from to} $renames {
        set path [file join $repo $to]
        set parent [file dirname $path]
        set blocked [file isdirectory $path]
        while {!$blocked && $parent ne $repo} {
            if {![catch {file lstat $parent stat}] && $stat(type) ne "directory"} {
                set blocked 1
            }
            set parent [file dirname $parent]
        }
        if {$blocked} {
            # Move the source aside if it or another pending rename still
            # occupies a directory needed by the destination.
            set temp "$moveDir/[dict size $deferred]"
            file mkdir [file join $repo $moveDir]
            exec {*}$bk mv -- ./$from ./$temp
            dict set deferred $temp $to
        } else {
            file mkdir [file dirname $path]
            exec {*}$bk mv -- ./$from ./$to
        }
    }
    dict for {temp to} $deferred {
        set path [file join $repo $to]
        if {[file isdirectory $path]} { file delete -- $path }
        file mkdir [file dirname $path]
        exec {*}$bk mv -- ./$temp ./$to
    }
}

proc git2bk::checkIn {bk path file mode comments stage} {
    try {
        exec {*}$bk ci -qal -Y$comments -- ./$path
    } trap CHILDSTATUS {message details} {
        if {$mode ni {100644 100755} ||
            ![string match "*: file format is ascii, delta is binary.  Unsupported operation.*" $message]} {
            return -options $details $message
        }
        # The existing weave cannot accept a binary delta. Keep the old
        # versions under their original key and start a binary file at this path.
        set replacement [file join $stage replacement]
        file rename -- $file $replacement
        exec {*}$bk rm -f -- ./$path
        file mkdir [file dirname $file]
        file rename -- $replacement $file
        exec {*}$bk ci -qil -Y$comments -- ./$path
        return 1
    }
    return 0
}

proc git2bk::stageCommit {source before sha repo previous current stage} {
    set comments [file join $stage comments]
    exec git -C $source log -1 --format=%B $sha -- > $comments
    set info [exec git -C $source log -1 --format={%ae%x09%cI} $sha --]
    lassign [split $info "\t"] author date
    lassign [split $author @] user host
    if {$user eq ""} {set user git}
    if {$host eq ""} {set host git}
    set date [string map {T " "} $date]
    set bk [list bk --cd=$repo -?BK_USER=$user -?BK_HOST=$host "-?BK_DATE_TIME_ZONE=$date"]
    set renames [renamedPaths $source $before $sha $previous $current]
    dict for {path old} $previous {
        if {[dict exists $renames $path]} continue
        if {![dict exists $current $path] ||
            ([lindex $old 0] eq "120000") != ([lindex [dict get $current $path] 0] eq "120000")} {
            checkPath $path
            exec {*}$bk rm -- ./$path
        }
    }
    applyRenames $bk $repo $renames $stage
    dict for {from to} $renames {
        dict set previous $to [dict get $previous $from]
        dict unset previous $from
    }
    dict for {path entry} $current {
        if {[dict exists $previous $path] && [dict get $previous $path] eq $entry} continue
        checkPath $path
        lassign $entry mode object
        set file [file join $repo $path]
        file mkdir [file dirname $file]
        if {![catch {file lstat $file stat}]} {
            if {$stat(type) eq "directory"} { error "cannot replace a directory with $path" }
            file delete -- $file
        }
        switch -- $mode {
            100644 - 100755 {
                exec git -C $source cat-file blob $object > $file
                if {$::tcl_platform(platform) eq "unix"} {
                    file attributes $file -permissions [format %04o [expr {$mode eq "100755" ? 0755 : 0644}]]
                }
            }
            120000 {
                set target [exec -keepnewline git -C $source cat-file blob $object]
                if {[catch {file link -symbolic $file $target}]} {
                    # Tcl requires an existing target. Git also permits dangling links.
                    exec sh -c {ln -s -- "${1#x}" "$2"} sh x$target $file
                }
            }
            default { error "unsupported Git mode $mode for $path" }
        }
        set replaced [checkIn $bk $path $file $mode $comments $stage]
        if {!$replaced && $mode in {100644 100755} && [dict exists $previous $path]} {
            set oldMode [lindex [dict get $previous $path] 0]
            if {$oldMode in {100644 100755} && $mode ne $oldMode} {
                set permissions [format %04o [expr {$mode eq "100755" ? 0755 : 0644}]]
                exec {*}$bk chmod $permissions ./$path
            }
        }
    }
    set channel [open $comments a]
    puts $channel "GIT: $sha"
    close $channel
    exec {*}$bk commit -q -F -Y$comments
    exec bk --cd=$repo changes -r+ -nd:REV:
}

proc git2bk::checkPath {path} {
    set parts [split [string tolower $path] /]
    if {[file pathtype $path] ne "relative" ||
        ($::tcl_platform(platform) eq "windows" && [string first "\\" $path] >= 0) ||
        [lindex $parts 0] in {.bk bitkeeper changeset} ||
        "sccs" in $parts || "." in $parts || ".." in $parts ||
        ".git" in $parts} {
        error "cannot update reserved BitKeeper path: $path"
    }
}

proc git2bk::appendHistory {source repo before history skip stage revisions verbose} {
    upvar 1 $revisions mapped
    set old {}
    if {$before ne ""} { set old [tree $source $before $skip] }
    foreach sha $history {
        if {$verbose} { puts stderr "Importing Git commit $sha" }
        set new [tree $source $sha $skip]
        dict set mapped $sha [stageCommit $source $before $sha $repo $old $new $stage]
        set old $new
        set before $sha
    }
}

proc git2bk::update {source destination tip options repo stage} {
    dict with options {}
    set file [file join $destination BitKeeper log git2bk]
    if {![file isdirectory [file dirname $file]] || [exec bk --cd=$destination root] ne $destination} {
        error "destination already exists and is not a standalone BitKeeper repository: $destination"
    }
    set key [checkpoint $destination]
    set saved [loadState $file $key]
    lassign [selection $options $saved] mode tag tagskip
    set state $saved
    if {$state eq ""} {
        set previous ${resume-from}
        if {$previous eq ""} {
            regexp -line {^GIT: ([0-9a-f]+)$} \
                [exec bk --cd=$destination changes -r+ -nd:C:] -> previous
        }
        if {$previous eq ""} { error "no previous import recorded; specify --resume-from COMMIT" }
        if {[regexp {^(?:[<>]|2>)} $previous]} { error "invalid --resume-from revision" }
        set previous [exec git -C $source rev-parse --verify --end-of-options "${previous}^{commit}"]
        set revision [exec bk --cd=$destination changes -r+ -nd:REV:]
        verifyTree $source $previous $destination $revision $skip $stage
        set state [dict create tip $previous key $key skip $skip revisions [dict create $previous $revision]]
    } elseif {${resume-from} ne ""} {
        error "a previous import is already recorded"
    }
    dict set state mode $mode
    if {$mode eq "tagged"} {
        dict set state tag $tag
        dict set state tagskip $tagskip
    }
    if {$skip eq ""} { set skip [dict get $state skip] }
    if {$skip ne [dict get $state skip]} { error "--skip must match the previous import" }

    set previous [dict get $state tip]
    set revisions [dict get $state revisions]
    set tags [tagRefs $source $tag $tagskip]
    if {$mode eq "tagged"} {
        set history [taggedHistory $source $tip $previous $tags]
    } else {
        set history [split [exec git -C $source rev-list --first-parent --reverse "$previous..$tip" --] "\n"]
        if {$tip ne $previous && (![llength $history] ||
            [exec git -C $source rev-parse "[lindex $history 0]^1"] ne $previous)} {
            error "the previous Git commit is not on the selected first-parent history"
        }
    }
    if {[exec bk --cd=$destination sfiles -cg] ne "" ||
        [exec bk --cd=$destination sfiles -g -p] ne ""} {
        error "the BitKeeper destination has uncommitted changes"
    }

    exec bk -?BK_CONFIG=checkout:edit! clone -q $destination $repo
    if {[checkpoint $repo] ne $key} { error "the BitKeeper destination changed during import" }
    appendHistory $source $repo $previous $history $skip $stage revisions $verbose
    set verifyRevs [expr {[llength $history] ? $history : [list $previous]}]
    verifyHistory $source $repo $revisions $verifyRevs $verify $skip $stage
    set tagsChanged [copyTags $repo $revisions $tags]
    if {[llength $history] || $tagsChanged} {
        exec bk --cd=$repo -r check -a >@ stdout 2>@ stderr
        if {[checkpoint $destination] ne $key} {
            error "the BitKeeper destination changed during import"
        }
        if {[llength $history]} {
            if {![file exists $file]} { saveState $file $state }
            dict set state tip [lindex $history end]
            dict set state key [checkpoint $repo]
            dict set state revisions $revisions
            saveState $file.pending $state
        }
        exec bk --cd=$repo push -q $destination >@ stdout 2>@ stderr
        if {[llength $history]} { file rename -force -- $file.pending $file }
        puts "Updated BitKeeper repository at $destination"
    } else {
        puts "BitKeeper repository is up to date at $destination"
    }
    if {![llength $history] && $state ne $saved} { saveState $file $state }
}

proc git2bk::import {options} {
    variable systemFiles
    dict with options {}
    if {[regexp {^(?:[<>]|2>)} $branch]} { set branch "refs/heads/$branch" }
    set tip [exec git -C $source rev-parse --verify --end-of-options "${branch}^{commit}"]
    lassign [selection $options {}] mode tag tagskip
    if {$preview} {
        if {$mode eq "tagged"} {
            set history [taggedHistory $source $tip "" [tagRefs $source $tag $tagskip]]
            if {[llength $history]} { puts [join $history "\n"] }
        } else {
            puts [exec git -C $source rev-list --topo-order --reverse $tip --]
        }
        return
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
        if {![catch {file lstat $destination entry}]} {
            update $source $destination $tip $options $repo $stage
            return
        }
        if {${resume-from} ne ""} { error "--resume-from requires an existing BitKeeper destination" }
        set tags [tagRefs $source $tag $tagskip]
        set revisions {}
        if {$mode eq "tagged"} {
            set history [taggedHistory $source $tip "" $tags]
            if {![llength $history]} { error "no matching Git tags in the selected history" }
            exec bk -?BK_CONFIG=checkout:edit! "-?BK_DATE_TIME_ZONE=1970-01-02 00:00:00+00:00" \
                setup -f $repo
            appendHistory $source $repo "" $history $skip $stage revisions $verbose
            set tip [lindex $history end]
        } else {
            set stream [file join $stage stream]
            set gitMarks [file join $stage git.marks]
            set bkMarks [file join $stage bk.marks]

            exec git -C $source fast-export --no-renames --reencode=yes \
                --export-marks=$gitMarks $tip -- > $stream 2>@ stderr

            set flags [list [expr {$verbose ? "-v" : "-q"}] --export-marks=$bkMarks]
            foreach path [concat $systemFiles $skip] {
                lappend flags -x$path
            }
            exec bk fast-import {*}$flags $repo < $stream >@ stdout 2>@ stderr
            set marks [readMarks $gitMarks]
            dict for {mark revision} [readMarks $bkMarks] {
                dict set revisions [dict get $marks $mark] $revision
            }
            if {$verify} {
                set history [split [exec git -C $source rev-list --topo-order --reverse $tip --] "\n"]
            }
        }
        if {$verify} { verifyHistory $source $repo $revisions $history $verify $skip $stage }
        copyTags $repo $revisions $tags
        set state [dict create tip $tip key [checkpoint $repo] skip $skip revisions $revisions mode $mode]
        if {$mode eq "tagged"} {
            dict set state tag $tag
            dict set state tagskip $tagskip
        }
        saveState [file join $repo BitKeeper log git2bk] $state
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
