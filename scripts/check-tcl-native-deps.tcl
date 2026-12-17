# SPDX-License-Identifier: Apache-2.0
# Exercise the compression and multiple-precision dependencies of actual Tcl.
set data [binary format H* [string repeat 00010203ff80417f 1024]]
set compressed [zlib compress $data]
if {[zlib decompress $compressed] ne $data} {error "zlib round trip failed"}
set gz [zlib gzip $data]
if {[zlib gunzip $gz] ne $data} {error "gzip round trip failed"}
if {[zlib crc32 123456789] != 0xcbf43926} {error "CRC32 mismatch"}
set a [expr {2**128}]
if {$a ne "340282366920938463463374607431768211456"} {error "bignum power mismatch"}
set b [expr {($a + 7) * ($a - 7)}]
if {$b ne "115792089237316195423570985008687907853269984665640564039457584007913129639887"} {
    error "bignum multiplication mismatch"
}
if {[expr {$b / ($a + 7)}] != $a - 7 || [expr {$b % ($a + 7)}] != 0} {
    error "bignum division mismatch"
}
puts BK_TCL_NATIVE_DEPS_OK
