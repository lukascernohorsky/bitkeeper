# SPDX-License-Identifier: Apache-2.0
# Output the exact Boolean expected by GNU make. Keep this script readable
# by older Tcl interpreters so they can be rejected without a syntax error.
puts [expr {[package vcompare [info patchlevel] 8.6] >= 0}]
