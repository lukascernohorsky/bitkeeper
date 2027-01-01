# Copyright 2009-2016 BitMover, Inc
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

namespace eval citool {
    variable root
    variable directory ""
    variable paths {}
    variable scopes {}
    variable partial 0
    variable resolve 0
    variable extras 1
    variable includeRoot 1
    variable lock ""
    variable rows {}
    variable drafts {}
    variable excluded {}
    variable selected ""
    variable selectionInitialized 0
    variable confirmation ""
    variable showPending 0
    variable template ""
    variable pasteBuffer ""
    variable saving 0
    variable changed 0
    variable tree .citool.upper.files
    variable editor .citool.upper.comments.t
    variable preview .citool.lower.diffs
    variable buttons .citool.upper.buttons
}

proc citool::bk {dir args} {
    set command [list bk]
    if {[pwd] ne $dir} { lappend command --cd=$dir }
    try {
        exec {*}$command {*}$args 2>@1
    } trap CHILDSTATUS {message options} {
        regsub {\n?child process exited abnormally$} $message {} message
        if {$message eq ""} {
            set message "bk [lindex $args 0] exited with status [lindex [dict get $options -errorcode] 2]"
        }
        return -options $options $message
    }
}

proc citool::readFile {path {limit -1}} {
    set channel [open $path rb]
    try {
        if {$limit < 0} { return [read $channel] }
        return [read $channel $limit]
    } finally {
        close $channel
    }
}

proc citool::parse {args} {
    variable root
    variable directory
    variable paths
    variable scopes
    variable partial
    variable resolve
    variable extras
    variable includeRoot

    set quit 0
    while {[llength $args]} {
        set arg [lindex $args 0]
        if {$arg eq "-" || ![string match -* $arg]} break
        set args [lrange $args 1 end]
        if {$arg eq "--"} break
        switch -glob -- $arg {
            -P { set partial 1 }
            -R { set resolve 1; set extras 0 }
            --no-extras { set extras 0 }
            --quit { set quit 1 }
            -s* {
                set scope [string range $arg 2 end]
                if {$scope eq ""} {
                    if {![llength $args] || [lindex $args 0] eq ""} {
                        error "Missing alias after -s."
                    }
                    set scope [lindex $args 0]
                    set args [lrange $args 1 end]
                }
                if {$scope eq "^PRODUCT"} { set includeRoot 0 }
                lappend scopes -s$scope
            }
            default { error "Unknown option: $arg" }
        }
    }

    set cwd [pwd]
    # An explicit directory is the repository search origin, even when
    # Citool was launched from a directory outside any repository.
    if {[llength $args] == 1 && [file isdirectory [lindex $args 0]]} {
        if {[llength $scopes]} { error "Cannot specify -s together with a directory." }
        set directory [file normalize [lindex $args 0]]
        set root [file normalize [bk $directory root -R]]
        return $quit
    }
    if {$resolve} {
        set root $cwd
    } elseif {[llength $args]} {
        set root [file normalize [bk $cwd root -R]]
    } else {
        if {[catch {bk $cwd root} path options]} {
            # The root command already reports why discovery failed.
            # Do not run a second repository check when no root exists.
            return -options $options "Cannot find a BitKeeper repository for $cwd.\n$path"
        }
        set root [file normalize $path]
    }

    if {![llength $args]} { return $quit }
    if {[llength $args] == 1 && [lindex $args 0] eq "-"} {
        if {[bk $cwd repotype] ne "traditional"} {
            error "Reading files from stdin not supported in a nested repository."
        }
        if {[llength $scopes]} { error "Cannot specify -s together with -." }
        set args {}
        while {[gets stdin path] >= 0} {
            if {$path ne ""} { lappend args $path }
        }
    } elseif {[llength $scopes]} {
        error "Cannot specify -s together with files."
    }
    foreach path $args {
        if {[file isdirectory $path]} { error "Expected a file: $path" }
        lappend paths [file normalize $path]
    }
    return $quit
}

proc citool::relative {path base} {
    set prefix "[string trimright $base /]/"
    if {[string first $prefix $path] != 0} { return $path }
    return [string range $path [string length $prefix] end]
}

proc citool::readComment {row} {
    dict with row {}
    if {$type eq "pending"} {
        return [bk $component prs {-hd$each(:C:){(:C:)\n}} -r$revision $file]
    }
    return [readCfile $component $file]
}

proc citool::readCfile {component file} {
    try {
        bk $component cfile print $file
    } trap CHILDSTATUS {message options} {
        if {[lindex [dict get $options -errorcode] 2] == 2} { return "" }
        return -options $options $message
    }
}

proc citool::addRow {name type file component {revision ""} {commented 0}} {
    variable rows
    set row [dict create type $type file $file component $component revision $revision comment ""]
    if {$commented || $type eq "cset"} {
        dict set row comment [readComment $row]
    }
    dict set rows $name $row
}

