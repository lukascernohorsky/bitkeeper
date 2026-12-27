#!/usr/bin/env tclsh
# Exercise the documentation checker without a repository build or network.
package require Tcl 8.6

proc writeFile {path contents} {
    file mkdir [file dirname $path]
    set fd [open $path w]
    try {
        fconfigure $fd -encoding utf-8
        puts -nonewline $fd $contents
    } finally {
        close $fd
    }
}

proc expect {name expected args} {
    set code [catch {
        exec [info nameofexecutable] $::checker {*}$args 2>@1
    } result options]
    if {!$code} {
        set status 0
    } elseif {[lindex [dict get $options -errorcode] 0] eq "CHILDSTATUS"} {
        set status [lindex [dict get $options -errorcode] 2]
    } else {
        error "$name: could not run checker: $result"
    }
    if {$status != $expected} {
        error "$name: expected status $expected, got $status:\n$result"
    }
    puts "PASS: $name"
}

set temp [file tempfile root]
close $temp
file delete $root
file mkdir $root
set checker [file join $root scripts check-documentation.tcl]
set original [file join [file dirname [file normalize [info script]]] check-documentation.tcl]
set readme [file join $root README.md]
set alpha [file join $root man man1 bk-alpha.1]
set beta [file join $root man man1 bk-beta.1]
set generated [file join $root bkhelp.txt]

try {
    file mkdir [file dirname $checker]
    file copy -- $original $checker
    file mkdir [file join $root doc] [file join $root packaging]
    set goodMarkdown "# Example\n\n\[doc\](doc/guide.md)\n\n\x60\x60\x60sh\n\[not a link\](missing)\n\x60\x60\x60\n"
    set goodAlpha ".SH NAME\nbk alpha\n.\\\" help://alpha alias\n.SA beta\n"
    set goodBeta ".SH NAME\nbk beta\n"
    writeFile $readme $goodMarkdown
    writeFile [file join $root doc guide.md] "# Guide\n"
    writeFile $alpha $goodAlpha
    writeFile $beta $goodBeta
    writeFile [file join $root man man2help Makefile] "SUM = All Overview\n"
    set goodHelp ""
    foreach topic {alpha beta} {
        foreach alias [list $topic $topic.1 bk-$topic bk-$topic.1] {
            append goodHelp "help://$alias\n"
        }
        if {$topic eq "alpha"} { append goodHelp "help://alpha alias\n" }
        append goodHelp "Body for $topic\n\$\n"
    }
    writeFile $generated $goodHelp

    expect valid 0
    expect valid-generated 0 --help-file $generated
    set summary "help://All\nhelp://All.sum\nhelp://topics\nhelp://topic\nhelp://command\nhelp://commands\nAll summary\n\$\nhelp://Overview\nhelp://Overview.sum\nOverview summary\n\$\n"
    writeFile $generated "$summary$goodHelp"
    expect valid-summary-groups 0 --help-file $generated

    # These three fixtures retain exactly the same distinct global alias
    # inventory. The old checker accepted every one.
    set displaced [string map [list "help://alpha alias\n" "" "help://bk-beta.1\n" "help://bk-beta.1\nhelp://alpha alias\n"] $goodHelp]
    writeFile $generated $displaced
    expect alias-moved-to-other-manual 1 --help-file $generated
    set split [string map [list "help://alpha alias\n" "Split body\n\$\nhelp://alpha alias\n"] $goodHelp]
    writeFile $generated $split
    expect manual-aliases-split 1 --help-file $generated
    set merged [string map [list "Body for alpha\n\$\n" ""] $goodHelp]
    writeFile $generated $merged
    expect manual-alias-groups-merged 1 --help-file $generated
    set mixed [string map [list "help://alpha alias\n" "" "help://commands\n" "help://commands\nhelp://alpha alias\n"] "$summary$goodHelp"]
    writeFile $generated $mixed
    expect summary-mixed-with-manual 1 --help-file $generated
    writeFile $generated "help://unknown\nhelp://unknown.sum\nUnknown summary\n\$\n$goodHelp"
    expect unknown-summary-group 1 --help-file $generated
    writeFile $generated [string map [list "help://All.sum\n" ""] "$summary$goodHelp"]
    expect incomplete-summary-group 1 --help-file $generated
    writeFile $generated $goodHelp

    writeFile $readme "$goodMarkdown\n\[broken\](missing.md)\n"
    expect missing-link 1
    writeFile $readme "$goodMarkdown\n\x60\x60\x60\n"
    expect unclosed-fence 1
    writeFile $readme $goodMarkdown

    writeFile $alpha "$goodAlpha.SA missing\n"
    expect missing-topic 1
    writeFile $alpha $goodAlpha
    writeFile $beta "$goodBeta.\\\" help://alpha alias\n"
    expect duplicate-source-alias 1
    writeFile $beta $goodBeta

    writeFile $generated "$goodHelp\nhelp://alpha\nDuplicate\n\$\n"
    expect duplicate-generated-alias 1 --help-file $generated
    writeFile $generated [string map {"help://alpha alias\n" ""} $goodHelp]
    expect missing-generated-alias 1 --help-file $generated
    writeFile $generated [string range $goodHelp 0 end-2]
    expect unterminated-generated-entry 1 --help-file $generated
    expect bad-arguments 2 --unknown

    puts "Documentation checker fixture tests passed."
} finally {
    file delete -force -- $root
}
