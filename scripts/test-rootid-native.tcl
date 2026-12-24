# Independent oracle for the bounded arithmetic compatibility contract.
if {$argc != 1} {exit 2}
set native [lindex $argv 0]

proc base36 {v} {
    if {$v == 0} {return 0}
    set result {}
    while {$v > 0} {
        set result [string index 0123456789abcdefghijklmnopqrstuvwxyz [expr {$v % 36}]]$result
        set v [expr {$v / 36}]
    }
    return $result
}
# Tcl's format %x may narrow values on older Tcl; use arbitrary-precision
# division for its reference base-16 representation as well.
proc hex {v} {
    if {$v == 0} {return 0}
    set result {}
    while {$v > 0} {
        set result [string index 0123456789abcdef [expr {$v % 16}]]$result
        set v [expr {$v / 16}]
    }
    return $result
}

set count 0
foreach bits {1 4 16 32 64 68 128 256} {
    set mask [expr {(1 << $bits) - 1}]
    foreach {aa bb} {0 1 1 0 1 1 2 3 11 131 17 42 100 200 255 65535
                     1048577 31337 2 131071 333 987 42 999 4096 256
                     111 777 37 37 77 19 123 456 17 999999} {
        set a [expr {$mask ^ ($aa & $mask)}]
        set b [expr {($bb * 0x123456789) & $mask}]
        set left [hex $a]
        set right [hex $b]
        if {$count % 2 == 0} {set left 000$left}
        if {$count % 3 == 0} {set right [string toupper $right]}
        set want [base36 [expr {$a ^ $b}]]
        if {[catch {exec -- $native $left $right $want} error]} {
            puts stderr "Root identifier arithmetic fixture $count failed: $error"
            exit 1
        }
        incr count
    }
}
puts "PASS: $count independently computed ordinary Tcl bignum fixtures"