proc citool::componentRows {component output} {
    variable root
    variable rows
    foreach line [split $output "\n"] {
        if {![regexp {^(\S+) (.+)$} $line -> status path] || [string length $status] < 7} {
            continue
        }
        set path [relative $path $root]
        set modified [expr {[string index $status 2] eq "c"}]
        set commented [expr {[string index $status 6] eq "y"}]
        if {[string index $status 3] eq "p"} {
            if {![regexp {^(.*)\|([^|]+)$} $path -> path revision]} { continue }
            if {$revision ne "1.0"} {
                addRow "$path@$revision" pending [file join $root $path] $component $revision
            }
        }
        if {[string index $status 0] eq "x"} {
            addRow $path new [file join $root $path] $component "" $commented
        } elseif {$modified && ![dict exists $rows $path]} {
            addRow $path modified [file join $root $path] $component "" $commented
        }
    }
}

proc citool::scan {} {
    variable root
    variable directory
    variable paths
    variable scopes
    variable partial
    variable resolve
    variable extras
    variable includeRoot
    variable rows
    variable tree
    variable selected
    variable confirmation
    variable template

    variable selectionInitialized
    set former $selected
    set selected ""
    set selectionInitialized 0
    set confirmation ""
    set rows {}
    set options [list -vgcpA --relpath=$root]
    if {$extras} { lappend options -x }
    if {$directory ne ""} { lappend options -1 }

    set components {}
    if {!$resolve && $directory eq "" && ![llength $paths] && [bk $root repotype] eq "product"} {
        set scanopts [list -ch {*}$scopes]
        if {!$extras} { lappend scanopts --no-extras }
        foreach comp [split [bk $root comps {*}$scanopts] "\n"] {
            if {$comp ni {"" "."}} { lappend components [file join $root $comp] }
        }
    }
    if {$includeRoot} { lappend components $root }

    foreach component $components {
        set before [dict size $rows]
        if {[llength $paths]} {
            set output [bk $component sfiles {*}$options - << "[join $paths \n]\n"]
        } else {
            set scanDir [expr {$directory eq "" ? $component : $directory}]
            set output [bk $scanDir sfiles {*}$options]
        }
        componentRows $component $output
        if {!$partial && ($component eq $root || [dict size $rows] > $before)} {
            set name [csetName $component]
            addRow $name cset [file join $component ChangeSet] $component
        }
    }
    set template ""
    set templatePath [file join $root BitKeeper templates commit]
    if {[file readable $templatePath]} { set template [readFile $templatePath] }
    redraw
    if {[dict exists $rows $former] && [$tree exists $former]} {
        select $former
    } else {
        set candidate ""
        dict for {name row} $rows {
            if {[dict get $row type] eq "modified" && ![hasComment $name]} {
                set candidate $name
                break
            }
        }
        if {$candidate eq ""} {
            set candidate [expr {[dict exists $rows ChangeSet] ?
                "ChangeSet" : [lindex [$tree children {}] 0]}]
        }
        select $candidate
    }
}

proc citool::rescan {} {
    variable changed
    collect
    if {[catch {saveDrafts; scan} message]} {
        setPreview $message
        return
    }
    set changed 0
}

proc citool::csetName {component} {
    variable root
    if {$component eq $root} { return "ChangeSet" }
    return "[relative $component $root] ChangeSet"
}

proc citool::comment {name} {
    variable rows
    variable drafts
    variable template
    variable excluded
    if {[dict exists $drafts $name]} { return [dict get $drafts $name] }
    if {![dict exists $rows $name]} { return "" }
    set value [dict get $rows $name comment]
    if {$name eq "ChangeSet" && $value eq ""} { return $template }
    if {$value eq "" && [dict get $rows $name type] eq "cset" &&
        ![dict exists $excluded ChangeSet] && [hasComment ChangeSet]} {
        return [comment ChangeSet]
    }
    if {[dict get $rows $name type] eq "pending"} {
        return [readComment [dict get $rows $name]]
    }
    return $value
}

proc citool::hasComment {name} {
    variable template
    set value [comment $name]
    return [expr {[string trim $value] ne "" && ($name ne "ChangeSet" || $value ne $template)}]
}

proc citool::rowIcon {name} {
    variable rows
    variable excluded
    if {[dict exists $excluded $name]} { return exclude }
    set type [dict get $rows $name type]
    if {$type eq "pending"} { return done }
    if {![hasComment $name]} { return $type }
    if {$type eq "cset"} {
        set component [dict get $rows $name component]
        dict for {file row} $rows {
            if {[dict get $row type] eq "cset" || ![included $file]} continue
            set repo [dict get $row component]
            if {$repo eq $component || ($name eq "ChangeSet" &&
                ![dict exists $excluded [csetName $repo]])} { return done }
        }
        return notincluded
    }
    return done
}

