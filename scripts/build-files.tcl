# SPDX-License-Identifier: Apache-2.0
# Portable filesystem operations for native build recipes.
if {$argc < 2} {error "usage: build-files.tcl mkdir|delete|touch path ..."}
set op [lindex $argv 0]
foreach path [lrange $argv 1 end] {
    switch -- $op {
        mkdir {file mkdir $path}
        touch {
            # This updates a tracked header, not a generated empty file.
            if {![file isfile $path] || [file size $path] == 0} {error "missing materialized nonempty source file: $path"}
            file mtime $path [clock seconds]
        }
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
