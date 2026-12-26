#!/usr/bin/env tclsh
# Tcl translation of listbox.l using ttk::treeview

namespace eval ::ListBox {}

namespace eval ::ListBoxState {
    variable data
}

proc ListBox_init {pathName args} {
    namespace eval ::ListBoxState {}
    variable ::ListBoxState::data

    array set opts {-redraw 1 -state normal}
    if {[llength $args]} {
        array set opts $args
    }

    set self $pathName
    set data($self,rowCount) 0
    set data($self,itemList) {}
    set data($self,state) $opts(-state)
    set data($self,redraw) [expr {$opts(-redraw) ? 1 : 0}]
    set data($self,selected) ""

    set w_table ${self}.table
    set w_vscroll ${self}.vscroll
    set w_hscroll ${self}.hscroll

    ttk::frame $self
    ttk::treeview $w_table \
        -show tree \
        -columns {text} \
        -selectmode browse \
        -yscrollcommand [list $w_vscroll set] \
        -xscrollcommand [list $w_hscroll set]
    $w_table column #0 -anchor w -stretch 1 -minwidth 40

    ttk::scrollbar $w_vscroll -orient vertical -command [list $w_table yview]
    ttk::scrollbar $w_hscroll -orient horizontal -command [list $w_table xview]

    grid $w_table -row 0 -column 0 -sticky nesw
    grid $w_vscroll -row 0 -column 1 -sticky ns
    grid $w_hscroll -row 1 -column 0 -sticky ew
    grid rowconfigure $self 0 -weight 1
    grid columnconfigure $self 0 -weight 1

    bind $self <Destroy> [list ListBox::_forget $self]
    bind $w_table <<TreeviewSelect>> [list ListBox::_handleSelect $self %W]
    bind $w_table <ButtonRelease-1> [list ListBox::_handleClick $self %W %x %y]

    set data($self,w_path) $self
    set data($self,w_table) $w_table
    set data($self,w_vscroll) $w_vscroll
    set data($self,w_hscroll) $w_hscroll

    return $self
}

proc ListBox::_forget {self} {
    variable ::ListBoxState::data
    foreach id $data($self,itemList) {
        foreach key {text image bg fg font data} {
            unset -nocomplain data($self,item,$id,$key)
        }
    }
    foreach key {rowCount itemList state redraw selected w_path w_table w_vscroll w_hscroll} {
        unset -nocomplain data($self,$key)
    }
}

proc ListBox_bind {self args} {
    variable ::ListBoxState::data
    set w_table $data($self,w_table)
    return [eval [linsert $args 0 bind $w_table]]
}

proc ListBox_cget {self option} {
    variable ::ListBoxState::data
    switch -- $option {
        -redraw {return $data($self,redraw)}
        -state {return $data($self,state)}
        default {return ""}
    }
}

proc ListBox_configure {self args} {
    variable ::ListBoxState::data
    foreach {option value} $args {
        switch -- $option {
            -redraw {set data($self,redraw) [expr {$value ? 1 : 0}]}
            -state {
                set data($self,state) $value
                if {$value eq "disabled"} {ListBox_selectionClear $self}
            }
            default {
                set w_table $data($self,w_table)
                catch {$w_table configure $option $value}
            }
        }
    }
}

proc ListBox_grid {self args} {
    set w_path $self
    if {[string match -* [lindex $args 0]]} {
        return [eval [linsert $args 0 grid $w_path]]
    }
    set parent [lindex $args 0]
    set rest [lrange $args 1 end]
    return [eval [linsert $rest 0 grid $parent $w_path]]
}

proc ListBox_itemDelete {self args} {
    variable ::ListBoxState::data
    set w_table $data($self,w_table)
    foreach itemName $args {
        set idx [ListBox_index $self $itemName]
        if {$idx < 0} continue
        $w_table delete [list $itemName]
        set data($self,itemList) [lreplace $data($self,itemList) $idx $idx]
        set data($self,selected) [lindex [$w_table selection] 0]
        foreach key {text image bg fg font data redraw} {
            catch {unset data($self,item,$itemName,$key)}
        }
    }
    ListBox_redraw $self
}

proc ListBox_exists {self itemName} {
    variable ::ListBoxState::data
    return [info exists data($self,item,$itemName,text)]
}

proc ListBox_index {self itemName} {
    variable ::ListBoxState::data
    set idx [lsearch -exact $data($self,itemList) $itemName]
    return $idx
}

proc ListBox_itemInsert {self idx args} {
    variable ::ListBoxState::data
    set w_table $data($self,w_table)
    array set opts {-background "" -foreground "" -text "" -data "" -image "" -id "" -font ""}
    if {[llength $args]} {
        array set opts $args
    }
    set next [expr {$data($self,rowCount) + 1}]
    set id $opts(-id)
    if {$id eq ""} {
        while {[$w_table exists item$next]} {incr next}
        set id item$next
    }
    foreach {short long} {-bg -background -fg -foreground} {
        if {[info exists opts($short)]} {set opts($long) $opts($short)}
    }

    # Let Tk validate the ID, index and image before publishing the row.
    set tags [ListBox::_tags $self $opts(-background) $opts(-foreground) $opts(-font)]
    $w_table insert {} $idx -id $id -text $opts(-text) -image $opts(-image) -tags $tags
    set data($self,rowCount) $next
    set data($self,itemList) [$w_table children {}]
    foreach {key option} {text -text image -image bg -background fg -foreground font -font data -data} {
        set data($self,item,$id,$key) $opts($option)
    }

    return $id
}

