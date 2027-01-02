# Copyright 1999-2006,2008-2016 BitMover, Inc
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

if {![info exists ::env(BK_DATA)] && [info exists ::env(BK_BIN)]} {
	set ::env(BK_DATA) $::env(BK_BIN)
}

if {[info exists ::env(BK_DEBUG_GUI)]} {
	proc InCommand {} {
		uplevel {puts "[string repeat { } [expr {[info level] - 1}]][info level 0]"}
	}

	proc newproc {name args body} {
		set body "InCommand\n$body"
		realproc $name $args $body
	}

	rename proc realproc
	rename newproc proc
}

if {![info exists ::env(BK_GUI_LEVEL)]
    || ![string is integer -strict $::env(BK_GUI_LEVEL)]} {
	set ::env(BK_GUI_LEVEL) 0
}
incr ::env(BK_GUI_LEVEL)

proc bk_toolname {} {
	if {[info exists ::tool_name]} {
		return $::tool_name
	}
	return [file tail [info script]]
}

proc bk_toplevel {} {
	if {[bk_toolname] eq "citool"} { return ".citool" }
	return "."
}

proc bk_initTheme {} \
{
	set bg [ttk::style lookup . -background]
	if {[llength [info commands ::bkappearance::classicBackground]]} {
		set bg [::bkappearance::classicBackground $bg]
	}
	if {[tk windowingsystem] eq "aqua"} {
		set bg systemSheetBackground
	}

	. configure -background $bg
	option add *background	$bg
	if {[info exists ::bkappearance::classicOptionBackground]} {
		set ::bkappearance::classicOptionBackground $bg
	}

	option add *Frame.background	$bg
	option add *Label.background	$bg
	option add *Toplevel.background	$bg
	option add *Listbox.background	#FFFFFF
	option add *Entry.background	#FFFFFF
	option add *Entry.borderWidth	1
	option add *Text.background	#FFFFFF
	## Work around a Tk bug in OS X.
	if {[tk windowingsystem] == "aqua"} {
		option add *Menu.background systemMenu
	}

	## Make the ReadOnly tag
	foreach event [bind Text] {
		set script [bind Text $event]
		if {[regexp -nocase {text(paste|insert|transpose)} $script]
		    || [regexp -nocase {%W (insert|delete|edit)} $script]} {
			continue
		}
		set script [string map {tk_textCut tk_textCopy} $script]
		bind ReadonlyText $event $script
	}
	bind ReadonlyText <Up>	    "%W yview scroll -1 unit; break"
	bind ReadonlyText <Down>    "%W yview scroll  1 unit; break"
	bind ReadonlyText <Left>    "%W xview scroll -1 unit; break"
	bind ReadonlyText <Right>   "%W xview scroll  1 unit; break"
	bind ReadonlyText <Prior>   "%W yview scroll -1 page; break"
	bind ReadonlyText <Next>    "%W yview scroll  1 page; break"
	bind ReadonlyText <Home>    "%W yview moveto 0; break"
	bind ReadonlyText <End>	    "%W yview moveto 1; break"
}

proc bk_init {} {
	set tool [bk_toolname]

	bk_initPlatform

	bk_initTheme

	## Include our tool name and Toplevel tags for .
	bindtags . [list $tool . Toplevel all]

	## Remove default Tk mouse wheel bindings.
	foreach event {MouseWheel 4 5} {
		foreach mod {"" Shift- Control- Command- Alt- Option-} {
			catch {bind Text <$mod$event> ""}
			catch {bind Listbox <$mod$event> ""}
		}
	}

	## Mouse wheel bindings
	if {[tk windowingsystem] eq "x11"} {
		bind all <4> {scrollMouseWheel %W y %X %Y -1}
		bind all <5> {scrollMouseWheel %W y %X %Y  1}
		bind all <Shift-4> {scrollMouseWheel %W x %X %Y -1}
		bind all <Shift-5> {scrollMouseWheel %W x %X %Y  1}

		bind wheel <4> {scrollMouseWheel %W y %X %Y -1}
		bind wheel <5> {scrollMouseWheel %W y %X %Y  1}
		bind wheel <Shift-4> {scrollMouseWheel %W x %X %Y -1}
		bind wheel <Shift-5> {scrollMouseWheel %W x %X %Y  1}
	} else {
		bind all <MouseWheel> {scrollMouseWheel %W y %X %Y %D}
		bind all <Shift-MouseWheel> {scrollMouseWheel %W x %X %Y %D}

		bind wheel <MouseWheel> {scrollMouseWheel %W y %X %Y %D}
		bind wheel <Shift-MouseWheel> {scrollMouseWheel %W x %X %Y %D}
	}

	if {[tk windowingsystem] eq "aqua"} {
		event add <<Redo>> <Command-Shift-z> <Command-Shift-Z>
	}

	bind Entry  <KP_Enter> {event generate %W <Return>}
	bind TEntry <KP_Enter> {event generate %W <Return>}
}

# Try to find the project root, limiting ourselves to 40 directories
proc cd2root { {startpath {}} } \
{
	set n 40
	if {$startpath != ""} {
		set dir $startpath
	} else {
		set dir "."
	}
	while {$n > 0} {
		set path [file join $dir BitKeeper etc]
		if {[file isdirectory $path]} {
			cd $dir
			return
		}
		set dir [file join $dir ..]
		incr n -1
	}
	return -1
}

proc cd2product {{path ""}} {
	set cmd [list exec bk root]
	if {$path ne ""} { lappend cmd $path }
	if {[catch { cd [{*}$cmd] } err]} {
		error "Cannot find a BitKeeper repository.\n$err"
	}
}

# Only implicit repository selections use this check. Explicit file/directory
# selection and user-requested navigation retain their historical behavior.
proc cd2implicitRoot {{standalone 0}} {
    set cmd [list exec bk root --gui-implicit]
    if {$standalone} { lappend cmd -S }
    if {[catch {{*}$cmd 2>@1} detail options]} {
        regsub {\n?child process exited abnormally$} $detail {} detail
        return -options $options $detail
    }
    cd $detail
}

proc resolveSymlink {filename} {
	catch {
		set original_path [file dirname $filename]
		set link_path [file readlink $filename]
		set filename [file join $original_path $link_path]
		# once we upgrade to tcl 8.4 we should also call 
		# [file normalize]...
	}
	return $filename
}

