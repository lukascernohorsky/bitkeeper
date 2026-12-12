# Small native build filters. Compatible with Tcl 8.6 and later.
# Keep byte processing independent of the locale and Tcl 9 encoding defaults.
if {[llength $argv] != 1} {
    puts stderr "usage: native-tool.tcl base64|undos"
    exit 2
}
fconfigure stdin -translation binary
fconfigure stdout -translation binary
set data [read stdin]
switch -- [lindex $argv 0] {
    base64 {
        puts [binary encode base64 $data]
    }
    undos {
        # Match bk undos default behavior, including the DOS EOF marker,
        # bare CRs, repeated CRs and a required final newline.
        set eof [string first "\x1a" $data]
        if {$eof >= 0} {
            set data [string range $data 0 [expr {$eof-1}]]
        }
        regsub -all {\r+\n} $data "\n" data
        regsub -all {\r+} $data "\n" data
        if {![string match "*\n" $data]} {append data "\n"}
        puts -nonewline $data
    }
    default {
        puts stderr "unknown native filter"
        exit 2
    }
}
