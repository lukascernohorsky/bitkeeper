# Static HTTP fixture for upgrade's check/download regression.
# It listens only on 127.0.0.1, never forwards a proxy request, and serves
# exactly the test-generated INDEX and inert image. No external dependencies.
namespace eval upgradeFixture {
    variable buffers
    variable payload
    variable port
    variable image
    variable log
    variable stop
}
proc upgradeFixture::route {line port image} {
    if {![regexp {^GET ([^ ]+) HTTP/1\.[01]$} $line -> target]} {
        return {}
    }
    foreach name [list INDEX $image] {
        if {$target eq "/$name"} {return [list direct $name]}
        if {$target eq "http://127.0.0.1:$port/$name"} {
            return [list proxy $name]
        }
    }
    return {}
}
proc upgradeFixture::closeClient {ch} {
    variable buffers
    catch {fileevent $ch readable {}}
    catch {close $ch}
    unset -nocomplain buffers($ch)
}
proc upgradeFixture::respond {ch status body} {
    catch {
        puts -nonewline $ch "HTTP/1.0 $status\r\nContent-Type: application/octet-stream\r\nContent-Length: [string length $body]\r\nConnection: close\r\n\r\n"
        puts -nonewline $ch $body
        flush $ch
    }
    closeClient $ch
}
proc upgradeFixture::readClient {ch} {
    variable buffers
    variable port
    variable image
    variable payload
    variable log
    if {[catch {read $ch 4096} bytes]} {closeClient $ch; return}
    append buffers($ch) $bytes
    if {[string length $buffers($ch)] > 16384} {
        respond $ch "400 Bad Request" ""
        return
    }
    if {[string first "\r\n\r\n" $buffers($ch)] < 0} {
        if {[eof $ch]} {closeClient $ch}
        return
    }
    set line [string range $buffers($ch) 0 [expr {[string first "\r\n" $buffers($ch)] - 1}]]
    set route [route $line $port $image]
    if {$route eq {}} {
        respond $ch "404 Not Found" ""
        return
    }
    lassign $route kind name
    puts $log "$kind $name"
    flush $log
    respond $ch "200 OK" $payload($name)
}
proc upgradeFixture::accept {ch address peerPort} {
    variable buffers
    if {$address ne "127.0.0.1"} {close $ch; return}
    fconfigure $ch -blocking 0 -translation binary -encoding binary -buffering none
    set buffers($ch) ""
    fileevent $ch readable [list upgradeFixture::readClient $ch]
}
proc upgradeFixture::pollStop {} {
    variable stop
    if {[file exists $stop]} {set ::upgradeFixture::done 1; return}
    after 100 upgradeFixture::pollStop
}
proc upgradeFixture::serve {root filename portfile logfile stopfile} {
    variable image
    variable payload
    variable port
    variable log
    variable stop
    if {$filename ni {bitkeeper.bin bitkeeper.pkg}} {error "unexpected fixture image"}
    set image $filename
    set stop $stopfile
    foreach name [list INDEX $image] {
        set fd [open [file join $root $name] rb]
        set payload($name) [read $fd]
        close $fd
    }
    set log [open $logfile {WRONLY CREAT EXCL}]
    set listener [socket -server upgradeFixture::accept -myaddr 127.0.0.1 0]
    set port [lindex [fconfigure $listener -sockname] end]
    set fd [open $portfile {WRONLY CREAT EXCL}]
    puts $fd $port
    close $fd
    after 120000 {set ::upgradeFixture::done timeout}
    after 100 upgradeFixture::pollStop
    vwait ::upgradeFixture::done
    close $listener
    close $log
    if {$::upgradeFixture::done eq "timeout"} {error "fixture timed out"}
}
if {$argv eq {--selftest}} {
    set argv {}; set argc 0
    package require tcltest 2
    namespace import ::tcltest::test
    test direct-index-1 {} -body {upgradeFixture::route {GET /INDEX HTTP/1.0} 1234 bitkeeper.bin} -result {direct INDEX}
    test direct-image-1 {} -body {upgradeFixture::route {GET /bitkeeper.pkg HTTP/1.1} 1234 bitkeeper.pkg} -result {direct bitkeeper.pkg}
    test proxy-index-1 {} -body {upgradeFixture::route {GET http://127.0.0.1:1234/INDEX HTTP/1.0} 1234 bitkeeper.bin} -result {proxy INDEX}
    test proxy-image-1 {} -body {upgradeFixture::route {GET http://127.0.0.1:1234/bitkeeper.bin HTTP/1.0} 1234 bitkeeper.bin} -result {proxy bitkeeper.bin}
    test other-path-1 {} -body {upgradeFixture::route {GET /missing HTTP/1.0} 1234 bitkeeper.bin} -result {}
    test other-port-1 {} -body {upgradeFixture::route {GET http://127.0.0.1:1235/INDEX HTTP/1.0} 1234 bitkeeper.bin} -result {}
    test other-target-1 {} -body {upgradeFixture::route {GET http://localhost:1234/INDEX HTTP/1.0} 1234 bitkeeper.bin} -result {}
    test other-method-1 {} -body {upgradeFixture::route {POST /INDEX HTTP/1.0} 1234 bitkeeper.bin} -result {}
    test wrong-version-1 {} -body {upgradeFixture::route {GET /INDEX HTTP/2.0} 1234 bitkeeper.bin} -result {}
    set failed $::tcltest::numTests(Failed)
    ::tcltest::cleanupTests
    exit [expr {$failed != 0}]
}
if {[llength $argv] != 5} {error "usage: upgrade-http-fixture.tcl ROOT IMAGE PORTFILE LOGFILE STOPFILE"}
upgradeFixture::serve {*}$argv
