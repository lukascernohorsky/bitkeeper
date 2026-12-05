while {[gets stdin line] >= 0} {
    puts $line
    if {[string first {%%Page: 2 2} $line] < 0} {
        continue
    }
    for {set i 0} {$i < 2 && [gets stdin line] >= 0} {incr i} {
        puts $line
    }
    puts "180 rotate\n-785 -611 translate"
}