proc citool::redraw {} {
    variable tree
    variable rows
    variable showPending
    variable root
    set keep [$tree selection]
    $tree delete [$tree children {}]
    set pending {}
    dict for {name row} $rows {
        if {[dict get $row type] eq "pending"} {
            dict lappend pending [dict get $row component] $name
            continue
        }
        if {[dict get $row type] eq "cset" && [dict exists $pending [dict get $row component]]} {
            set component [dict get $row component]
            set caption [pendingLabel $component [llength [dict get $pending $component]]]
            $tree insert {} end -id $caption -text $caption -image ::citool::icon-ensemble
            if {$showPending} {
                foreach rev [dict get $pending $component] {
                    $tree insert {} end -id $rev -text "    $rev" -image ::citool::icon-[rowIcon $rev]
                }
            }
            dict unset pending $component
        }
        $tree insert {} end -id $name -text $name -image ::citool::icon-[rowIcon $name]
    }
    dict for {component names} $pending {
        set caption [pendingLabel $component [llength $names]]
        $tree insert {} end -id $caption -text $caption -image ::citool::icon-ensemble
        if {$showPending} {
            foreach name $names {
                $tree insert {} end -id $name -text "    $name" -image ::citool::icon-[rowIcon $name]
            }
        }
    }
    if {[llength $keep] && [$tree exists [lindex $keep 0]]} { $tree selection set $keep }
    .citool.status configure -text "[dict size $rows] items in $root"
}

proc citool::pendingLabel {component count} {
    variable root
    variable showPending
    set action [expr {$showPending ? "Hide" : "Show"}]
    set suffix [expr {$count == 1 ? "" : "s"}]
    set label "$action $count pending delta$suffix"
    if {$component ne $root} { append label " in [relative $component $root]" }
    return $label
}

proc citool::setPreview {text {isDiff 0}} {
    variable preview
    $preview configure -state normal
    $preview delete 1.0 end
    $preview insert end $text
    if {$isDiff} {
        set number 0
        foreach line [split $text "\n"] {
            incr number
            switch -glob -- $line {
                {+*} { $preview tag add newDiff $number.0 $number.end }
                {-*} { $preview tag add oldDiff $number.0 $number.end }
            }
        }
    }
    $preview configure -state disabled
    searchResetPreview
}

proc citool::notice {text} {
    variable editor
    variable saving
    set saving 1
    $editor configure -state normal
    $editor delete 1.0 end
    $editor insert end $text
    $editor edit modified 0
    $editor configure -state disabled
    set saving 0
}

proc citool::refresh {} {
    variable selected
    variable selectionInitialized
    set name $selected
    collect
    set selected ""
    set selectionInitialized 0
    select $name
}

proc citool::show {name} {
    variable rows
    variable excluded
    if {![dict exists $rows $name]} {
        setPreview ""
        return
    }
    set row [dict get $rows $name]
    dict with row {}
    switch -- $type {
        cset {
            set result "$name\n[comment $name]\n"
            set last $component
            dict for {path entry} $rows {
                if {[dict get $entry type] eq "cset" || ![included $path]} continue
                set repo [dict get $entry component]
                if {$repo ne $component} {
                    if {$name ne "ChangeSet"} continue
                    set cset [csetName $repo]
                    if {![hasComment $cset] || [dict exists $excluded $cset]} continue
                    if {$last ne $repo} { append result "\n$cset\n[comment $cset]\n" }
                }
                append result "\n  $path\n  [comment $path]\n"
                set last $repo
            }
        }
        pending {
            set result "Pending delta $revision\n\n"
            append result [bk $component diffs -up -R$revision $file]
        }
        modified { set result [bk $component diffs -up $file] }
        new {
            if {[file type $file] eq "link"} {
                set result "$name -> [file readlink $file]\n"
            } else {
                set limit [gc ci.display_bytes]
                set result [readFile $file $limit]
                if {[string first "\x00" $result] >= 0} {
                    set result "$name (binary file, [file size $file] bytes)"
                } elseif {[file size $file] > $limit} {
                    append result "\n\n(Showing first $limit bytes)"
                }
            }
        }
    }
    setPreview $result [expr {$type in {modified pending}}]
}

proc citool::select {name} {
    variable rows
    variable tree
    variable editor
    variable selected
    variable selectionInitialized
    variable saving
    variable confirmation
    variable excluded
    # Treeview may report the same empty selection more than once.
    # Do not repeatedly reset its editor and focus when nothing changed.
    if {$selectionInitialized && $selected eq $name} { return }
    collect
    saveDrafts
    if {[dict exists $rows $name] && [dict get $rows $name type] eq "new"} {
        set row [dict get $rows $name]
        set path [dict get $row file]
        if {[catch {file lstat $path stat} message options] &&
            [lrange [dict get $options -errorcode] 0 1] eq {POSIX ENOENT}} {
            if {[dict get $row comment] ne ""} {
                bk [dict get $row component] cfile rm $path
            }
            puts "Removing non-existent file \"$name\" from list box"
            dict unset rows $name
            dict unset excluded $name
            $tree delete [list $name]
            set name ""
        }
    }
    set selected $name
    set selectionInitialized 1
    set confirmation ""
    set saving 1
    set primary ""
    if {[tk windowingsystem] eq "x11" && [llength [$editor tag ranges sel]]} {
        set primary [$editor get sel.first sel.last]
    }
    $editor configure -state normal
    $editor delete 1.0 end
    if {[dict exists $rows $name]} {
        set row [dict get $rows $name]
        if {[dict get $row type] ne "pending"} {
            dict set rows $name comment [readComment $row]
        }
        $editor insert 1.0 [comment $name]
    }
    if {![dict exists $rows $name] || [dict get $rows $name type] eq "pending"} {
        $editor configure -state disabled
    }
    $editor edit reset
    $editor edit modified 0
    if {$primary ne ""} {
        .citool.primary delete 0 end
        .citool.primary insert 0 $primary
        .citool.primary selection range 0 end
    }
    set saving 0
    if {$name ne "" && [$tree exists $name]} {
        $tree selection set [list $name]
        $tree see $name
    }
    if {[catch {show $name} message]} { setPreview $message }
    focus $editor
    updateButtons
}

