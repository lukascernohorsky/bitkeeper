# SPDX-License-Identifier: Apache-2.0
# Run in a fresh tclsh. A missing display must fail the GUI job.
package require Tcl 8.6-
package require tcltest 2
package require Tk 8.6-
namespace import ::tcltest::test
proc bgerror {msg} {puts stderr $::errorInfo; exit 1}
set root [file dirname [file dirname [file normalize [info script]]]]
source [file join $root src gui listbox.tcl]

proc newList {} {
    ListBox_init .rows
    pack .rows
    update
}

test list-1.1 {insertion order and literal data survive redraw} -setup newList -body {
    ListBox_itemInsert .rows end -id 0005 -text first -data {a b}
    ListBox_itemInsert .rows 0 -id 0010 -foreground red -text second
    ListBox_itemconfigure .rows 0005 -text changed
    list [ListBox_items .rows] [.rows.table children {}] \
        [.rows.table item 0005 -text] [ListBox_itemcget .rows 0005 -data] \
        [.rows.table tag configure [lindex [.rows.table item 0010 -tags] 0] -foreground]
} -cleanup {destroy .rows} -result {{0010 0005} {0010 0005} changed {a b} red}

test list-1.2 {duplicate ID and missing image leave model unchanged} -setup newList -body {
    ListBox_itemInsert .rows end -id a -text original
    list [catch {ListBox_itemInsert .rows end -id a -text replacement}] \
        [catch {ListBox_itemInsert .rows end -id b -image nonexistentImage}] \
        [ListBox_items .rows] [ListBox_itemcget .rows a -text] \
        [ListBox_exists .rows b] [.rows.table children {}]
} -cleanup {destroy .rows} -result {1 1 a original 0 a}

test list-1.3 {selection event and deletion with a spaced identifier} -setup newList -body {
    set selected {}
    ListBox_bind .rows <<SelectItem>> {set ::selected %d}
    ListBox_itemInsert .rows end -id {row 1}
    ListBox_select .rows {row 1}
    update
    ListBox_itemDelete .rows {row 1}
    update
    list $selected [ListBox_selectionGet .rows] [.rows.table children {}]
} -cleanup {destroy .rows} -result {{row 1} {} {}}

test list-1.4 {recreating a widget forgets old rows} -setup newList -body {
    ListBox_itemInsert .rows end -id stale
    destroy .rows
    newList
    ListBox_exists .rows stale
} -cleanup {destroy .rows} -result 0

