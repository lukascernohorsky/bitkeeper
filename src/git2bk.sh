#!/bin/sh

exec bk tclsh "$(bk bin)/contrib/git2bk.tcl" "$@"
