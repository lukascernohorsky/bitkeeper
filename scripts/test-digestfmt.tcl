# SPDX-License-Identifier: Apache-2.0
# Independent encoding oracle using the standard Tcl Base64 implementation.
if {[llength $argv] != 1} {error "usage: test-digestfmt.tcl fixture-binary"}
set exe [lindex $argv 0]
set count 0
foreach len {16 20} {
    foreach seed {0 1 2 3 4 5 7 11 13 17 31 63 64 127 128 191 254 255} {
        foreach step {0 1 7 19} {
            set bytes {}
            for {set i 0} {$i < $len} {incr i} {
                lappend bytes [expr {($seed + $i * $step) & 255}]
            }
            set data [binary format c* $bytes]
            set hex [binary encode hex $data]
            set bk64 [string map {/ - + _ = {}} [binary encode base64 $data]]
            if {[exec $exe hex $hex] ne $hex} {error "hex fixture mismatch: $len/$seed/$step"}
            if {[exec $exe bk64 $hex] ne $bk64} {error "BK64 fixture mismatch: $len/$seed/$step"}
            incr count
        }
    }
}
puts "PASS: $count raw digest fixtures, hex and historical BK64"
set count 0
for {set len 0} {$len <= 48} {incr len} {
    foreach seed {0 1 31 63 127 128 191 255} {
        foreach step {0 1 7 19} {
            set bytes {}
            for {set i 0} {$i < $len} {incr i} {
                lappend bytes [expr {($seed + $i * $step) & 255}]
            }
            set data [binary format c* $bytes]
            set hex [binary encode hex $data]
            set encoded [binary encode base64 $data]
            if {[exec $exe base64 $hex] ne $encoded} {
                error "standard Base64 fixture mismatch: $len/$seed/$step"
            }
            if {[exec $exe decode $encoded] ne $hex} {
                error "standard Base64 decode fixture mismatch: $len/$seed/$step"
            }
            incr count
        }
    }
}
puts "PASS: $count ordinary Base64 encode/decode line fixtures, all lengths 0..48"