proc citool::collect {} {
    variable saving
    variable selected
    variable rows
    variable drafts
    variable tree
    variable editor
    variable changed
    if {$saving || ![$editor edit modified] || ![dict exists $rows $selected]} { return }
    $editor edit modified 0
    set value [$editor get 1.0 end-1c]
    dict set drafts $selected $value
    set changed 1
    if {[$tree exists $selected]} { $tree item $selected -image ::citool::icon-[rowIcon $selected] }
    variable confirmation
    set confirmation ""
    refreshCsetIcons
    updateButtons
}

proc citool::included {name} {
    variable excluded
    variable rows
    return [expr {![dict exists $excluded $name] &&
        ([dict get $rows $name type] eq "pending" || [hasComment $name])}]
}

proc citool::committing {} {
    variable rows
    variable partial
    variable excluded
    if {$partial} { return 0 }
    dict for {name row} $rows {
        if {[dict get $row type] eq "cset" && [hasComment $name] && ![dict exists $excluded $name]} {
            return 1
        }
    }
    return 0
}

proc citool::updateButtons {} {
    variable buttons
    variable rows
    variable selected
    set action [expr {[committing] ? "Commit" : "Checkin"}]
    $buttons.checkin configure -text $action
    set types [expr {[dict exists $rows $selected] ? [dict get $rows $selected type] : ""}]
    foreach {button enabled} [list discard [expr {$types in {new modified}}] \
        ignore [expr {$types eq "new"}] history [expr {$types in {modified pending cset}}] \
        difftool [expr {$types eq "modified"}] edit [expr {$types in {new modified}}]] {
        $buttons.$button state [expr {$enabled ? "!disabled" : "disabled"}]
    }
}

proc citool::toggle {name} {
    variable rows
    variable tree
    variable excluded
    variable confirmation
    variable showPending
    variable resolve
    variable drafts
    variable selected
    collect
    if {![dict exists $rows $name]} {
        if {$name eq ""} { return }
        set showPending [expr {!$showPending}]
        redraw
        return
    }
    if {$resolve} { return }
    if {[dict get $rows $name type] eq "new" && [comment $name] eq ""} {
        variable changed
        dict set drafts $name "New BitKeeper file ``$name''"
        set changed 1
        if {$name eq $selected} {
            set selected ""
            select $name
        }
    } elseif {[dict exists $excluded $name]} {
        dict unset excluded $name
    } else {
        dict set excluded $name 1
    }
    set confirmation ""
    $tree item $name -image ::citool::icon-[rowIcon $name]
    refreshCsetIcons
    updateButtons
}

proc citool::refreshCsetIcons {} {
    variable tree
    variable rows
    dict for {name row} $rows {
        if {[dict get $row type] eq "cset" && [$tree exists $name]} {
            $tree item $name -image ::citool::icon-[rowIcon $name]
        }
    }
}

proc citool::toggleNew {} {
    variable rows
    dict for {name row} $rows {
        if {[dict get $row type] eq "new"} { toggle $name }
    }
}

proc citool::click {x y} {
    variable tree
    if {[$tree identify region $x $y] eq "tree" && [$tree identify element $x $y] eq "image"} {
        toggle [$tree identify row $y]
        return -code break
    }
}

proc citool::move {step} {
    variable tree
    variable selected
    set names [$tree children {}]
    set index [lsearch -exact $names $selected]
    set index [expr {min([llength $names] - 1, max(0, $index + $step))}]
    select [lindex $names $index]
}

proc citool::focusComments {window} {
    variable editor
    # A toplevel binding also receives descendant FocusIn events.
    # Never steal focus from the tree, buttons, search or a dialog.
    # An empty/disabled comments widget is not a focus target.
    if {$window eq ".citool" && $window eq [focus] &&
        [winfo exists $editor] && [$editor cget -state] eq "normal"} {
        focus $editor
    }
}