proc displayMessage {msg {exit {}}} \
{
	if {$exit != ""} {
		set title "Error"
		set icon "error"
	} else {
		set title "Info"
		set icon "info"
	}
	tk_messageBox -title $title -type ok -icon $icon -message $msg \
	    -parent [bk_toplevel]
	if {$exit == 1} {
		exit 1
	} else {
		return
	}
}

# Keep console diagnostics consistent for ordinary top-level CLI launches.
# GUI children and Windows still get a visible error presentation.
proc bk_message_console {} {
    return [expr {[info exists ::env(BK_REGRESSION)] ||
        ($::env(BK_GUI_LEVEL) == 1 && $::tcl_platform(platform) ne "windows")}]
}

proc message {message args} \
{
	if {[dict exists $args -exit]} {
		set exit [dict get $args -exit]
		dict unset args -exit
	}

	if {![dict exists $args -parent]} {
		dict set args -parent [bk_toplevel]
	}

	set forceGui 0
	if {[dict exists $args -gui]} {
	    set forceGui 1
	    dict unset args -gui
	}

	if {!$forceGui && [bk_message_console]} {
		if {[info exists ::env(BK_REGRESSION)]
		    && $::env(BK_GUI_LEVEL) > 1} {
			append message " (LEVEL: $::env(BK_GUI_LEVEL))"
		}
		puts stderr $message
	} else {
		tk_messageBox {*}$args -message $message
	}

	if {[info exists exit]} {
		exit $exit
	}
}

