# SPDX-License-Identifier: Apache-2.0
# Actual setuptool procedures, native Tcl subprocess status and private paths.
if {$argc != 1} {error "usage: test-setuptool-native.tcl private-directory"}
set root [file dirname [file dirname [file normalize [info script]]]]
set work [file normalize [lindex $argv 0]]
file mkdir $work
set tool [file join $root src gui setuptool.tcl]
proc loadProc {path name} {
    set f [open $path r]
    set code {}
    while {[gets $f line] >= 0} {
        if {$code eq {} && ![string match "proc $name *" $line]} {continue}
        append code $line \n
        if {[info complete $code]} {close $f; uplevel #0 $code; return}
    }
    close $f
    error "missing procedure $name"
}
proc check {condition message} {if {![uplevel 1 [list expr $condition]]} {error $message}}
foreach name {app_init setupAbsolutePath setupDefaultPath setupExistingAncestor setupDestinationText setupBrowse setupPathArgument validate createConfigData createRepo} {loadProc $tool $name}
# Model the UI initialization; actual app_init argument precedence is used.
proc getConfig {type} {
    global gc
    foreach key {buttonFont entryColor textBG textFG fixedFont} {set gc(setup.$key) fixture}
}
proc option {args} {}
proc readConfig {type} {return [concat {description {} email {}} $::template]}
proc computeSize {w h} {upvar $w width $h height;set width 1;set height 1}
proc wm {args} {}
proc centerWindow {args} {}
proc popupMessage {args} {set ::popup $args}
proc initPath {args} {
    unset -nocomplain ::wizData ::readonly
    set ::argv $args
    app_init
    return $::wizData(repository)
}
file mkdir [file join $work empty] [file join $work home] [file join $work occupied] [file join $work product BitKeeper etc] [file join $work product subdir] [file join $work git .git] [file join $work git subdir]
set ::env(HOME) [file join $work home]
set template {}
set f [open [file join $work occupied note] w]; close $f
cd [file join $work empty]
# The caller's temp directory can itself sit below a checkout (including
# a sandbox-managed marker). Keep the real result correct, and independently
# model only marker lookups outside this isolated fixture for the positive case.
set externalMarkers {}
set probe [file dirname $work]
while {1} {
    lappend externalMarkers [file join $probe BitKeeper] [file join $probe .git]
    set parent [file dirname $probe]
    if {$parent eq $probe} break
    set probe $parent
}
set expectedDefault .
foreach marker $externalMarkers {if {[file exists $marker]} {set expectedDefault ""}}
check {[initPath] eq $expectedDefault} "empty cwd rule did not respect real ancestor markers"
rename file nativeFile
proc file {sub args} {
    if {$sub eq "exists" && [lsearch -exact $::externalMarkers [lindex $args 0]] >= 0} {return 0}
    tailcall nativeFile $sub {*}$args
}
check {[initPath] eq "."} "empty new cwd should be offered in place without external markers"
rename file {};rename nativeFile file
check {[initPath {relative target}] eq {relative target}} "relative explicit target changed"
set freebsdPath {/home/cerluk/Projekty/bkTest}
check {[initPath $freebsdPath] eq $freebsdPath} "FreeBSD explicit target changed"
check {[initPath -F $freebsdPath] eq $freebsdPath && [info exists ::readonly(repository)]} "-F readonly target lost"
check {[initPath -R repository:relative] eq "relative" && [info exists ::readonly(repository)]} "-R target lost"
check {[initPath -S repository:editable] eq "editable" && ![info exists ::readonly(repository)]} "-S target lost"
check {[initPath -S repository:] eq ""} "explicit empty target replaced"
set template {repository {template target}}
check {[initPath] eq {template target}} "template target changed"
set template {}
foreach dir {home occupied product product/subdir git git/subdir} {
    cd [file join $work $dir]
    check {[initPath] eq ""} "unsafe default in $dir"
}
cd [file join $work empty]
check {[setupAbsolutePath {relative target}] eq [file join [pwd] {relative target}]} "relative preview wrong"
check {[setupAbsolutePath $freebsdPath] ne ""} "absolute preview missing"
check {[setupAbsolutePath ~literal] eq "[pwd]/~literal"} "literal tilde path changed"
check {[setupPathArgument .] eq "."} "in-place path changed"
check {[setupPathArgument {space path}] eq {space path}} "ordinary path argument changed"
check {[setupPathArgument {|directory}] eq {./|directory}} "relative path escaped incorrectly"
check {[string match {*Destination directory exists.*} [setupDestinationText [pwd]]]} "existing destination not identified"
set missingPath [file join [pwd] {new folder} child]
set preview [setupDestinationText $missingPath]
check {[string match {*Destination does not exist*} $preview] && [string match "*Nearest existing directory: [pwd]*" $preview]} "missing target or nearest parent not identified"
set plain [file join $work {plain file}]
set f [open $plain w]; close $f
check {[string match "*Existing path is not a directory: $plain*" [setupDestinationText [file join $plain child]]]} "non-directory parent not identified"
set ancestor [file join $work blocked]
file mkdir $ancestor
rename file nativeFile
proc file {sub args} {
    if {$sub eq "stat" && [lindex $args 0] eq [nativeFile join $::ancestor child] && [info exists ::uncertain]} {
        return -code error -errorcode {POSIX EACCES {permission denied}} "permission denied"
    }
    if {$sub eq "stat"} {tailcall nativeFile $sub {*}$args}
    if {$sub eq "writable" && [lindex $args 0] eq $::ancestor} {
        if {[info exists ::uncertain]} {error "ordinary uncertain access fixture"}
        return 0
    }
    tailcall nativeFile $sub {*}$args
}
set path [nativeFile join $ancestor child]
check {[string match {*may not be writable*} [setupDestinationText $path]]} "ancestor warning missing"
proc . {cmd opt value} {if {$cmd ne "configure" || $opt ne "-state"} {error "unexpected wizard command"}; set ::wizardState $value}
set ::wizData(repository) $path
validate repoInfo
check {$wizardState eq "normal"} "advisory blocked the wizard"
set ::wizData(repository) ""
validate repoInfo
check {$wizardState eq "pending"} "empty path did not block the wizard"
set uncertain 1
set preview [setupDestinationText $path]
check {[string match {*Cannot verify path*} $preview] && ![string match {*Destination does not exist*} $preview]} "uncertain access mistaken for missing target"
rename file {};rename nativeFile file
unset uncertain
# Native directory chooser invocation modeled without opening a dialog.
set selected [file join $work empty]
set browseCalls 0
proc tk_chooseDirectory {args} {incr ::browseCalls; set ::browseArgs $args; return $::selected}
initPath {relative target}
setupBrowse
check {$::wizData(repository) eq $selected && $browseCalls == 1} "chooser did not fill editable target"
check {[lsearch -exact $browseArgs -parent] >= 0} "native dialog parent missing"
set selected ""
setupBrowse
check {$::wizData(repository) eq [file join $work empty]} "cancel changed target"
initPath -F $freebsdPath
setupBrowse
check {$browseCalls == 2 && $::wizData(repository) eq $freebsdPath} "readonly chooser changed target"
# Use a real Tcl child process instead of running BitKeeper on a repository.
# The production createRepo builds argv and uses real exec/exit semantics.
set child [file join $work child.tcl]
set f [open $child w]
puts $f {
    set out [open $::env(BK_SETUP_CAPTURE) w]
    puts $out $argv
    close $out
    foreach arg $argv {
        if {[string match {-c*} $arg]} {
            set f [open [string range $arg 2 end] r]
            set config [read $f]; close $f
            if {![string match {*description:*} $config]} {exit 99}
        }
    }
    switch -- $::env(BK_SETUP_RESULT) {
        quiet {exit 0}
        notice {puts "ordinary setup output"; puts stderr "ordinary setup warning"; exit 0}
        silentfail {exit 7}
        permission {puts stderr "setup: mkdir: Permission denied"; exit 1}
        default {exit 99}
    }
}
close $f
set ::env(BK_SETUP_CAPTURE) [file join $work capture]
rename exec realExec
proc exec {args} {
    if {[lrange $args 0 1] ne {-- bk}} {error "unexpected command $args"}
    tailcall realExec -- [info nameofexecutable] $::child {*}[lrange $args 2 end]
}
set tempCount 0
proc tmpfile {name} {return [file join $::work [format {%s %d.conf} $name [incr ::tempCount]]]}
foreach path [list . {relative target} $freebsdPath {path with author's name} ~literal {|directory}] {
    initPath -e $path
    set ::env(BK_SETUP_RESULT) quiet
    check {[createRepo message] && $message eq ""} "quiet successful child misclassified"
    set f [open $::env(BK_SETUP_CAPTURE) r]; set captured [string trimright [read $f] \n]; close $f
    check {[lrange $captured 0 3] eq {setup -a -e -f}} "setup options changed"
    check {[lrange $captured end-1 end] eq [list -- [setupPathArgument $path]]} "literal child destination changed"
    check {![file exists [string range [lindex $captured 4] 2 end]]} "temporary config not released"
}
initPath $freebsdPath
set ::env(BK_SETUP_RESULT) notice
check {[createRepo message] && [string match {*ordinary setup warning*} $message]} "successful output treated as error"
set ::env(BK_SETUP_RESULT) silentfail
check {![createRepo message] && [string match {*exit status 7*} $message]} "silent unsuccessful child appeared successful"
set ::env(BK_SETUP_RESULT) permission
check {![createRepo message] && [string match {*Permission denied*} $message] && [string match {*bkTest*} $message]} "permission error lost target or diagnostic"
rename exec {};rename realExec exec
puts "PASS: actual setuptool paths, readonly/selection, advisory checks and child exit status"