proc citool::saveDrafts {} {
    variable rows
    variable drafts
    dict for {name value} $drafts {
        if {![dict exists $rows $name]} continue
        set row [dict get $rows $name]
        set file [dict get $row file]
        set component [dict get $row component]
        if {[hasComment $name]} {
            bk $component cfile save $file << "$value\n"
        } elseif {[dict get $row comment] ne ""} {
            bk $component cfile rm $file
        }
        dict set rows $name comment $value
    }
    set drafts {}
}

proc citool::commitComponent {component checkins files comments} {
    if {[llength $checkins]} {
        bk $component ci -a -c -q - << "[join $checkins \n]\n"
    }
    if {$comments eq ""} { return 0 }

    set pending {}
    foreach file [lsort -unique $files] {
        foreach line [split [bk $component sfiles -pC $file] "\n"] {
            if {$line ne ""} { lappend pending [relative $line $component] }
        }
    }
    if {![llength $pending]} { return 0 }

    variable resolve
    set filelist [tmpfile citool-files]
    set commentsFile [tmpfile citool-comment]
    foreach {path text} [list $filelist [join $pending \n] $commentsFile $comments] {
        set channel [open $path w]
        try { puts $channel $text } finally { close $channel }
    }
    set args [list commit -S -dq -l$filelist -Y$commentsFile]
    if {$resolve} { lappend args -R }
    try {
        bk $component {*}$args
    } finally {
        file delete -- $filelist $commentsFile
    }
    return 1
}

proc citool::applyChanges {} {
    variable root
    variable rows
    variable partial
    variable excluded
    variable resolve

    saveDrafts
    set checkins {}
    set pending {}
    dict for {name row} $rows {
        dict with row {}
        if {$type eq "cset" || ![included $name]} continue
        set path [relative $file $component]
        dict lappend pending $component $path
        if {$type ne "pending"} { dict lappend checkins $component $path }
    }

    set productComment ""
    if {!$partial && [hasComment ChangeSet] && ![dict exists $excluded ChangeSet]} {
        set productComment [comment ChangeSet]
    }
    set components [lsort -unique [concat [dict keys $pending] [dict keys $checkins]]]
    set components [concat [lsearch -all -inline -not -exact $components $root] [list $root]]
    foreach component $components {
        set name [csetName $component]
        set value $productComment
        if {$partial || [dict exists $excluded $name]} {
            set value ""
        } elseif {[hasComment $name]} {
            set value [comment $name]
        }
        set files [expr {[dict exists $pending $component] ? [dict get $pending $component] : {}}]
        set edits [expr {[dict exists $checkins $component] ? [dict get $checkins $component] : {}}]
        if {[commitComponent $component $edits $files $value]} {
            if {[dict exists $rows $name] && [dict get $rows $name comment] ne ""} {
                bk $component cfile rm ChangeSet
            }
            if {$component ne $root} {
                dict lappend pending $root [relative [file join $component ChangeSet] $root]
            }
        }
    }
}

proc citool::commit {} {
    variable rows
    variable confirmation
    variable resolve
    variable partial
    collect
    set selectedFiles {}
    dict for {name row} $rows {
        if {[dict get $row type] eq "cset"} continue
        if {[included $name]} {
            lappend selectedFiles $name
        } elseif {$resolve && !$partial} {
            setPreview "Add comments for every resolved file before committing."
            return
        }
    }
    if {![llength $selectedFiles]} {
        setPreview "Add comments to the files you want to check in, or select pending changes."
        return
    }
    if {$resolve && !$partial && ![committing]} {
        setPreview "Add a ChangeSet comment before committing the resolution."
        return
    }
    if {$confirmation ne "commit"} {
        set confirmation commit
        set action [expr {[committing] ? "Commit" : "Checkin"}]
        notice "Click \[$action\] again to confirm, or press Control-l to return to the comments."
        setPreview [join [lmap name $selectedFiles {format "%s\n  %s" $name [comment $name]}] "\n\n"]
        return
    }
    set confirmation ""
    unlock
    if {[catch {applyChanges} message]} {
        catch {lock}
        catch {scan}
        setPreview "Checkin or commit failed. Review the remaining changes before retrying.\n\n$message"
        return
    }
    if {![gc ci.rescan] || $resolve} { finish }
    lock
    rescan
}

proc citool::discard {} {
    variable rows
    variable selected
    variable confirmation
    variable drafts
    if {![dict exists $rows $selected]} { return }
    set row [dict get $rows $selected]
    set type [dict get $row type]
    if {$type ni {new modified}} { return }
    if {$confirmation ne "discard"} {
        set confirmation discard
        setPreview "Press Discard again to discard the changes to $selected."
        return
    }
    set file [dict get $row file]
    set component [dict get $row component]
    if {[catch {
        if {$type eq "new"} {
            file delete -- $file
        } else {
            bk $component unedit $file
        }
        if {[dict get $row comment] ne ""} { bk $component cfile rm $file }
        dict unset drafts $selected
    } message]} {
        setPreview $message
        return
    }
    scan
}