proc ListBox_item {self index} {
    variable ::ListBoxState::data
    if {$index eq "end"} {
        set idx [expr {[llength $data($self,itemList)] - 1}]
    } else {
        set idx $index
    }
    if {$idx < 0 || $idx >= [llength $data($self,itemList)]} {
        return ""
    }
    return [lindex $data($self,itemList) $idx]
}

proc ListBox_itemcget {self itemName option} {
    variable ::ListBoxState::data
    if {![ListBox_exists $self $itemName]} {return ""}
    switch -- $option {
        -data {return $data($self,item,$itemName,data)}
        -text {return $data($self,item,$itemName,text)}
        -image {return $data($self,item,$itemName,image)}
        default {return ""}
    }
}

proc ListBox_itemconfigure {self itemName args} {
    variable ::ListBoxState::data
    if {![ListBox_exists $self $itemName]} {return ""}
    foreach {option value} $args {
        switch -- $option {
            -data {set data($self,item,$itemName,data) $value}
            -text {set data($self,item,$itemName,text) $value}
            -image {set data($self,item,$itemName,image) $value}
            -font {set data($self,item,$itemName,font) $value}
            -background {set data($self,item,$itemName,bg) $value}
            -foreground {set data($self,item,$itemName,fg) $value}
            default {}
        }
    }
    ListBox::_updateItem $self $itemName
    return [lindex $args end]
}

proc ListBox_items {self} {
    variable ::ListBoxState::data
    return $data($self,itemList)
}

proc ListBox_pack {self args} {
    if {[string match -* [lindex $args 0]]} {
        return [eval [linsert $args 0 pack $self]]
    }
    set parent [lindex $args 0]
    set rest [lrange $args 1 end]
    return [eval [linsert $rest 0 pack $parent $self]]
}

proc ListBox_redraw {self} {
    # Treeview redraws automatically; nothing explicit needed.
    return
}

proc ListBox_see {self itemName} {
    variable ::ListBoxState::data
    if {![ListBox_exists $self $itemName]} {return ""}
    $data($self,w_table) see $itemName
    return $itemName
}

proc ListBox_select {self itemName} {
    variable ::ListBoxState::data
    if {![ListBox_exists $self $itemName]} {return}
    set data($self,selected) $itemName
    set w_table $data($self,w_table)
    $w_table selection set [list $itemName]
    ListBox_see $self $itemName
}

proc ListBox_selectionClear {self} {
    variable ::ListBoxState::data
    set w_table $data($self,w_table)
    $w_table selection remove [$w_table selection]
    set data($self,selected) ""
}

proc ListBox_selectionGet {self} {
    variable ::ListBoxState::data
    return $data($self,selected)
}

proc ListBox_selectionSet {self first last} {
    variable ::ListBoxState::data
    set items {}
    for {set i $first} {$i <= $last} {incr i} {
        set itm [ListBox_item $self $i]
        if {$itm ne ""} {lappend items $itm}
    }
    if {[llength $items]} {
        $data($self,w_table) selection set $items
        set data($self,selected) [lindex $items 0]
    }
}

proc ListBox_Click {self x y} {
    # Compatibility stub; events are generated by _handleClick.
    ListBox::_handleClick $self $::ListBoxState::data($self,w_table) $x $y
}

proc ListBox_GetText {self row col} {
    # Compatibility stub returning text for row
    set item [ListBox_item $self $row]
    if {$item eq ""} {return ""}
    return [ListBox_itemcget $self $item -text]
}

proc ListBox_RedrawRows {first} {
    # No-op in Tcl implementation
    return
}

proc ListBox_GetCell {row option} {
    switch -- $option {
        -image {return "$row,0"}
        -text {return "$row,1"}
    }
    return ""
}

proc ListBox_ImageTag {i} {return ""}
proc ListBox_GetRowTag {i} {return ""}
proc ListBox_Redraw {} {return}

proc ListBox::_tags {self bg fg font} {
    variable ::ListBoxState::data
    set tags {}
    if {$bg ne "" || $fg ne "" || $font ne ""} {
        set tag "lb-[string map {:: _} $self]-$bg-$fg-$font"
        set w_table $data($self,w_table)
        if {[lsearch -exact [$w_table tag names] $tag] < 0} {
            $w_table tag configure $tag -background $bg -foreground $fg -font $font
        }
        lappend tags $tag
    }
    return $tags
}

proc ListBox::_updateItem {self itemName} {
    variable ::ListBoxState::data
    set w_table $data($self,w_table)
    set tags [ListBox::_tags $self $data($self,item,$itemName,bg) \
        $data($self,item,$itemName,fg) $data($self,item,$itemName,font)]
    $w_table item $itemName -text $data($self,item,$itemName,text) \
        -image $data($self,item,$itemName,image) -tags $tags
}

proc ListBox::_handleSelect {self widget} {
    variable ::ListBoxState::data
    if {$data($self,state) eq "disabled"} {
        return
    }
    set sel [$widget selection]
    set data($self,selected) [lindex $sel 0]
    if {[llength $sel]} {
        set item [lindex $sel 0]
        event generate $widget <<SelectItem>> -data $item
    }
}

proc ListBox::_handleClick {self widget x y} {
    variable ::ListBoxState::data
    if {$data($self,state) eq "disabled"} {
        return
    }
    set row [$widget identify row $x $y]
    if {$row eq ""} {return}
    set data($self,selected) $row
    set element [$widget identify element $x $y]
    if {$element in {image Treeitem.image}} {
        event generate $widget <<ClickIcon>> -data $row
    } else {
        event generate $widget <<SelectItem>> -data $row
    }
}
