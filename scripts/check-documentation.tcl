#!/usr/bin/env tclsh
# Static checks for the maintained Markdown documents and man1 help topics.
package require Tcl 8.6

proc problem {path message} {
    incr ::errors
    puts stderr "$path: $message"
}

proc readText {path} {
    set fd [open $path r]
    try {
        fconfigure $fd -encoding utf-8
        return [read $fd]
    } finally {
        close $fd
    }
}

proc markdownFiles {dir} {
    set files {}
    foreach file [lsort [glob -nocomplain -directory $dir *]] {
        if {[file type $file] eq "link"} { continue }
        if {[file isdirectory $file]} {
            lappend files {*}[markdownFiles $file]
        } elseif {[string equal -nocase [file extension $file] ".md"]} {
            lappend files $file
        }
    }
    return $files
}

proc checkMarkdown {path} {
    set number 0
    set fence ""
    foreach line [split [readText $path] "\n"] {
        incr number
        if {[regexp {^ {0,3}(\x60{3,}|~{3,})(.*)$} $line -> marker tail]} {
            if {$fence eq ""} {
                set fence $marker
            } elseif {[string index $marker 0] eq [string index $fence 0] &&
                      [string length $marker] >= [string length $fence] &&
                      [string trim $tail] eq ""} {
                set fence ""
            }
            continue
        }
        if {$fence ne "" || [regexp {^(\t| {4})} $line]} { continue }
        # Scope: simple inline links/images with no spaces or nested parentheses.
        # Strip inline code spans; do not interpret examples as links.
        regsub -all {\x60[^\x60]*\x60} $line "" line
        foreach {match target} [regexp -all -inline {\]\(([^)[:space:]]+)\)} $line] {
            if {[regexp {^([a-zA-Z][a-zA-Z0-9+.-]*:|/|#)} $target]} { continue }
            set local [lindex [split $target "#"] 0]
            if {$local eq "" || [string first "%" $local] >= 0 ||
                [string first "(" $local] >= 0} { continue }
            incr ::linkCount
            set resolved [file normalize [file join [file dirname $path] $local]]
            set prefix [string map {\\ /} $::root]
            if {$resolved ne $::root &&
                [string first "$prefix/" [string map {\\ /} $resolved]] != 0} {
                problem "$path:$number" "link outside repository: $target"
            } elseif {![file exists $resolved]} {
                problem "$path:$number" "missing link target: $target"
            }
        }
    }
    if {$fence ne ""} { problem $path "unclosed Markdown fence" }
}

proc addAlias {alias page location} {
    if {[dict exists $::aliases $alias]} {
        problem $location "duplicate help alias '$alias' (also [dict get $::aliasLocations $alias])"
    } else {
        dict set ::aliases $alias $page
        dict set ::aliasLocations $alias $location
        dict lappend ::pageAliases $page $alias
    }
}

proc checkManuals {} {
    set pages [lsort [glob -nocomplain -directory [file join $::root man man1] bk-*.1]]
    if {![llength $pages]} { error "No man/man1/bk-*.1 files" }
    set refs {}
    foreach page $pages {
        set name [file rootname [file tail $page]]
        set topic [string range $name 3 end]
        foreach alias [list $topic $topic.1 $name $name.1] {
            addAlias $alias $page $page
        }
        set number 0
        foreach line [split [readText $page] "\n"] {
            incr number
            if {[regexp {^\.\\"\s+help://(.+)$} $line -> alias]} {
                addAlias $alias $page "$page:$number"
            }
            if {[regexp {^\.SA\s+(\S+)\s*$} $line -> topic]} {
                lappend refs [list "$page:$number" $topic]
            }
        }
    }
    foreach ref $refs {
        lassign $ref path topic
        incr ::refCount
        if {![dict exists $::aliases $topic]} {
            problem $path "missing help topic: $topic"
        }
    }
    return [llength $pages]
}

# The summary generator creates groups named by the production Makefile
# SUM order. Read the simple declaration as data, never run Make or Tcl
# from the input; the help2sum generator adds the four All synonyms.
proc summaryGroups {} {
    set path [file join $::root man man2help Makefile]
    set groups {}
    set declarations 0
    foreach line [split [readText $path] "\n"] {
        if {[regexp {^SUM[ \t]*=[ \t]*(.+)$} $line -> value]} {
            incr declarations
            foreach section [regexp -all -inline {\S+} $value] {
                if {![regexp {^[A-Za-z0-9-]+$} $section]} {error "Invalid help summary section: $section"}
                set aliases [list $section $section.sum]
                if {$section eq "All"} {lappend aliases topics topic command commands}
                dict set groups $section [lsort $aliases]
            }
        }
    }
    if {$declarations != 1 || ![dict exists $groups All]} {
        error "Expected one production SUM declaration including All"
    }
    return $groups
}

proc checkGeneratedGroup {path group summaries} {
    set owners {}
    foreach alias $group {
        if {[dict exists $::aliases $alias]} {
            dict set owners [dict get $::aliases $alias] 1
        }
    }
    if {[dict size $owners] > 1} {
        problem $path "generated help entry mixes aliases from different manuals: $group"
    } elseif {[dict size $owners] == 1} {
        set owner [lindex [dict keys $owners] 0]
        if {[lsort $group] ne [lsort [dict get $::pageAliases $owner]]} {
            problem $path "generated help aliases do not match one complete manual: [file tail $owner]"
        }
    } else {
        set sorted [lsort $group]
        if {$sorted ni [dict values $summaries]} {
            problem $path "unknown or incomplete generated summary alias group: $group"
        }
    }
}

proc checkGenerated {path} {
    set seen {}
    set group {}
    set summaries [summaryGroups]
    set number 0
    set state start
    foreach line [split [readText $path] "\n"] {
        incr number
        if {[regexp {^help://(.+)$} $line -> alias]} {
            if {$state eq "body"} { problem "$path:$number" "new alias before end marker" }
            if {[dict exists $seen $alias]} {
                problem "$path:$number" "duplicate generated help alias: $alias"
            }
            dict set seen $alias 1
            lappend group $alias
            set state aliases
        } elseif {$line eq {$}} {
            if {$state ne "body"} { problem "$path:$number" "empty help entry or unexpected end marker" }
            checkGeneratedGroup "$path:$number" $group $summaries
            set group {}
            set state start
        } elseif {$line ne ""} {
            if {$state eq "start"} { problem "$path:$number" "help text without alias" }
            set state body
        }
    }
    if {$state ne "start"} { problem $path "unterminated help entry" }
    foreach alias [dict keys $::aliases] {
        if {![dict exists $seen $alias]} { problem $path "missing generated help alias: $alias" }
    }
    puts "Generated help: [dict size $seen] unique aliases"
}

set root [file dirname [file dirname [file normalize [info script]]]]
set generated ""
if {[llength $argv] == 2 && [lindex $argv 0] eq "--help-file"} {
    set generated [file normalize [lindex $argv 1]]
} elseif {[llength $argv] != 0} {
    puts stderr "Usage: tclsh scripts/check-documentation.tcl ?--help-file path?"
    exit 2
}
set errors 0
set linkCount 0
set refCount 0
set aliases {}
set aliasLocations {}
set pageAliases {}
if {[catch {
    set docs [list [file join $root README.md] {*}[markdownFiles [file join $root doc]] \
        {*}[markdownFiles [file join $root packaging]]]
    foreach path $docs { checkMarkdown $path }
    set pageCount [checkManuals]
    if {$generated ne ""} { checkGenerated $generated }
    puts "Checked [llength $docs] Markdown files, $linkCount local links, $pageCount manuals, $refCount SEE ALSO references; $errors errors."
} message]} {
    puts stderr "Documentation check failed: $message"
    exit 2
}
exit [expr {$errors != 0}]
