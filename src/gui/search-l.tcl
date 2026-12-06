# Search bar used by the check-in tool.

proc bk_initSearch {top text before} {
    global _bk _bk_search_case _bk_search_highlight
    set _bk(w_search) $text
    set _bk(w_searchBefore) $before
    set bar $top.__searchBar
    set _bk(w_searchBar) $bar
    set _bk(search_idx) {1.0 1.0}
    set _bk_search_case 0
    set _bk_search_highlight 0

    bind $top <colon> {toggleSearchBar %W 0 0}
    bind $top <slash> {toggleSearchBar %W 0 1}
    foreach modifier {Control Command} {
        catch {bind $top <$modifier-g> {toggleSearchBar %W 1 0}}
        catch {bind $top <$modifier-s> {toggleSearchBar %W 1 1}}
    }

    $_bk(w_search) tag configure searchHighlight -background yellow
    $_bk(w_search) tag configure searchMatch -background green
    ttk::frame $bar
    ttk::label $bar.l
    ttk::entry $bar.e
    ttk::frame $bar.buttons
    ttk::label $bar.msg
    grid $bar.l -row 0 -column 0
    grid $bar.e -row 0 -column 1
    grid $bar.buttons -row 0 -column 2
    grid $bar.msg -row 0 -column 3 -padx {10 0}

    ttk::button $bar.buttons.next -text Next -takefocus 0 -command {searchMatch 1}
    ttk::button $bar.buttons.prev -text Previous -takefocus 0 -command {searchMatch -1}
    ttk::checkbutton $bar.buttons.highlight -text {Highlight all} -takefocus 0 \
        -variable ::_bk_search_highlight -command searchToggleHighlight
    ttk::checkbutton $bar.buttons.matchCase -text {Match case} -takefocus 0 \
        -variable ::_bk_search_case -command {searchMatch 1 1}
    pack $bar.buttons.next $bar.buttons.prev $bar.buttons.highlight $bar.buttons.matchCase -side left
    bind $bar.e <Escape> {closeSearchBar; break}
}

proc toggleSearchBar {widget force search} {
    global _bk
    if {
        !$force && [winfo class $widget] in {Entry TEntry Text TCombobox Spinbox TSpinbox} &&
        [$widget cget -state] eq "normal"
    } {return}

    set bar $_bk(w_searchBar)
    set _bk(search_mode) $search
    $bar.msg configure -text ""
    if {$search} {
        $bar.l configure -text "Find:"
        bind $bar.e <Key> {after idle searchTypeAhead}
        bind $bar.e <Return> {searchMatch 1; break}
        bind $bar.e <Shift-Return> {searchMatch -1; break}
        foreach modifier {Control Command} {
            catch {bind $bar.e <$modifier-n> {searchMatch 1; break}}
            catch {bind $bar.e <$modifier-p> {searchMatch -1; break}}
        }
        grid $bar.buttons
    } else {
        $bar.l configure -text "Go To Line:"
        foreach event {Key Shift-Return Control-n Control-p Command-n Command-p} {
            catch {bind $bar.e <$event> {}}
        }
        bind $bar.e <Return> {searchGoto; break}
        grid remove $bar.buttons
    }
    pack $bar -before $_bk(w_searchBefore) -fill x -padx 5
    $bar.e selection range 0 end
    update idletasks
    focus -force $bar.e
}

proc closeSearchBar {} {
    global _bk
    pack forget $_bk(w_searchBar)
    focus -force $_bk(w_search)
}

proc searchTypeAhead {} {
    global _bk
    if {[winfo ismapped $_bk(w_searchBar)] && $_bk(search_mode)} {searchMatch 1 1}
}

proc searchResetPreview {} {
    global _bk
    set _bk(search_idx) {1.0 1.0}
    searchTypeAhead
}

proc searchGoto {} {
    global _bk
    set bar $_bk(w_searchBar)
    set index [$bar.e get]
    $bar.msg configure -text ""
    if {[string is integer -strict $index]} {
        set index [expr {$index < 0 ? "end $index lines" : "1.0 + $index lines"}]
    }
    if {[catch {$_bk(w_search) see $index}]} {
        $bar.msg configure -text "Bad line number"
        return
    }
    $bar.e selection range 0 end
}

proc searchMatch {direction {typeAhead 0}} {
    global _bk _bk_search_case
    set bar $_bk(w_searchBar)
    set text $_bk(w_search)
    set phrase [$bar.e get]
    $text tag remove searchMatch 1.0 end
    $bar.msg configure -text ""
    if {$typeAhead} {searchToggleHighlight}
    if {$phrase eq ""} {return}

    set opts {-regexp -count length}
    if {!$_bk_search_case} {lappend opts -nocase}
    if {$direction < 0} {
        lappend opts -backwards
        set start [lindex $_bk(search_idx) 0]
        set stop 1.0
        set wrap end
        set message "Reached top of page, continued from bottom"
    } else {
        set start [lindex $_bk(search_idx) 1]
        set stop end
        set wrap 1.0
        set message "Reached end of page, continued from top"
    }
    set wrapped 0
    if {[catch {$text search {*}$opts -- $phrase $start $stop} index]} {set index ""}
    if {$index eq ""} {
        set wrapped 1
        if {[catch {$text search {*}$opts -- $phrase $wrap $stop} index]} {set index ""}
    }
    if {$index eq ""} {
        $bar.msg configure -text "Phrase not found"
        return
    }
    if {$wrapped} {$bar.msg configure -text $message}
    set end [$text index "$index + $length chars"]
    if {!$typeAhead} {
        set next $end
        if {!$length} {set next [$text index "$end + 1 char"]}
        set _bk(search_idx) [list $index $next]
    }
    $text tag add searchMatch $index $end
    $text see $index
}

proc searchToggleHighlight {} {
    global _bk _bk_search_highlight _bk_search_case
    set text $_bk(w_search)
    $text tag remove searchHighlight 1.0 end
    if {!$_bk_search_highlight} {return}
    set phrase [$_bk(w_searchBar).e get]
    if {$phrase eq ""} {return}
    set opts {-regexp -all -count lengths}
    if {!$_bk_search_case} {lappend opts -nocase}
    if {[catch {$text search {*}$opts -- $phrase 1.0 end} indices]} {return}
    foreach index $indices length $lengths {
        $text tag add searchHighlight $index "$index + $length chars"
    }
}