# Fatal startup failures occur before the staged tool's withdrawn root is
# visible. Return to the top-level Tk event loop with an independent error
# window, or print an ordinary terminal diagnostic and exit immediately.
proc bk_startupFailure {detail {parent .} {dialog .bkStartupError}} {
    if {[bk_message_console]} {
        message $detail -title "BitKeeper Error" -icon error -parent . -exit 1
        return
    }
    if {[winfo exists $parent] && [winfo viewable $parent]} {
        message $detail -title "BitKeeper Error" -icon error -parent $parent -exit 1
        return
    }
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

# usage: centerWindow pathName ?width height?
#
# If width and height are supplied the window will be set to
# that size and that size will be used to compute the location
# of the window. Otherwise the requested width and height of the
# window will be used.
proc centerWindow {w args} \
{

	set w [winfo toplevel $w]

	if {[llength $args] > 0} {
		set width [lindex $args 0]
		set height [lindex $args 1]
	} else {
		set width [winfo reqwidth $w]
		set height [winfo reqheight $w]
	}
	set x [expr {round(([winfo vrootwidth $w] - $width) /2)}]
	set y [expr {round(([winfo vrootheight $w] - $height) /2)}]

	wm geometry $w +${x}+${y}
}

# this proc attempts to center a given line number in a text widget;
# similar to the widget's "see" option but with the requested line
# always centered, if possible. The text widget "see" command only
# attempts to center a line if it is "far out of view", so we first
# try to scroll the requested line as far away as possible, then
# scroll it back. Kludgy, but it seems to work.
proc centerTextLine {w line} \
{
	set midline "[expr {int([$w index end-1c] / 2)}].0"
	if {$line > $midline} {
		$w see 1.0
	} else {
		$w see end
	}
	update idletasks
	$w see $line
}

# From a Cameron Laird post on usenet
proc print_stacktrace {} \
{
	set depth [info level]
	puts "Current call stack shows"
	for {set i 1} {$i < $depth} {incr i} {
		puts "\t[info level $i]"
	}
}

proc tmpfile {name} \
{
	global	tmp_dir tmp_files tmp_filecount

	set prefix [file join $tmp_dir "bk_${name}_[pid]"]
	set filename "${prefix}_[incr tmp_filecount].tmp"
	while {[file exists $filename]} {
		set filename "${prefix}_[incr tmp_filecount].tmp"
	}
	lappend tmp_files $filename
	return $filename
}

## Setup a trace to cleanup any temporary files as we exit.
proc cleanupTmpfiles {args} \
{
	catch {
		global	tmp_files
		foreach file $tmp_files {
			file delete -force $file
		}
	}
}
trace add exec exit enter cleanupTmpfiles

proc loadState {appname} \
{
	catch {::appState load $appname ::State}
}

proc saveState {appname} \
{
	catch {::appState save $appname ::State}
}

proc getScreenSize {{w .}} \
{
	return [winfo vrootwidth $w]x[winfo vrootheight $w]
}

proc trackGeometry {w1 w2 width height} \
{	
	global	gc app

	# The event was caused by a different widget
	if {$w1 ne $w2} {return}

	# We don't want to save the geometry if the user maximized
	# the window, so only save if it's a 'normal' resize operation.
	# XXX: Only works on MS Windows
	if {[wm state $w1] eq "normal"} {
		set min $gc($app.minsize)
		set res [getScreenSize $w1]
		if {$width < $min || $height < $min} {
			debugGeom "Geometry ${width}x${height} too small"
			return
		}
		# We can't get width/height from wm geometry because if the 
		# app is gridded, we'll get grid units instead of pixels.
		# The parameters (%w %h) however, seem to 
		# be correct on all platforms.
		foreach {- - ox x oy y} [goodGeometry [wm geometry $w1]] {break}
		set ::State(geometry@$res) "${width}x${height}${ox}${x}${oy}${y}"
		debugGeom "Remembering $::State(geometry@$res)"
	}
}

# See if a geometry string is good. Returns a list with 
# [width, height, ox, x, oy , y] where ox and oy are the sign
# of the geometry string (+|-)
proc goodGeometry {geometry} \
{
	if {[regexp \
    	    {(([0-9]+)[xX]([0-9]+))?(([\+\-])([\+\-]?[0-9]+)([\+\-])([\+\-]?[0-9]+))?} \
	    $geometry - - width height - ox x oy y]} {
		return [list $width $height $ox $x $oy $y]
	}
	return ""
}

proc debugGeom {args} \
{
	global env

	if {[info exists env(BK_DEBUG_GEOMETRY)]} {
		puts stderr [join $args " "]
	}
}

proc restoreGeometry {app {w .}} \
{
	global State gc env

	debugGeom "start"
	# track geometry changes 
	bindtags $w [concat "geometry" [bindtags $w]]
	bind geometry <Configure> [list trackGeometry $w %W %w %h]

	set rwidth [winfo vrootwidth $w]
	set rheight [winfo vrootheight $w]
	set res ${rwidth}x${rheight}
	debugGeom "res $res"

	# get geometry from the following priority list (most to least)
	# 1. -geometry on the command line (which means ::geometry)
	# 2. _BK_GEOM environment variable
	# 3. State(geometry@res) (see loadState && saveState)
	# 4. gc(app.geometry) (see config.tcl)
	# 5. App request (whatever Tk wants)
	# We stop at the first usable geometry...

	if {[info exists ::geometry] && 
	    ([set g [goodGeometry $::geometry]] ne "")} {
		debugGeom "Took ::geometry"
	} elseif {[info exists env(_BK_GEOM)] &&
	    ([set g [goodGeometry $env(_BK_GEOM)]] ne "")} {
		debugGeom "Took _BK_GEOM"
	} elseif {[info exists State(geometry@$res)] &&
	    ([set g [goodGeometry $State(geometry@$res)]] ne "")} {
		debugGeom "Took State"
	} elseif {[info exists gc($app.geometry)] &&
	    ([set g [goodGeometry $gc($app.geometry)]] ne "")} {
		debugGeom "Took app.geometry"
	}
	
	# now get the variables
	if {[info exists g]} {
		foreach {width height ox x oy y} $g {break}
		debugGeom "config: $width $height $ox $x $oy $y"
	} else {
		set width ""
		set x ""
	}
	
	if {$width eq ""} {
		# Recalculate requested geometry without dispatching
		# arbitrary input or channel callbacks during startup.
		update idletasks
		set width [winfo reqwidth $w]
		set height [winfo reqheight $w]
	}
	
	if {$x eq ""} {
		foreach {- - ox x oy y} [goodGeometry [wm geometry $w]] {break}
	}
	debugGeom "using: $width $height $ox $x $oy $y"
	
	# The geometry rules are different for each platform.
	# E.g. in Mac OS X negative positions for the geometry DO NOT
	# correspond to the lower right corner of the app, it's ALWAYS
	# the top left corner. (This will change with Tk-8.4.12 XXX)
	# Thus, we ALWAYS specify the geometry as top left corner for
	# BOTH the app and the screen. The math may be harder, but it'll
	# be right.

	# Usable space
	set ux $gc(padLeft)
	set uy $gc(padTop)
	set uwidth [expr {$rwidth - $gc(padLeft) - $gc(padRight)}]
	set uheight [expr {$rheight - $gc(padTop) 
	    - $gc(padBottom) - $gc(titlebarHeight)}]
	debugGeom "ux: $ux uy: $uy uwidth: $uwidth uheight: $uheight"
	debugGeom "padLeft $gc(padLeft) padRight $gc(padRight)"
	debugGeom "padTop $gc(padTop) padBottom $gc(padBottom)"
	debugGeom "titlebarHeight $gc(titlebarHeight)"

	# Normalize the app's position. I.e. (x, y) is top left corner of app
	if {$ox eq "-"} {set x [expr {$rwidth - $x - $width}]}
	if {$oy eq "-"} {set y [expr {$rheight - $y - $height}]}

	if {![info exists env(BK_GUI_OFFSCREEN)]} {
		# make sure 100% of the GUI is visible
		debugGeom "Size start $width $height"
		set width [expr {($width > $uwidth)?$uwidth:$width}]
		set height [expr {($height > $uheight)?$uheight:$height}]
		debugGeom "Size end $width $height"

		debugGeom "Pos start $x $y"
		if {$x < $ux} {set x $ux}
		if {$y < $uy} {set y $uy}
		if {($x + $width) > ($ux + $uwidth)} {
			debugGeom "1a $ox $x $oy $y"
			set x [expr {$ux + $uwidth - $width}]
			debugGeom "1b $ox $x $oy $y"
		}
		if {($y + $height) > ($uy + $uheight)} {
			debugGeom "2a $ox $x $oy $y"
			set y [expr {$uy + $uheight - $height}]
			debugGeom "2b $ox $x $oy $y"
		}
		debugGeom "Pos end $x $y"
	} else {
		debugGeom "Pos start offscreen $x $y"
		# make sure at least some part of the window is visible
		# i.e. we don't care about size, only position
		# if the app is offscreen, we pull it so that 1/10th of it
		# is visible
		if {$x > ($ux + $uwidth)} {
			set x [expr {$ux + $uwidth - int($uwidth/10)}]
		} elseif {($x + $width) < $ux} {
			set x $ux
		}
		if {$y > ($uy + $uheight)} {
			set y [expr {$uy + $uheight - int($uheight/10)}]
		} elseif {($y + $height) < $uy} {
			set y $uy
		}
		debugGeom "Pos end offscreen $x $y"
	}


	# Since we are setting the size of the window we must turn
	# geometry propagation off
	catch {grid propagate $w 0}
	catch {pack propagate $w 0}

	debugGeom "${width}x${height}"
	# Don't use [wm geometry] for width and height because it 
	# treats the arguments as grid units if the widget is in grid mode.
	$w configure -width $width -height $height

	debugGeom "+$x +$y"
	wm geometry $w +${x}+${y}
}

# this removes hardcoded newlines from paragraphs so that the paragraphs
# will wrap when placed in a widget that wraps (such as the description
# of a step)
proc wrap {text} \
{
	if {$::tcl_version >= 8.2} {
		set text [string map [list \n\n \001 \n { }] $text]
		set text [string map [list \001 \n\n] $text]
	} else {
		regsub -all "\n\n" $text \001 text
		regsub -all "\n" $text { } text
		regsub -all "\001" $text \n\n text
	}
	return $text
}

# get a message from the bkmsg.doc message catalog
proc getmsg {key args} \
{
	# do we want to return something like "lookup failed for xxx"
	# if the lookup fails? What we really need is something more
	# like real message catalogs, where I can supply messages that
	# have defaults.
	set data ""
	set cmd [list bk getmsg $key]
	if {[llength $args] > 0} {
		lappend cmd [lindex $args 0]
	}
	set err [catch {set data [eval exec $cmd]}]
	return $data
}

# usage: bgExec ?options? command ?arg? ?arg ..?
#
# this command exec's a program, waits for it to finish, and returns
# the exit code of the exec'd program.  Unlike a normal "exec" call, 
# while the pipe is running the event loop is active, allowing the 
# calling GUI to be refreshed as necessary. However, this proc will 
# not allow the user to interact with the calling program until it 
# returns, by doing a grab on an invisible window.
#
# Upon completion, stdout from the command is available in the global
# variable bgExec(stdout), and stderr is in bgExec(stderr)
#
#
# Options:
# 
# -output proc
#
#    proc is the name of a proc to be called whenever output is
#    generated by the command. The proc will be called with two
#    arguments: the file descriptor (useful as a unique identifier) and
#    the data that was read in.
#
# example: 
#
#    text .t ; pack .t
#    proc showOutput {f string} {
#        .t insert end $string
#        return $string
#    }
#    set exitStatus [bgExec -output showOutput ls]
#
# Side effects:
#
# while running, this creates a temporary window named .__grab__<fd>,
# where <fd> is the file description of the open pipe

namespace eval ::bgExec {}
interp alias {} ::bgExec {} ::bgExec::bgExec

proc ::bgExec::bgExec {args} \
{
	global bgExec errorCode

	set outhandler ""
	while {[llength $args] > 1} {
		set arg [lindex $args 0]
		switch -exact -- $arg {
			-output {
				set outhandler [lindex $args 1]
				set args [lrange $args 2 end]
			}
			--	{
				set args [lrange $args 1 end]
				break
			}
			default	{break}
		}
	}

	set stderrFile [tmpfile "bgexec-stderr"]
	set run_fd [open |[list {*}$args 2> $stderrFile] "r"]
	fconfigure $run_fd -blocking false
	fileevent $run_fd readable [namespace code [list readFile $run_fd]]

	set bgExec(handler) $outhandler
	set bgExec(stdout) ""
	set bgExec(stderr) ""
	set bgExec(status) 0

	# Create a small, invisible window, and do a grab on it
	# so the user can't interact with the main program.
	set grabWin .__grab__$run_fd
	frame $grabWin -width 1 -height 1 -background {} -borderwidth 0
	place $grabWin -relx 1.0 -x -2 -rely 1.0 -y -2
	after idle "if {\[winfo exists $grabWin]} {grab $grabWin}"

	# This variable is set by the code that gets run via the 
	# fileevent handler when we get EOF on the pipe.
	vwait bgExec(status)

	catch {destroy $grabWin}

	# The pipe must be reconfigured to blocking mode before
	# closing, or close won't wait for the process to end. If
	# close doesn't wait, we can't get the exit status.
	fconfigure $run_fd -blocking true
	set ::errorCode [list NONE]
	catch {close $run_fd}
	if {[info exists ::errorCode] && 
	    [lindex $::errorCode 0] == "CHILDSTATUS"} {
		set exitCode [lindex $::errorCode 2]
	} else {
		set exitCode 0
	}

	if {[file exists $stderrFile]} {
		set f [open $stderrFile r]
		set bgExec(stderr) [read $f]
		close $f
		file delete $stderrFile
	}

	unset bgExec(handler)
	unset bgExec(status)

	return $exitCode
}

proc ::bgExec::handleOutput {f string} \
{
	global bgExec

	if {[info exists bgExec(handler)] && $bgExec(handler) != ""} {
		set tmp [$bgExec(handler) $f $string]
		append bgExec(stdout) $tmp
	} else {
		append bgExec(stdout) $string
	}
}

proc ::bgExec::readFile {f} \
{
	global bgExec

	# The channel is readable; try to read it.
	set status [catch { gets $f line } result]

	if { $status != 0 } {
		# Error on the channel
		set bgExec(status) $status

	} elseif { $result >= 0 } {
		# Successfully read the channel
		handleOutput $f "$line\n"

	} elseif { [eof $f] } {
		# End of file on the channel
		set bgExec(status) 1

	} elseif { [fblocked $f] } {
		# Read blocked.  Just return

	} else {
		# Something else; should never happen.
		set bgExec(status) 2
	}
}

proc popupMessage {args} \
{
	if {[llength $args] == 1} {
		set option ""
		set message [lindex $args 0]
	} else {
		set option [lindex $args 0]
		set message [lindex $args 1]
	}

	# export BK_MSG_GEOM so the popup will show in the right
	# place...
	set parent [bk_toplevel]
	if {[winfo exists $parent] && [winfo viewable $parent]} {
		set x [expr {[winfo rootx $parent] + 40}]
		set y [expr {[winfo rooty $parent] + 40}]
		set ::env(BK_MSG_GEOM) "+${x}+${y}"
	}

	set tmp [tmpfile msg]
	set fp [open $tmp w]
	puts $fp $message
	close $fp

	# hopefully someday we'll turn the msgtool code into a library
	# so we don't have to exec. For now, though, exec works just fine.
	if {[info exists ::env(BK_REGRESSION)]} {
		# we are running in test mode; spew to stderr
		puts stderr $message
	} else {
		exec bk msgtool {*}$option -F $tmp
	}
}

# License Functions

proc checkLicense {license licsign1 licsign2 licsign3} \
{
	global dev_null

	# bk _eula -v has the side effect of popping up a messagebox
	# warning the user if the license is invalid. 
	set f [open "|bk _eula -v > $dev_null" w]
	puts $f "
	    license: $license
	    licsign1: $licsign1
	    licsign2: $licsign2
	    licsign3: $licsign3
	"

	set ::errorCode NONE
	catch {close $f}
		      
	if {($::errorCode == "NONE") || 
	    ([lindex $::errorCode 0] == "CHILDSTATUS" &&
	     [lindex $::errorCode 2] == 0)} {
		return 1
	}
	return 0
}

# Side Effect: the license data is put in the environment variable BK_CONFIG
proc getEulaText {license licsign1 licsign2 licsign3 text} \
{
	global env
	upvar $text txt

	# need to override any config currently in effect...
	set BK_CONFIG "logging:none!;"
	append BK_CONFIG "license:$license!;"
	append BK_CONFIG "licsign1:$licsign1!;"
	append BK_CONFIG "licsign2:$licsign2!;"
	append BK_CONFIG "licsign3:$licsign3!;"
	append BK_CONFIG "single_user:!;single_host:!;"
	set env(BK_CONFIG) $BK_CONFIG
	set r [catch {exec bk _eula -u} txt]
	if {$r} {set txt ""}
	return $r
}

proc normalizePath {path} \
{
	return [file join {*}[file split $path]]
}

# run 'script' for each line in the text widget
# binding 'var' to the contents of the line
# e.g.
#
# EACH_LINE .t myline {
#	puts $myline
# }
#
# would dump the contents of the text widget on stdout
# Note that 'myline' will still exist after the script
# is done. Also, if 'myline' existed before EACH_LINE
# is called, it will be stomped on.
proc EACH_LINE {widget var script} {
	upvar 1 $var line
	set lno 1.0
	while {[$widget compare $lno < [$widget index end]]} {
		set line [$widget get $lno "$lno lineend"]
		set lno [$widget index "$lno + 1 lines"]
		# careful, the script must be run at the end
		# because of 'continue' and 'break'
		uplevel 1 $script
	}
}

# Aqua stuff

proc AboutAqua {} \
{
	if {[winfo exists .aboutaqua]} {return}
	set version [exec bk version]
	toplevel .aboutaqua
	wm title .aboutaqua ""
	frame .aboutaqua.f
	::tk::unsupported::MacWindowStyle style .aboutaqua document {closeBox}
	label .aboutaqua.f.title \
	    -text "The BitKeeper Configuration Management System" \
	    -font {Helvetica 14 bold} \
	    -justify center
	label .aboutaqua.f.v \
	    -text $version \
	    -font {Helvetica 12 normal} \
	    -justify left
	label .aboutaqua.f.copyright \
	    -text "Copyright 2015 BitKeeper Inc." \
	    -font {Helvetica 11 normal} \
	    -justify center
	grid .aboutaqua.f.title -pady 2
	grid .aboutaqua.f.v -pady 2
	grid .aboutaqua.f.copyright -pady 2 -sticky we
	grid .aboutaqua.f  -padx 20 -pady 20 -sticky nswe
}

proc AquaMenus {} \
{
	menu .mb
	. configure -menu .mb
	menu .mb.apple -tearoff 0
	.mb.apple add command -label "About BitKeeper" -command AboutAqua
	.mb add cascade -menu .mb.apple
	menu .mb.help -tearoff 0
	.mb add cascade -menu .mb.help
	.mb.help add command \
	    -label "BitKeeper Help" -command {exec bk helptool &}
}

# Mac OS X needs a _real_ menubar 
if {[tk windowingsystem] eq "aqua"} {
	AquaMenus
}

proc GetTerminal {} {
	set term xterm
	if {[info exists ::env(TERMINAL)]} { set term $::env(TERMINAL) }
	if {[auto_execok $term] eq ""} { return }
	return $term
}

proc isComponent {path} {
	catch {exec bk repotype [file dirname $path]} res
	return [string equal $res "component"]
}

proc isChangeSetFile {path} {
	if {[file tail $path] eq "ChangeSet"
	    && [file isdir [file join [file dirname $path] BitKeeper etc]]} {
		return 1
	}
	return 0
}

proc sccsFile {type file} {
	return [file join [file dirname $file] SCCS $type.[file tail $file]]
}

proc sccsFileExists {type file} {
	set file [sccsFile $type $file]
	if {[catch {exec bk _test -f $file}]} { return 0 }
	return 1
}

proc inComponent {} {
    catch {exec bk repotype} res
    return [string equal $res "component"]
}

proc inRESYNC {} {
    set dir [file tail [exec bk root -S]]
    return [string equal $dir "RESYNC"]
}

## Attach any number of widgets (usually 2 diff widgets) to a single scrollbar.
## We remember the list of widgets for a given scrollbar and then make sure
## those widgets stay in sync when one of them is scrolled.
proc attachScrollbar {sb args} \
{
	global	gc

	set xy x
	if {[$sb cget -orient]  eq "vertical"} { set xy y }

	## Configure the scrollbar to call our custom scrolling function.
	$sb configure -command [list scrollWidgets $sb ${xy}view]

	## Keep track of which widgets are attached to this scrollbar
	## and then tell each widget what its new X/Y scrollcommand is.
	dict set gc(scrollbar.widgets) $sb $args
	foreach w $args {
		$w configure -${xy}scrollcommand [list setScrollbar $sb $w]
	}
}

## This gets called when you actually manipulate the scrollbar itself.  We
## just take the scrollbar, grab the list of widgets associated with it
## and scroll them all with the command given.
proc scrollWidgets {sb args} \
{
	global	gc

	## Just scroll everyone attached to the scrollbar with the same
	## command.
	foreach widg [dict get $gc(scrollbar.widgets) $sb] {
		$widg {*}$args
	}
}

## This gets called by an attached widget anytime something in the widget
## view has changed and it wants to update the scrollbar to tell it where
## it should be.  This happens on things like mousewheel movement and drag
## scrolling.
##
## Since the widget being controlled will already be moving by the proper
## amount, we just take any other widget in our list and make it match the
## exact coordinates that the primary widget is already at.
proc setScrollbar {sb w first last} \
{
	global	gc

	## Tell the scrollbar what to look like.
	$sb set $first $last
	if {![dict exists $gc(scrollbar.widgets) $sb]} { return }

	## Grab the current coordinates for the primary widget being scrolled.
	# A scrollbar controls only its own axis. Moving a peer to its
	# existing position can queue another Tk scroll callback, including
	# when both panes are empty. Avoid the redundant feedback.
	set view [expr {[$sb cget -orient] eq "vertical" ? "yview" : "xview"}]
	set position [lindex [$w $view] 0]
	foreach widg [dict get $gc(scrollbar.widgets) $sb] {
		if {$widg eq $w} { continue }
		if {[lindex [$widg $view] 0] != $position} {
			$widg $view moveto $position
		}
	}
}

proc scrollMouseWheel {w dir x y delta} \
{
	set widg [winfo containing $x $y]
	if {$widg eq ""} { set widg $w }

	switch -- [tk windowingsystem] {
	    "aqua"  { set delta [expr {-$delta}] }
	    "x11"   { set delta [expr {$delta * 3}] }
	    "win32" { set delta [expr {($delta / 120) * -3}] }
	}

	## If we fail to scroll the widget the mouse is
	## over for some reason, just scroll the widget
	## with focus.
	if {[catch {$widg ${dir}view scroll $delta units}]} {
		catch {$w ${dir}view scroll $delta units}
	}
}

proc isBinary { filename } \
{
    global	gc

    set fd [open $filename rb]
    set x  [read $fd $gc(ci.display_bytes)]
    catch {close $fd}
    return [regexp {[\x00-\x08\x0b\x0e-\x1f]} $x]
}

proc display_text_sizes {{onOrOff ""}} {
	if {$onOrOff ne ""} { set ::display_text_sizes $onOrOff }
	return $::display_text_sizes
}

set ::display_text_sizes on

proc displayTextSize {text w h} \
{
	if {!$::display_text_sizes} { return }
	if {![winfo exists $text] || ![info exists ::textWidgets($text,w)]} { return }

	set oldW $::textWidgets($text,w)
	set oldH $::textWidgets($text,h)

	## Check to see if size has changed.
	if {abs($w - $oldW) <= 2 && abs($h - $oldH) <= 2} { return }

	set ::textWidgets($text,w) $w
	set ::textWidgets($text,h) $h

	## Don't do anything on the initial draw.
	if {$oldW == 0 && $oldH == 0} { return }

	if {[info exists ::textSize($text)]} {
		after cancel $::textSize($text)
		unset ::textSize($text)
	}

	if {$w <= 1 && $h <= 1} { return }

	set font  [$text cget -font]
	set fontW [font measure $font 0]
	set fontH [dict get [font metrics $font] -linespace]
	if {$fontW <= 0 || $fontH <= 0} {return}

	set cwidth  [expr {$w / $fontW}]
	set cheight [expr {$h / $fontH}]

	if {$cwidth <= 1 || $cheight <= 1} { return }

	set label $text.__size
	place $label -x 0 -y 0
	$label configure -text "${cwidth}x${cheight}"

	set ::textSize($text) [after 1000 [list hideTextDisplaySize $text]]
}

proc hideTextDisplaySize {w} \
{
	unset -nocomplain ::textSize($w)
	if {[winfo exists $w.__size]} {place forget $w.__size}
}

proc forgetTextWidget {w} {
	if {[info exists ::textSize($w)]} {
		after cancel $::textSize($w)
		unset ::textSize($w)
	}
	unset -nocomplain ::textWidgets($w,w) ::textWidgets($w,h) ::textWidgets($w,mapped)
}

proc initTextWidget {w} {
	if {![info exists ::textWidgets($w,mapped)] ||
	    $::textWidgets($w,mapped) || ![winfo exists $w]} {return}
	set ::textWidgets($w,mapped) 1
	# Append: the tool may have its own geometry callback.
	bind $w <Configure> +[list displayTextSize %W %w %h]
}

## Trace new text widgets without replacing their existing Map, Configure
## or Destroy handlers. Install the size overlay only after initial map.
proc traceTextWidget {cmd code widget event} \
{
	if {$code != 0 || ![winfo exists $widget]} {return}
	set ::textWidgets($widget,w) 0
	set ::textWidgets($widget,h) 0
	set ::textWidgets($widget,mapped) 0
	bind $widget <Map> +[list initTextWidget %W]
	bind $widget <Destroy> +[list forgetTextWidget %W]
	label $widget.__size -relief solid -borderwidth 1 -background #FEFFE6
}
trace add exec text leave traceTextWidget


## This is actually overriding a core Tk proc that is called whenever
## the X11 paste selection code is called.  Where that code moves the
## insertion cursor before pasting, we just want to paste where the
## insert cursor already is.
proc ::tk::TextPasteSelection {w x y} \
{
    if {![catch {::tk::GetSelection $w PRIMARY} sel]} {
	    set oldSeparator [$w cget -autoseparators]
	    if {$oldSeparator} {
		    $w configure -autoseparators 0
		    $w edit separator
	    }
	    $w insert insert $sel
	    if {$oldSeparator} {
		    $w edit separator
		    $w configure -autoseparators 1
	    }
    }
    if {[$w cget -state] eq "normal"} {
	    focus $w
    }
}

## Override another Tk core proc.  Tk seems to think that on X11 we should
## not delete any current selection when pasting.  The more modern behavior
## is to always replace any current selection with the clipboard contents.
proc ::tk_textPaste {w} \
{
	global tcl_platform
	if {![catch {::tk::GetSelection $w CLIPBOARD} sel]} {
		set oldSeparator [$w cget -autoseparators]
		if {$oldSeparator} {
			$w configure -autoseparators 0
			$w edit separator
		}
		catch { $w delete sel.first sel.last }
		$w insert insert $sel
		if {$oldSeparator} {
			$w edit separator
			$w configure -autoseparators 1
		}
	}
}

# Close gaps between edit blocks whenever matching edge characters allow it.
proc shrink_gaps {text marksVar} {
	upvar 1 $marksVar marks
	set n [llength $marks]
	set a [lsearch -exact $marks 1]
	if {$a < 0} {return}
	set b $a
	while {$b < $n && [lindex $marks $b]} {incr b}
	while {$b < $n} {
		set next [lsearch -start $b -exact $marks 1]
		if {$next < 0} {return}
		set c [expr {$next - 1}]
		set d $next
		while {$d + 1 < $n && [lindex $marks $d+1]} {incr d}
		while {1} {
			lassign [list $a $b $c $d] a1 b1 c1 d1
			while {$b1 <= $c1 && [string index $text $a1] eq [string index $text $b1]} {
				incr a1
				incr b1
			}
			while {$b1 <= $c1 && [string index $text $c1] eq [string index $text $d1]} {
				incr c1 -1
				incr d1 -1
			}
			if {$b1 <= $c1} {
				set a [expr {$c + 1}]
				set b [expr {$d + 1}]
				break
			}
			for {set i $a} {$i < $b} {incr i} {lset marks $i 0}
			for {set i $a1} {$i < $b1} {incr i} {lset marks $i 1}
			for {set i $d} {$i > $c} {incr i -1} {lset marks $i 0}
			for {set i $d1} {$i > $c1} {incr i -1} {lset marks $i 1}
			set d $d1
			set c [expr {$a1 - 1}]
			set a $c
			while {$a >= 0 && ![lindex $marks $a]} {incr a -1}
			if {$a < 0} {
				set a $a1
				set b [expr {$d + 1}]
				break
			}
			set b [expr {$a + 1}]
			while {$a > 0 && [lindex $marks $a-1]} {incr a -1}
		}
	}
}

# Prefer edit blocks aligned to whitespace boundaries.
proc align_blocks {text marksVar} {
	upvar 1 $marksVar marks
	set n [llength $marks]
	set a 0
	while {$a < $n} {
		set a [lsearch -start $a -exact $marks 1]
		if {$a < 0} {return}
		set b $a
		while {$b < $n && [lindex $marks $b]} {incr b}
		set up 0
		while {$a-$up > 0 &&
		    ![lindex $marks [expr {$a-1-$up}]] &&
		    [string index $text [expr {$a-1-$up}]] eq [string index $text [expr {$b-1-$up}]]} {
			incr up
		}
		set down 0
		while {$b+$down < $n &&
		    ![lindex $marks $b+$down] &&
		    [string index $text $a+$down] eq [string index $text $b+$down]} {
			incr down
		}
		set shift 0
		if {$up + $down > 0} {
			set best Inf
			for {set i [expr {-$up}]} {$i <= $down} {incr i} {
				set segment [string range $text $a+$i [expr {$b+$i-1}]]
				set middle [string trimleft $segment]
				set cost [expr {2 * ([string length $segment] - [string length $middle])}]
				set segment [string trimright $middle]
				incr cost [expr {[string length $middle] - [string length $segment]}]
				incr cost [expr {3 * [regexp -all {\s} $segment]}]
				if {$cost <= $best} {
					set best $cost
					set shift $i
				}
			}
			if {$shift} {
				for {set i $a} {$i < $b} {incr i} {lset marks $i 0}
				for {set i [expr {$a+$shift}]} {$i < $b+$shift} {incr i} {
					lset marks $i 1
				}
			}
		}
		set a [expr {$b+$shift}]
	}
}

proc align_hunks {left right hunks} {
	set x 0
	set y 0
	set lastLeft 0
	set lastRight 0
	set result {}
	foreach hunk $hunks {
		lassign $hunk li ri ll rl
		set gapLeft [expr {$li - $x}]
		set gapRight [expr {$ri - $y}]
		if {($gapLeft <= $ll && $gapLeft <= $lastLeft &&
		    [string is alpha -strict [string range $left $x $li-1]]) ||
		    ($gapRight <= $rl && $gapRight <= $lastRight &&
		    [string is alpha -strict [string range $right $y $ri-1]])} {
			lappend result [list $x $y [expr {$gapLeft+$ll}] [expr {$gapRight+$rl}]]
			set lastLeft [expr {$gapLeft+$ll}]
			set lastRight [expr {$gapRight+$rl}]
		} else {
			lappend result $hunk
			set lastLeft $ll
			set lastRight $rl
		}
		set x [expr {$li+$ll}]
		set y [expr {$ri+$rl}]
	}
	return $result
}

# Wu, Manber and Myers' O(NP) shortest edit script algorithm.
proc diff {left right} {
	set reverse [expr {[string length $left] > [string length $right]}]
	if {$reverse} {lassign [list $right $left] left right}
	set m [string length $left]
	set n [string length $right]
	set delta [expr {$n-$m}]
	set furthest [lrepeat [expr {$m+$n+3}] -1]
	set paths $furthest
	set edits {}
	set offset [expr {$m+1}]

	for {set p 0} {1} {incr p} {
		set diagonals {}
		for {set k [expr {-$p}]} {$k < $delta} {incr k} {lappend diagonals $k}
		for {set k [expr {$delta+$p}]} {$k > $delta} {incr k -1} {lappend diagonals $k}
		lappend diagonals $delta
		foreach k $diagonals {
			set index [expr {$offset+$k}]
			set fromLeft [expr {[lindex $furthest $index-1]+1}]
			set fromRight [lindex $furthest $index+1]
			if {$fromLeft > $fromRight} {
				set y $fromLeft
				set path [lindex $paths $index-1]
			} else {
				set y $fromRight
				set path [lindex $paths $index+1]
			}
			set x [expr {$y-$k}]
			while {$x < $m && $y < $n &&
			    [string index $left $x] eq [string index $right $y]} {
				incr x
				incr y
			}
			lset furthest $index $y
			lset paths $index [llength $edits]
			lappend edits [list $x $y $path]
		}
		if {$y == $n} {break}
	}
	set path [lindex $paths $offset+$delta]
	set endpoints {}
	while {$path != -1} {
		lassign [lindex $edits $path] x y path
		lappend endpoints [list $x $y]
	}

	set marksLeft [lrepeat $m 0]
	set marksRight [lrepeat $n 0]
	set x 0
	set y 0
	foreach endpoint [lreverse $endpoints] {
		lassign $endpoint targetX targetY
		while {$x < $targetX || $y < $targetY} {
			if {$targetY-$targetX > $y-$x} {
				lset marksRight $y 1
				incr y
			} elseif {$targetY-$targetX < $y-$x} {
				lset marksLeft $x 1
				incr x
			} else {
				incr x
				incr y
			}
		}
	}
	if {$reverse} {
		lassign [list $right $left] left right
		lassign [list $marksRight $marksLeft] marksLeft marksRight
		lassign [list $n $m] m n
	}
	shrink_gaps $left marksLeft
	shrink_gaps $right marksRight
	align_blocks $left marksLeft
	align_blocks $right marksRight

	set hunks {}
	for {set x 0; set y 0} {$x < $m || $y < $n} {incr x; incr y} {
		if {($x < $m && [lindex $marksLeft $x]) || ($y < $n && [lindex $marksRight $y])} {
			set li $x
			set ri $y
			while {$x < $m && [lindex $marksLeft $x]} {incr x}
			while {$y < $n && [lindex $marksRight $y]} {incr y}
			lappend hunks [list $li $ri [expr {$x-$li}] [expr {$y-$ri}]]
		}
	}
	return [align_hunks $left $right $hunks]
}

proc slhSkip {hunks llen left rlen right} {
	set hlfactor [gc hlPercent]
	set chopfactor [gc chopPercent]
	return [expr {$llen > $hlfactor*[string length $left] ||
	    $rlen > $hlfactor*[string length $right] ||
	    [llength $hunks] > $chopfactor*[string length $left] ||
	    [llength $hunks] > $chopfactor*[string length $right]}]
}

proc highlightSideBySide {left right start stop prefix} {
	set leftlines [split [$left get $start $stop] \n]
	set rightlines [split [$right get $start $stop] \n]
	set line [idx2line $start]
	foreach ll $leftlines rl $rightlines {
		if {[string range $ll 0 $prefix] ne " " &&
		    [string range $rl 0 $prefix] ne " "} {
			set hunks [diff [string range $ll $prefix end] [string range $rl $prefix end]]
			highlightHunks $left $line $ll $right $line $rl $prefix $hunks 1
		}
		incr line
	}
}

proc highlightStacked {w start stop prefix} {
	set lines [split [$w get $start $stop] \n]
	set left {}
	set right {}
	set line [idx2line $start]
	set first $line
	foreach text [concat $lines [list ""]] {
		switch -- [string index $text 0] {
			- {lappend left [string range $text $prefix end]}
			+ {lappend right [string range $text $prefix end]}
			default {
				set x $first
				set y [expr {$first+[llength $left]}]
				foreach ll $left rl $right {
					if {$ll eq "" || $rl eq "" ||
					    [string length $ll] > 1000 || [string length $rl] > 1000} {break}
					set hunks [diff $ll $rl]
					highlightHunks $w $x $ll $w $y $rl $prefix $hunks 0
					incr x
					incr y
				}
				set left {}
				set right {}
				set first [expr {$line+1}]
			}
		}
		incr line
	}
}

proc highlightHunks {left x ll right y rl prefix hunks showSpace} {
	if {![llength $hunks]} {return}
	set llen 0
	set rlen 0
	set spaces 1
	foreach hunk $hunks {
		lassign $hunk li ri lc rc
		incr llen $lc
		incr rlen $rc
		if {$showSpace && (![string is space [string range $ll [expr {$prefix+$li}] [expr {$prefix+$li+$lc-1}]]] ||
		    ![string is space [string range $rl [expr {$prefix+$ri}] [expr {$prefix+$ri+$rc-1}]]])} {
			set spaces 0
		}
	}
	set spaces [expr {$spaces && $showSpace}]
	if {!$spaces && [slhSkip $hunks $llen $ll $rlen $rl]} {return}
	set leftOffset $prefix
	set rightOffset $prefix
	foreach hunk $hunks {
		lassign $hunk li ri lc rc
		set lstart "$x.[expr {$leftOffset+$li}]"
		set lend "$x.[expr {$leftOffset+$li+$lc}]"
		set rstart "$y.[expr {$rightOffset+$ri}]"
		set rend "$y.[expr {$rightOffset+$ri+$rc}]"
		if {$spaces} {
			foreach widget [list $left $right] start [list $lstart $rstart] \
			    end [list $lend $rend] offset {leftOffset rightOffset} {
				set visible [string map [list " " "\u2423"] [$widget get $start $end]]
				incr $offset [string length $visible]
				$widget tag add userData $start $end
				$widget insert $end $visible {highlightsp bkMetaData}
			}
		} else {
			$left tag add highlightold $lstart $lend
			$right tag add highlightnew $rstart $rend
		}
	}
}

proc getUserText {w first last} {
	$w tag configure userData -elide 0
	$w tag configure bkMetaData -elide 1
	try {
		return [$w get -displaychars $first $last]
	} finally {
		$w tag configure userData -elide 1
		$w tag configure bkMetaData -elide 0
	}
}

proc idx2line {index} {
	return [lindex [split $index .] 0]
}

proc configureDiffWidget {app w {which ""}} {
	foreach {tag kind} {oldDiff old newDiff new} {
		$w tag configure $tag -font [gc $app.${kind}Font] -background [gc $app.${kind}Color]
	}
	set active [expr {$which ne "" && (![gc $app.activeNewOnly] || $which eq "new")}]
	if {$which ne ""} {
		$w tag configure diff -font [gc $app.${which}Font] -background [gc $app.${which}Color]
		foreach tag {minus plus} {
			$w tag configure $tag -background [gc $app.${which}Color]
		}
		if {$active} {
			set kind [string totitle $which]
			$w tag configure d -font [gc $app.active${kind}Font] \
			    -background [gc $app.active${kind}Color]
			$w tag raise d
		}
	}
	foreach {tag option} {
		select selectColor highlightold highlightOld highlightnew highlightNew
		highlightsp highlightsp warning warnColor notice noticeColor
		empty emptyBG same sameBG space spaceBG changed changedBG
	} {
		$w tag configure $tag -background [gc $app.$option]
	}
	$w tag configure userData -elide 1
	$w tag configure bkMetaData -elide 0
	foreach tag {highlightold highlightnew highlightsp sel} {$w tag raise $tag}
}

proc debug_init {destination} {
	if {$destination eq ""} {return}
	set ::bkDebugChannel stderr
	if {[file pathtype $destination] eq "absolute"} {
		catch {set ::bkDebugChannel [open $destination w]}
	}
	foreach name [info procs ::*] {
		if {[string match ::auto_* $name] || [string match ::debug_* $name] ||
		    $name eq "::unknown"} {continue}
		trace add execution $name enter debug_enter
		trace add execution $name leave debug_leave
	}
}

proc debug_enter {command op} {
	set ::bkDebugStart($command) [clock microseconds]
	puts $::bkDebugChannel "ENTER $command"
	flush $::bkDebugChannel
}

proc debug_leave {command code result op} {
	if {[info exists ::bkDebugStart($command)]} {
		set elapsed [expr {[clock microseconds]-$::bkDebugStart($command)}]
		unset ::bkDebugStart($command)
		puts $::bkDebugChannel "LEAVE $command ($elapsed usecs)"
	} else {
		puts $::bkDebugChannel "LEAVE $command"
	}
	flush $::bkDebugChannel
}

proc bk_repogca {standalone url} {
	set args {--only-one}
	if {$standalone} {lappend args -S}
	if {$url ne ""} {lappend args $url}
	if {[catch {exec -keepnewline bk repogca {*}$args 2>@1} output options]} {
		if {[string match "*\nchild process exited abnormally" $output]} {
			regsub {child process exited abnormally$} $output {} output
		}
		return -options $options $output
	}
	return [string trimright $output "\n"]
}

proc bk_system {command} {
	set code [catch {exec {*}$command 2>@1} output]
	if {$output ne ""} {
		set message "command:\n$command\n$output"
		if {$code} {
			bk_error "bk system" $message
		} else {
			bk_message "bk system" $message
		}
	}
	return $code
}

proc bk_message {title message} {
	if {[info exists ::env(BK_REGRESSION)]} {
		puts stdout $message
	} else {
		tk_messageBox -title $title -message $message
	}
}

proc bk_error {title message} {
	if {[info exists ::env(BK_REGRESSION)]} {
		puts stderr $message
	} else {
		tk_messageBox -title $title -icon error -message $message
	}
}

proc bk_die {message exitCode} {
	bk_message "BitKeeper" $message
	exit $exitCode
}

proc bk_dieError {message exitCode} {
	bk_error "BitKeeper Error" $message
	exit $exitCode
}

proc bk_usage {} {
	puts [exec bk help -s [bk_toolname]]
	exit 1
}