proc citool::queueIgnore {name pattern} {
    variable rows
    if {$pattern eq "" || ![dict exists $rows $name]} { return }
    set component [dict get $rows $name component]
    set path BitKeeper/etc/ignore
    set file [file join $component $path]
    if {[file type $file] ne "file"} {
        error "Cannot edit $file: expected an ignore file."
    }
    if {![file writable $file]} { bk $component edit -q $path }
    set original [readFile $file]
    if {$pattern ni [split $original "\n"]} {
        set channel [open $file a]
        try {
            if {$original ne "" && ![string match "*\n" $original]} { puts $channel "" }
            puts $channel $pattern
        } finally {
            close $channel
        }
    }
    if {[readCfile $component $path] eq ""} {
        bk $component cfile save $path << "Update the ignore list\n"
    }
    scan
}

proc citool::ignoreSelected {} {
    variable rows
    variable selected
    if {![dict exists $rows $selected] || [dict get $rows $selected type] ne "new"} { return }
    set row [dict get $rows $selected]
    set path [relative [dict get $row file] [dict get $row component]]
    if {[catch {queueIgnore $selected $path} message]} { setPreview $message }
}

proc citool::ignoreDialog {} {
    variable rows
    variable selected
    if {![dict exists $rows $selected] || [dict get $rows $selected type] ne "new"} { return }
    set row [dict get $rows $selected]
    set path [relative [dict get $row file] [dict get $row component]]
    set dialog .citool.ignore
    if {[winfo exists $dialog]} { destroy $dialog }
    toplevel $dialog
    wm title $dialog "Ignore"
    wm transient $dialog .citool
    ttk::label $dialog.label -text "Path or pattern"
    ttk::entry $dialog.pattern -width 45
    $dialog.pattern insert 0 $path
    ttk::button $dialog.apply -text Apply -command [list ::citool::ignoreApply $selected $dialog]
    ttk::button $dialog.cancel -text Cancel -command [list destroy $dialog]
    grid $dialog.label $dialog.pattern -padx 8 -pady 8
    grid $dialog.cancel $dialog.apply -padx 8 -pady 8
    bind $dialog <Return> [list $dialog.apply invoke]
    bind $dialog <Escape> [list destroy $dialog]
    focus $dialog.pattern
}

proc citool::ignoreApply {name dialog} {
    set pattern [$dialog.pattern get]
    destroy $dialog
    if {[catch {queueIgnore $name $pattern} message]} { setPreview $message }
}

proc citool::lock {} {
    variable root
    variable lock
    variable resolve
    if {$resolve || $lock ne ""} { return }
    # The background lock process retains stderr after stdout is closed.
    set lock [exec bk --cd=$root lock -r -t --name=citool 2>@ stderr]
}

proc citool::unlock {} {
    variable root
    variable lock
    if {$lock eq ""} { return }
    catch {bk $root _kill $lock}
    set lock ""
}

proc citool::finish {} {
    saveState ci
    unlock
    exit
}

proc citool::quit {} {
    variable changed
    collect
    if {!$changed} { finish }
    set dialog .citool.quit
    if {[winfo exists $dialog]} { return }
    toplevel $dialog
    wm title $dialog "Save comments"
    wm transient $dialog .citool
    ttk::label $dialog.label -text "Save your comments for the next checkin?"
    ttk::button $dialog.save -text "Quit but save comments" -command ::citool::saveAndQuit
    ttk::button $dialog.discard -text "Quit without saving" -command ::citool::discardComments
    ttk::button $dialog.cancel -text Cancel -command [list destroy $dialog]
    grid $dialog.label -columnspan 3 -padx 12 -pady 12
    grid $dialog.save $dialog.discard $dialog.cancel -padx 8 -pady 8
}

proc citool::discardComments {} {
    variable rows
    dict for {name row} $rows {
        if {[dict get $row type] eq "pending" || [dict get $row comment] eq ""} continue
        if {[catch {bk [dict get $row component] cfile rm [dict get $row file]} message]} {
            destroy .citool.quit
            setPreview $message
            return
        }
    }
    finish
}

proc citool::saveAndQuit {} {
    if {[catch {saveDrafts} message]} {
        destroy .citool.quit
        setPreview $message
        return
    }
    finish
}

proc citool::openTool {tool} {
    variable selected
    variable rows
    if {$tool eq "helptool"} {
        exec bk helptool citool &
    } elseif {[dict exists $rows $selected]} {
        exec bk $tool [dict get $rows $selected file] &
    }
}

proc citool::edit {mode} {
    variable rows
    variable selected
    if {![dict exists $rows $selected]} { return }
    set row [dict get $rows $selected]
    set ::filename [dict get $row file]
    if {![file writable $::filename]} {
        bk [dict get $row component] edit -q $::filename
    }
    set ::w(c_top) .citool
    if {![info exists ::edit_busy]} { set ::edit_busy 0 }
    cmd_edit $mode
}

