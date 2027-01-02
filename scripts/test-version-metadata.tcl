# SPDX-License-Identifier: Apache-2.0
# Exercise only inert plain-source version metadata; no BitKeeper
# executable, build, install or network activity is needed.
set root [file dirname [file dirname [file normalize [info script]]]]
set native [info nameofexecutable]
if {[info exists env(MAKE)] && $env(MAKE) ne ""} {
    set makeCommand [list $env(MAKE)]
} else {
    set makeCommand [auto_execok gmake]
    if {$makeCommand eq {}} {set makeCommand [auto_execok make]}
}
if {$makeCommand eq {}} {error "No make available for extracted recipe test"}
# Extracted recipes run in their own fixture, not as recursive make jobs.
# Inherited jobserver descriptors are closed by Tcl exec; GNU make warnings
# would otherwise be reported as a Tcl error despite successful generation.
unset -nocomplain env(MAKEFLAGS) env(MFLAGS) env(GNUMAKEFLAGS) env(MAKEOVERRIDES) env(MAKELEVEL)
set old [pwd]
set f [file tempfile work]
close $f
file delete $work
file mkdir $work
set checks 0
# The local Git fixture must not read user signing or hook configuration.
set env(GIT_CONFIG_GLOBAL) [file join $work empty-gitconfig]
set env(GIT_CONFIG_NOSYSTEM) 1
close [open $env(GIT_CONFIG_GLOBAL) w]
file mkdir [file join $work empty-template]
proc put {path value} {
    set f [open $path wb]
    try {puts -nonewline $f $value} finally {close $f}
}
proc get {path} {
    set f [open $path rb]
    try {return [read $f]} finally {close $f}
}
proc check {label condition} {
    if {![uplevel 1 [list expr $condition]]} {error "FAIL: $label"}
    incr ::checks
}
proc expected {stamp utc} {
    return "@VERS\nnone\n@UTC\n$utc\n@TIME\n$stamp\n@TAG\nnone\n@BUILD_USER\nreproducible@build\n"
}
proc nativeVersion {output} {
    exec -- $::native ../scripts/gen-version.tcl $output
}
proc nativeStdout {output} {
    exec -- $::native ../scripts/gen-version.tcl --stdout > $output
}
proc shellVersion {output} {
    exec -- sh version.sh > $output
}
# Test the production Make rules as written, in an inert tiny Makefile.
# Extract only the target recipe; never read the main build graph with
# tool/protocol side effects and never execute a BitKeeper program.
proc recipe {path prefix dest} {
    set lines [split [get $path] "\n"]
    set captured {}
    set found 0
    foreach line $lines {
        if {!$found} {
            if {[string first $prefix $line] == 0} {
                lappend captured $line
                set found 1
            }
        } elseif {[string index $line 0] eq "\t" ||
            ([llength $captured] && [string index [lindex $captured end] end] eq "\\")} {
            lappend captured $line
        } else {break}
    }
    if {!$found || [llength $captured] < 2} {error "Production version target missing: $path"}
    put $dest "[join $captured \n]\n.PHONY: FORCE\nFORCE:\n"
}
try {
    file mkdir [file join $work source src] [file join $work source scripts] [file join $work obj]
    file copy -- [file join $root scripts gen-version.tcl] [file join $work source scripts]
    file copy -- [file join $root src version.sh] [file join $work source src]
    cd [file join $work source src]
    set env(BUILD_TCLSH) $native
    foreach {spelling stamp utc} {000123 123 19700101000203 000 0 19700101000000 00009 9 19700101000009 1700000000 1700000000 20231114221320} {
        set env(SOURCE_DATE_EPOCH) $spelling
        nativeVersion version
        shellVersion shell-version
        check "canonical epoch $spelling" {[get version] eq [expected $stamp $utc]}
        check "Unix/Tcl parity $spelling" {[get shell-version] eq [get version]}
        nativeStdout stdout-version
        check "native stdout/file binary parity $spelling" {[get stdout-version] eq [get version]}
    }
    set env(SOURCE_DATE_EPOCH) 123
    nativeVersion version
    file mtime version 100
    nativeVersion version
    check "unchanged native file not rewritten" {[file mtime version] == 100}
    set before [get version]
    foreach bad {invalid -1 +1 0x10 1.5 9999999999999999999999999999} {
        set env(SOURCE_DATE_EPOCH) $bad
        check "native rejected $bad" {[catch {nativeVersion version}] && [get version] eq $before}
        check "shell rejected $bad without output" {[catch {shellVersion shell-version}] && [get shell-version] eq ""}
    }
    # Legacy source identity and unknown records are preserved byte for
    # byte except newline normalization and the obsolete BUILD_USER field.
    set legacy "@VERS\nbk-legacy\n@UTC\n20160702000000\n@TIME\n1467417600\n@TAG\nlegacy\n@EXTRA\n"
    append legacy [binary format H* ff8000] "\n@@escaped\n"
    set archive "$legacy@BUILD_USER\nold@builder\n@BUILD_USER\nolder@builder\n@\n"
    put bkvers.txt [string map [list "\n" "\r\n"] $archive]
    set env(SOURCE_DATE_EPOCH) 000123
    nativeVersion version
    shellVersion shell-version
    set archiveExpected "$legacy@BUILD_USER\nreproducible@build\n@\n"
    check "source identity and unknown byte records" {[get version] eq $archiveExpected}
    check "archive Unix/Tcl parity" {[get shell-version] eq $archiveExpected}
    nativeStdout stdout-version
    check "archive direct stdout preserves high and NUL octets" {[get stdout-version] eq $archiveExpected}
    check "exactly one builder" {[regexp -all -line {^@BUILD_USER$} [get version]] == 1}
    set env(SOURCE_DATE_EPOCH) invalid
    check "archive still rejects invalid explicit epoch" {[catch {nativeVersion version}] && [get version] eq $archiveExpected}
    check "archive wrapper rejects invalid explicit epoch" {[catch {shellVersion shell-version}] && [get shell-version] eq ""}
    set env(SOURCE_DATE_EPOCH) 123
    foreach malformed [list [string map [list "@VERS\nbk-legacy\n" ""] $legacy] "$legacy@TIME\n99\n" "$legacy@\nextra\n" "before\n$legacy"] {
        put bkvers.txt $malformed
        check "malformed archived identity rejected" {[catch {nativeVersion version}] && [get version] eq $archiveExpected}
    }
    put bkvers.txt [string map [list "@TAG\nlegacy\n" "@TAG\n"] $legacy]
    nativeVersion version
    check "historical empty tag preserved" {[string first "@TAG\n@EXTRA\n" [get version]] >= 0}
    file delete bkvers.txt
    unset env(SOURCE_DATE_EPOCH)
    put ../.bk-source-epoch "00009\n"
    nativeVersion version
    shellVersion shell-version
    check "archive epoch canonical without explicit epoch" {[string first "@UTC\n19700101000009\n@TIME\n9\n" [get version]] >= 0}
    check "archive epoch platform parity" {[get version] eq [get shell-version]}
    set env(SOURCE_DATE_EPOCH) 123
    nativeVersion version
    check "explicit epoch takes precedence" {[get version] eq [expected 123 19700101000203]}
    file delete ../.bk-source-epoch
    # A local Git history fixture tests exactly the historical Unix fallback.
    exec git -C .. init -q --template=[file join $work empty-template]
    set env(GIT_AUTHOR_DATE) "2020-01-02T03:04:05+00:00"
    set env(GIT_COMMITTER_DATE) $env(GIT_AUTHOR_DATE)
    exec git -C .. -c commit.gpgsign=false -c user.name=fixture -c user.email=fixture@example.invalid commit --allow-empty -qm fixture
    unset env(GIT_AUTHOR_DATE) env(GIT_COMMITTER_DATE) env(SOURCE_DATE_EPOCH)
    set commitEpoch [exec git -C .. show -s --format=%ct HEAD]
    shellVersion shell-version
    check "local Git fallback maintained" {[string first "@TIME\n$commitEpoch\n" [get shell-version]] >= 0}
    file mkdir ../.bk
    shellVersion shell-version
    check "Git root precedence over BK marker" {[string first "@TIME\n$commitEpoch\n" [get shell-version]] >= 0}
    set nested [file join $work source nested-release src]
    file mkdir $nested [file join $work source nested-release scripts]
    file copy -- [file join $root scripts gen-version.tcl] [file join $work source nested-release scripts]
    file copy -- [file join $root src version.sh] $nested
    set previous [pwd]
    cd $nested
    shellVersion shell-version
    check "plain source does not use ancestor Git epoch" {[string first "@TIME\n$commitEpoch\n" [get shell-version]] < 0}
    cd $previous
    # Check actual extracted Make recipe in both layouts, including failed
    # generation preserving previous complete metadata and removing temp.
    set source [pwd]
    set object [file join $work obj]
    recipe [file join $root src Makefile] {version: version.sh } [file join $source fixture.mk]
    recipe [file join $root src Makefile.objects] {version: $(BK_OBJECT_SRCDIR)/version.sh } [file join $object fixture.mk]
    foreach dir [list $source $object] {
        set env(SOURCE_DATE_EPOCH) 000123
        exec {*}$makeCommand -s -C $dir -f fixture.mk "BUILD_TCLSH=$native" "BK_OBJECT_SRCDIR=$source" version
        set output [file join $dir version]
        set valid [expected 123 19700101000203]
        check "actual version recipe output $dir" {[get $output] eq $valid}
        file mtime $output 100
        exec {*}$makeCommand -s -C $dir -f fixture.mk "BUILD_TCLSH=$native" "BK_OBJECT_SRCDIR=$source" version
        check "actual recipe leaves unchanged output" {[file mtime $output] == 100}
        set env(SOURCE_DATE_EPOCH) invalid
        check "actual recipe rejects invalid metadata" {[catch {exec {*}$makeCommand -s -C $dir -f fixture.mk "BUILD_TCLSH=$native" "BK_OBJECT_SRCDIR=$source" version}]}
        check "actual recipe preserves previous output and cleans temp" {[get $output] eq $valid && ![file exists "$output.tmp"]}
    }
    puts "PASS: $checks native Tcl/Unix plain version metadata and production Make-recipe checks"
} finally {
    cd $old
    file delete -force -- $work
}