test list-1.5 {native click selects the displayed row} -setup newList -body {
    set id [ListBox_itemInsert .rows end -text Alpha]
    update
    lassign [.rows.table bbox $id #0] x y w h
    foreach event {<ButtonPress-1> <ButtonRelease-1>} {
        event generate .rows.table $event -x [expr {$x+$w/2}] -y [expr {$y+$h/2}]
    }
    update
    list [ListBox_selectionGet .rows] [.rows.table selection]
} -cleanup {destroy .rows} -result {item1 item1}

test list-1.6 {disabling the list clears both selections as in Little} -setup newList -body {
    ListBox_itemInsert .rows end -id a
    ListBox_select .rows a
    ListBox_configure .rows -state disabled
    update
    list [ListBox_selectionGet .rows] [.rows.table selection]
} -cleanup {destroy .rows} -result {{} {}}

# Load production definitions up to the application's startup block. Do not
# enter main, acquire a repository lock or register the application exit trace.
set fd [open [file join $root src gui citool.tcl] r]
try {set sourceText [read $fd]} finally {close $fd}
set boundary [string first "\ntrace add execution exit enter " $sourceText]
if {$boundary < 0} {error "Review citool startup boundary"}
eval [string range $sourceText 0 $boundary]

test ci-1.1 {two icon clicks exclude and restore the exact file} -setup {
    set tree [ttk::treeview .files -show tree -height 2]
    set ::citool::tree $tree
    set ::citool::editor [text .editor]
    set ::citool::buttons [frame .buttons]
    foreach id {checkin discard ignore history difftool edit} {ttk::button .buttons.$id}
    foreach id {exclude modified} {image create photo ::citool::icon-$id -width 16 -height 16}
    set name {file 0005.txt}
    set ::citool::rows [dict create $name [dict create type modified comment {}]]
    $tree insert {} end -id $name -text $name -image ::citool::icon-modified
    bind $tree <ButtonPress-1> {::citool::click %x %y}
    pack $tree
    update
} -body {
    lassign [$tree bbox $name #0] x y w h
    incr y [expr {$h/2}]
    set limit [expr {$x+$w}]
    while {$x < $limit && [$tree identify element $x $y] ni {image Treeitem.image}} {incr x}
    if {$x == $limit} {error "icon not rendered"}
    set states {}
    foreach step {exclude restore} {
        event generate $tree <ButtonPress-1> -x $x -y $y
        event generate $tree <ButtonRelease-1> -x $x -y $y
        update
        lappend states [dict exists $::citool::excluded $name] [$tree item $name -image]
    }
    set states
} -cleanup {
    destroy .files .editor .buttons
    image delete ::citool::icon-exclude ::citool::icon-modified
} -result {1 ::citool::icon-exclude 0 ::citool::icon-modified}

source [file join $root src gui search-l.tcl]
test ci-1.2 {search wraps and highlights all case-insensitive matches} -setup {
    toplevel .find
    pack [text .find.t] [label .find.status]
    .find.t insert end "Alpha\nbeta\nALPHA"
    bk_initSearch .find .find.t .find.status
    toggleSearchBar .find.t 1 1
} -body {
    set bar .find.__searchBar
    $bar.e insert 0 alpha
    $bar.buttons.highlight invoke
    set result [list [.find.t tag ranges searchHighlight]]
    foreach button {next next next prev} {
        $bar.buttons.$button invoke
        lappend result [.find.t tag ranges searchMatch]
    }
    set result
} -cleanup {destroy .find} -result {{1.0 1.5 3.0 3.5} {1.0 1.5} {3.0 3.5} {1.0 1.5} {3.0 3.5}}

# Stage the actual scripts as the Windows package does. Replace the transaction
# before invoking any buttons so this suite never installs or removes software.
set stage [::tcltest::makeDirectory "setup [pid]"]
file mkdir [file join $stage installer]
foreach {from to} {
    install-windows install
    windows-integration installer/integration
    windows-setup installer/setup
} {
    file copy [file join $root scripts $from.tcl] [file join $stage $to.tcl]
}
source [file join $stage installer setup.tcl]
proc ::bkinstall::applyPackage {action destination features} {
    lappend ::calls [list $action $destination $features $::bksetup::busy \
        [.actions.install instate disabled]]
    ::bksetup::operation Update
    if {$::simulateFailure} {error "fixture failure"}
    return "fixture success"
}
set ::env(BK_SETUP_TEMPORARY) 0
::bksetup::buildWindow [info patchlevel]
update
set calls {}
set simulateFailure 0
test setup-1.1 {empty or overlapping destination blocks dispatch} -body {
    foreach path [list {} $stage [file join $stage child] [file dirname $stage]] {
        set ::bksetup::destination $path
        .actions.install invoke
        if {!$::bksetup::lastCode} {error "unexpected success"}
    }
    llength $calls
} -result 0

test setup-1.2 {feature selection, busy guard, failure and retry} -body {
    set calls {}
    set ::bksetup::destination "$stage sibling"
    .features.desktop invoke
    set simulateFailure 1
    .actions.install invoke
    set failed [list $::bksetup::lastCode $::bksetup::busy [.actions.close instate !disabled] \
        [string match {*fixture failure*} [.log get 1.0 end]]]
    set simulateFailure 0
    .actions.update invoke
    list $failed [llength $calls] [lindex $calls 0 0] [lrange [lindex $calls 0] 2 end] \
        [lindex $calls 1 0] [lindex $calls 1 2] $::bksetup::status [.log cget -state]
} -result {{1 0 1 1} 2 Install {{start desktop path apps} 1 1} Update {} {Update completed.} disabled}

test setup-1.3 {cancelling removal never calls the installer} -setup {
    rename tk_messageBox savedDialog
    proc tk_messageBox args {return no}
    set calls {}
    set ::bksetup::destination "$stage sibling"
} -body {
    .actions.uninstall invoke
    list $calls $::bksetup::status
} -cleanup {
    rename tk_messageBox {}
    rename savedDialog tk_messageBox
} -result {{} {Removal cancelled.}}

destroy .
::tcltest::removeDirectory $stage
set failed [expr {$::tcltest::numTests(Failed) || $::tcltest::numTests(Passed) != 11}]
# Keep cleanupTests from calling exit 0 automatically in Tk.
::tcltest::testConstraint interactive 1
::tcltest::cleanupTests
exit $failed
