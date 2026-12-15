# SPDX-License-Identifier: Apache-2.0
# Portable filesystem operations for native build recipes.
if {$argc < 2} {error "usage: build-files.tcl mkdir|delete path ..."}
set op [lindex $argv 0]
foreach path [lrange $argv 1 end] {
    switch -- $op {
        mkdir {file mkdir $path}
        delete {
            if {[file isdirectory $path] && [file type $path] ne "link"} {
                error "refusing to delete directory: $path"
            }
            if {$::tcl_platform(platform) eq "windows" && [file exists $path]} {
                file attributes $path -readonly 0
            }
            file delete -- $path
        }
        default {error "unknown operation: $op"}
    }
}
