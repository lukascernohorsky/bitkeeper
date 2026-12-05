# Search bar used by the check-in tool.

proc bk_initSearch {} {
    global _bk _bk_search_case _bk_search_highlight
    if {$_bk(w_search) eq ""} {return}
    set bar "$_bk(w_top).__searchBar"
    set _bk(w_searchBar) $bar
    set _bk(search_idx) {1.0 1.0}
    set _bk_search_case 0
    set _bk_search_highlight 0

    bind BK <colon> {toggleSearchBar %W 0 0}
    bind BK <slash> {toggleSearchBar %W 0 1}
    foreach modifier {Control Command} {
        catch {bind BK <$modifier-g> {toggleSearchBar %W 1 0}}
        catch {bind BK <$modifier-s> {toggleSearchBar %W 1 1}}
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
        -variable ::_bk_search_case
    pack $bar.buttons.next $bar.buttons.prev $bar.buttons.highlight $bar.buttons.matchCase -side left
    bind $bar.e <Escape> closeSearchBar
}

proc toggleSearchBar {widget force search} {
    global _bk
    if {
        !$force && [winfo class $widget] in {Entry TEntry Text} &&
        [$widget cget -state] eq "normal"
    } {return}

    set bar $_bk(w_searchBar)
    if {$search} {
        $bar.l configure -text "Find:"
        bind $bar.e <Key> {after idle {searchMatch 1 1}}
        bind $bar.e <Return> {searchMatch 1}
        bind $bar.e <Shift-Return> {searchMatch -1}
        foreach modifier {Control Command} {
            catch {bind $bar.e <$modifier-n> {searchMatch 1}}
            catch {bind $bar.e <$modifier-p> {searchMatch -1}}
        }
        grid $bar.buttons
    } else {
        $bar.l configure -text "Go To Line:"
        foreach event {Key Shift-Return Control-n Control-p Command-n Command-p} {
            catch {bind $bar.e <$event> {}}
        }
        bind $bar.e <Return> searchGoto
        grid remove $bar.buttons
    }
    grid $bar -column 0 -columnspan 100 -sticky ew
    $bar.e selection range 0 end
    update idletasks
    focus -force $bar.e
}

proc closeSearchBar {} {
    global _bk
    grid remove $_bk(w_searchBar)
    focus -force $_bk(w_search)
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
    if {!$typeAhead} {set _bk(search_idx) [list $index $end]}
    $text tag add searchMatch $index $end
    $text see $index
}

proc searchToggleHighlight {} {
    global _bk _bk_search_highlight _bk_search_case
    set text $_bk(w_search)
    $text tag remove searchHighlight 1.0 end
    if {!$_bk_search_highlight} {return}
    set phrase [$_bk(w_searchBar).e get]
    set opts {-all -count lengths}
    if {!$_bk_search_case} {lappend opts -nocase}
    if {[catch {$text search {*}$opts -- $phrase 1.0 end} indices]} {return}
    foreach index $indices length $lengths {
        $text tag add searchHighlight $index "$index + $length chars"
    }
}
