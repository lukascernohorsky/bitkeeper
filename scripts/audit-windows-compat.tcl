# SPDX-License-Identifier: Apache-2.0
# Report candidates, not proven defects. Run against a checked-out source tree.
proc scan {dir} {
    foreach p [lsort [glob -nocomplain -directory $dir * .*]] {
        if {[file tail $p] in {. .. .git .bk SCCS} || [file type $p] eq "link"} continue
        if {[file isdirectory $p]} {scan $p; continue}
        if {![regexp -nocase {\.(c|h|cpp|cc|cxx|hpp|inl)$} $p]} continue
        incr ::count
        set f [open $p r]
        fconfigure $f -encoding iso8859-1
        set n 0
        while {[gets $f line] >= 0} {
            incr n
            set tags {}
            if {[regexp {^\s*#\s*include\s*[<"]([^>"]+)[>"]} $line -> header]} {
                if {[regexp {[A-Z]} $header]} {lappend tags include-case}
                if {[string first "\\" $header] >= 0} {lappend tags include-backslash}
            }
            if {[regexp {\m(GetVersionEx[AW]?|GetWindowLong[AW]?|SetWindowLong[AW]?|SetFilePointer|GetFileSize|IsBadReadPtr|IsBadWritePtr)\M} $line]} {lappend tags legacy-api}
            if {[regexp {\m(int|long)\s+\w+\s*=\s*(TO_SOCK|_get_osfhandle)\s*\(} $line]} {lappend tags handle-width}
            if {[regexp {\m(MSYS|CYGWIN|_MSC_VER|__MINGW32__|WIN32|_WIN64)\M} $line]} {lappend tags platform-branch}
            if {[regexp {\m(off_t|ftruncate|_lseek|lseek|mmap|fstat|stat|fseek|ftell|fseeko|ftello)\M} $line]} {lappend tags file-abi}
            if {[regexp {\m(LoadLibrary(Ex)?[AW]?|LoadPackagedLibrary|LdrLoadDll|GetProcAddress|GetModuleHandle(Ex)?[AW]?|dlopen|dlsym|Tcl_LoadFile|Tcl_FindSymbol)\M} $line]} {lappend tags dynamic-loader}
            if {[regexp -nocase {["'][^"']*\.dll["']} $line]} {lappend tags dll-literal}
            if {[llength $tags]} {puts "$p:$n\t[join $tags ,]\t[string trim $line]"}
        }
        close $f
    }
}
if {$argc != 1} {error "usage: audit-windows-compat.tcl source-root"}
set count 0
scan [lindex $argv 0]
puts stderr "Scanned $count C/C++ files"
if {!$count} {error "no source files scanned"}