# ciedit uses these callbacks to save the current draft and refresh the diff.
proc saveComments {} {
    citool::collect
    citool::saveDrafts
}
proc cmd_refresh {restore} { citool::refresh }

proc citool::cut {} {
    variable pasteBuffer
    variable editor
    if {[$editor cget -state] eq "disabled"} { return }
    set value [$editor get 1.0 end-1c]
    if {$value eq ""} { return }
    set pasteBuffer $value
    $editor delete 1.0 end
    collect
}

proc citool::paste {} {
    variable pasteBuffer
    variable editor
    if {[$editor cget -state] eq "disabled"} { return }
    $editor insert insert $pasteBuffer
    collect
    move 1
}

proc citool::textPane {pane text} {
    ttk::frame $pane
    text $text -wrap none -font TkFixedFont -yscrollcommand [list $pane.scroll set]
    ttk::scrollbar $pane.scroll -orient vertical -command [list $text yview]
    grid $text $pane.scroll -sticky nsew
    grid rowconfigure $pane 0 -weight 1
    grid columnconfigure $pane 0 -weight 1
}

proc citool::gui {} {
    variable tree
    variable editor
    variable preview
    variable buttons
    toplevel .citool
    entry .citool.primary
    wm title .citool "Check In Tool"
    wm minsize .citool 550 460
    wm protocol .citool WM_DELETE_WINDOW ::citool::quit
    wm geometry .citool 800x670

    set images [file join $::env(BK_DATA) gui images]
    foreach icon {new modified pending done exclude cset ensemble notincluded} {
        set asset [expr {$icon eq "pending" ? "done" : $icon}]
        image create photo ::citool::icon-$icon -file [file join $images ci-$asset.gif]
    }

    ttk::panedwindow .citool.panes -orient vertical
    ttk::frame .citool.upper
    ttk::treeview $tree -show tree -selectmode browse -height 9         -yscrollcommand [list .citool.upper.scroll set]
    ttk::scrollbar .citool.upper.scroll -orient vertical -command [list $tree yview]
    textPane .citool.upper.comments $editor
    $editor configure -height 6 -undo 1
    ttk::frame $buttons
    foreach {name label callback} {
        cut Cut cut paste Paste paste rescan Rescan rescan checkin Checkin commit
        history History {openTool revtool} difftool {Diff tool} {openTool difftool}
        ignore Ignore ignoreDialog discard Discard discard
        help Help {openTool helptool} quit Quit quit
    } {
        set command [list ::citool::[lindex $callback 0] {*}[lrange $callback 1 end]]
        ttk::button $buttons.$name -text $label -command $command
        pack $buttons.$name -fill x -pady 1
    }
    ttk::menubutton $buttons.edit -text Edit -menu $buttons.edit.menu
    menu $buttons.edit.menu -tearoff 0
    $buttons.edit.menu add command -label "Tk editor" -command {::citool::edit gui}
    $buttons.edit.menu add command -label "Merge tool" -command {::citool::edit fmtool}
    $buttons.edit.menu add command -label "Terminal editor" -command {::citool::edit terminal}
    pack $buttons.edit -before $buttons.history -fill x -pady 1
    # The upper and lower panes are siblings of the paned window.
    .citool.panes add .citool.upper -weight 2
    textPane .citool.lower $preview
    .citool.panes add .citool.lower -weight 3
    $preview configure -height 12 -state disabled
    configureDiffWidget ci $preview
    ttk::label .citool.status -anchor w
    pack .citool.panes -fill both -expand 1
    pack .citool.status -fill x -padx 5
    bk_initSearch .citool $preview .citool.status
    grid $tree .citool.upper.scroll -sticky nsew
    grid .citool.upper.comments -row 1 -column 0 -columnspan 2 -sticky nsew
    grid $buttons -row 0 -column 2 -rowspan 2 -sticky ne -padx 5
    grid rowconfigure .citool.upper 0 -weight 1
    grid columnconfigure .citool.upper 0 -weight 1

    bind $tree <<TreeviewSelect>> {::citool::select [lindex [%W selection] 0]}
    bind $tree <ButtonPress-1> {::citool::click %x %y}
    bind $editor <<Modified>> {::citool::collect}
    bind $editor <Control-Tab> {break}
    bind $editor <Control-Shift-Tab> {break}
    bind $editor <Control-ISO_Left_Tab> {break}
    bind $editor <Control-Return> {::citool::commit; break}
    bind .citool <FocusIn> {::citool::focusComments %W}
    bind .citool <Control-n> {::citool::move 1; break}
    bind .citool <Control-p> {::citool::move -1; break}
    bind .citool <Control-t> {::citool::toggle $::citool::selected; break}
    bind .citool <Control-Shift-T> {::citool::toggleNew; break}
    bind .citool <Control-Return> {::citool::commit; break}
    bind .citool <Return> {
        if {![dict exists $::citool::rows $::citool::selected]} {
            ::citool::toggle $::citool::selected
            break
        }
    }
    bind .citool <Control-i> {::citool::ignoreSelected; break}
    bind .citool <Control-q> {::citool::quit; break}
    bind .citool <Control-Shift-X> {::citool::cut; break}
    bind .citool <Control-Shift-V> {::citool::paste; break}
    bind .citool <Home> {$::citool::preview yview moveto 0; break}
    bind .citool <End> {$::citool::preview yview moveto 1; break}
    bind .citool <Prior> {$::citool::preview yview scroll -1 pages; break}
    bind .citool <Next> {$::citool::preview yview scroll 1 pages; break}
    bind .citool <Control-l> {::citool::refresh; break}
}

