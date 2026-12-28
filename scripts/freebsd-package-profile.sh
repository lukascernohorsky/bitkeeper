#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Shared, offline metadata checks for the native FreeBSD snapshot package.
# Source this file; it neither runs nor installs BitKeeper.
bk_freebsd_profile()
{
    [ "$#" -eq 2 ] || [ "$#" -eq 3 ] || return 2
    bk_profile=${3-gui}
    case "$1:$2:$bk_profile" in
        tcl86:tk86:gui|tcl86::cli) bk_series=8.6;;
        tcl:tk:gui|tcl::cli) bk_series=9.1;;
        *) echo "Unsupported Tcl/Tk package profile: $1:$2:$bk_profile" >&2; return 2;;
    esac
    bk_tclpkg=$1
    bk_tkpkg=$2
    bk_tclsh=tclsh$bk_series
    if [ "$bk_profile" = gui ]; then
        bk_gui=yes
        bk_wish=wish$bk_series
    else
        bk_gui=no
        # The disabled runtime's basename placeholder is still emitted
        # by configure; no actual Wish executable is selected.
        bk_wish=wish
    fi
}

bk_freebsd_interpreters()
{
    [ "${1##*/}" = "$bk_tclsh" ] || return 2
    if [ "$bk_gui" = yes ]; then
        [ "${2##*/}" = "$bk_wish" ] || return 2
    else
        [ -z "$2" ] || return 2
    fi
}

bk_freebsd_origin()
{
    # pkg query/which must identify exactly one nonempty package origin.
    case "$1" in ''|*[!A-Za-z0-9_./+-]*|*/*/*) return 1;; */*) ;; *) return 1;; esac
    [ "$1" = "$2" ] || {
        echo "Interpreter is not owned by the selected package origin" >&2
        return 1
    }
}

bk_freebsd_config()
{
    # configure writes literal makevar lines; read the records, do not
    # source the generated makefile or expand arbitrary make variables.
    awk -v tcl="$bk_tclsh" -v wish="$bk_wish" -v gui="$bk_gui" '
        $1=="BK_TCLSH_NAME" {nt++; if ($0!="BK_TCLSH_NAME := " tcl) bad=1}
        $1=="BK_WISH_NAME" {nw++; if ($0!="BK_WISH_NAME := " wish) bad=1}
        $1=="TCL_ORIGIN" {no++; if ($0!="TCL_ORIGIN := system") bad=1}
        $1=="GUI_ENABLED" {ng++; if ($0!="GUI_ENABLED := " gui) bad=1}
        $1=="WISH" && gui=="no" {ns++; if ($0!="WISH := ") bad=1}
        END {exit bad || nt!=1 || nw!=1 || no!=1 || ng!=1 || (gui=="no" && ns!=1)}
    ' "$1" || { echo "Configured Tcl/Tk names or runtime profile differ from the package profile" >&2; return 1; }
}

bk_freebsd_deps()
{
    # The snapshot manifest explicitly declares exactly these four runtime
    # dependencies, including the selected Tcl series and Tk only for GUI.
    awk -v tcl="$bk_tclpkg" -v tk="$bk_tkpkg" '
        BEGIN {expected["pcre2"]=1; expected["liblz4"]=1;
               expected[tcl]=1; if (tk!="") expected[tk]=1}
        {if (!($0 in expected) || seen[$0]++) bad=1}
        END {for (name in expected) if (seen[name]!=1) bad=1; exit bad}
    ' "$1" || { echo "Package dependencies do not match the selected Tcl/Tk profile" >&2; return 1; }
}

# Exact staged runtime profile without executing package contents.
bk_freebsd_stage()
{
    bk_private="$1/usr/local/libexec/bitkeeper"
    bk_data="$1/usr/local/share/bitkeeper"
    [ -x "$bk_private/bk" ] && [ -f "$bk_data/bkhelp.txt" ] || return 1
    [ ! -e "$bk_private/runtime" ] && [ ! -L "$bk_private/runtime" ] || return 1
    if [ "$bk_gui" = yes ]; then
        [ -f "$bk_data/gui/lib/citool" ] &&
            [ -d "$bk_private/gui" ] || return 1
    else
        for bk_gui_path in "$bk_private/gui" "$bk_data/gui"; do
            [ ! -e "$bk_gui_path" ] && [ ! -L "$bk_gui_path" ] || return 1
        done
    fi
}

bk_freebsd_fresh_output()
{
    # An unexpanded shell glob is not an output file. Refuse existing
    # BitKeeper package results so a stale package cannot be qualified.
    for bk_output in "$1"/bitkeeper-*.pkg; do
        if [ -e "$bk_output" ] || [ -L "$bk_output" ]; then
            echo "Existing BitKeeper package output: $bk_output" >&2
            return 1
        fi
    done
}

bk_freebsd_single_output()
{
    set -- "$1"/bitkeeper-*.pkg
    [ "$#" -eq 1 ] && [ -f "$1" ] && [ -s "$1" ] && [ ! -L "$1" ] || {
        echo "Expected exactly one nonempty native BitKeeper package" >&2
        return 1
    }
    printf '%s\n' "$1"
}