proc citool::main {args} {
    if {$args in {--help -h}} {
        puts [exec bk help -s citool]
        exit
    }
    set quit [parse {*}$args]
    cd $::citool::root
    bk_init
    loadState ci
    getConfig ci
    gui
    restoreGeometry ci .citool
    lock
    scan
    if {$quit} { finish }
    dict for {name row} $::citool::rows {
        if {[dict get $row type] ne "cset"} {
            focus $::citool::editor
            return
        }
    }
    # A clean repository is not an error. Parent the optional notice
    # to the actual tool; top-level Unix invocations finish normally
    # rather than leaving a modal dialog over a hidden root window.
    message "No files found to checkin" -title "Check In Tool" -icon info -parent .citool -exit 0
}

# Startup can fail before gui creates .citool. The packaged script starts
# with a withdrawn root, so do not open a modal message box over it.
# The ordinary CLI path exits on stderr; a true GUI launch gets a real,
# independently closeable error window with no recursive event loop.
proc citool::reportFailure {detail} {
    unlock
    if {[bk_message_console]} {
        message $detail -title "BitKeeper Error" -icon error -parent . -exit 1
        return
    }
    if {[winfo exists .citool] && [winfo viewable .citool]} {
        message $detail -title "BitKeeper Error" -icon error -parent .citool -exit 1
        return
    }
    set dialog .citoolError
    toplevel $dialog
    wm title $dialog "BitKeeper Error"
    wm protocol $dialog WM_DELETE_WINDOW {exit 1}
    ttk::label $dialog.detail -text $detail -wraplength 420 -justify left
    ttk::button $dialog.ok -text OK -command {exit 1}
    pack $dialog.detail -padx 16 -pady 12 -fill x
    pack $dialog.ok -padx 16 -pady {0 12}
    bind $dialog <Escape> {exit 1}
    bind $dialog <Return> {exit 1}
    focus $dialog.ok
}

# These actions are also used by the existing GUI regression scripts.
proc test_getFiles {} { return "[join [$::citool::tree children {}] \n]\n" }
proc test_getComments {} { return [$::citool::editor get 1.0 end-1c] }
proc test_getDiffs {} { return [$::citool::preview get 1.0 end-1c] }
proc test_getPasteBuffer {} { return $::citool::pasteBuffer }
proc test_selectFile {name} {
    test_fileIsInList $name
    if {$name eq $::citool::selected} { citool::refresh } else { citool::select $name }
    focus $::citool::editor
}
proc test_fileIsInList {name} {
    if {![$::citool::tree exists $name]} { error "File not listed: $name" }
}
proc test_fileIsNotInList {name} {
    if {[$::citool::tree exists $name]} { error "Unexpected file: $name" }
}
proc test_fileIsSelected {name} {
    if {$::citool::selected ne $name} { error "File not selected: $name" }
}
proc test_fileHasIcon {name icon} {
    test_fileIsInList $name
    set actual [lindex [split [$::citool::tree item $name -image] -] end]
    set actual [string map {new extra exclude excluded} $actual]
    if {$actual ne $icon} { error "$name has icon $actual, expected $icon" }
}
proc test_fileHasComments {name expected} {
    if {[string trimright [citool::comment $name] "\n"] ne [string trimright $expected "\n"]} {
        error "Unexpected comments for $name"
    }
}
proc test_inputComment {comment} { test_inputString $comment $::citool::editor }
proc test_selectComment {start end} { $::citool::editor tag add sel $start $end }
proc test_toggleFile {name} { citool::toggle $name }
proc test_togglePending {} {
    set ::citool::showPending [expr {!$::citool::showPending}]
    citool::redraw
}
proc test_discardFile {name} { citool::select $name; citool::discard; citool::discard }
proc test_ignoreFile {name} {
    set row [dict get $::citool::rows $name]
    citool::queueIgnore $name [citool::relative [dict get $row file] [dict get $row component]]
}
proc test_ignoreDir {directory {pattern ""}} {
    set name $::citool::selected
    if {$pattern eq ""} {
        citool::queueIgnore $name "$directory -prune"
    } else {
        citool::queueIgnore $name [file join $directory $pattern]
    }
}
proc test_ignorePattern {pattern} { citool::queueIgnore $::citool::selected $pattern }

trace add execution exit enter {apply {{args} {::citool::unlock}}}
if {[catch {citool::main {*}$argv} message]} {
    citool::reportFailure $message
}
