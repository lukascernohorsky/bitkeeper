# Test-only local HTTP relay. The destination is fixed by the test's own
# loopback bkd port. Never connects to a host or port from a request, never
# supports CONNECT, and never listens outside loopback.
namespace eval proxyFixture {
    variable origin
    variable log
    variable stop
    variable peer
    variable first
    variable sent
}
proc proxyFixture::requestLine {line origin} {
    if {![regexp {^(GET|POST) ([^ ]+) (HTTP/1\.[01])$} $line -> method target version]} {
        return {}
    }
    set prefix "http://127.0.0.1:$origin"
    if {![string match "$prefix/*" $target]} {return {}}
    set path [string range $target [string length $prefix] end]
    return [list $method "$method $path $version"]
}
proc proxyFixture::closeChannel {ch} {
    variable peer
    variable first
    variable sent
    catch {fileevent $ch readable {}}
    catch {close $ch}
    unset -nocomplain peer($ch) first($ch) sent($ch)
}
proc proxyFixture::closePair {ch} {
    variable peer
    if {[info exists peer($ch)]} {
        set other $peer($ch)
        closeChannel $other
    }
    closeChannel $ch
}
proc proxyFixture::configure {ch} {
    fconfigure $ch -blocking 0 -translation binary -encoding binary -buffering none
}
proc proxyFixture::accept {ch address port} {
    variable first
    variable sent
    if {$address ne "127.0.0.1"} {close $ch; return}
    configure $ch
    set first($ch) ""
    set sent($ch) 0
    fileevent $ch readable [list proxyFixture::clientRead $ch]
}
proc proxyFixture::writeChunk {source target bytes} {
    variable sent
    incr sent($source) [string length $bytes]
    if {$sent($source)>16777216} {error "fixture byte limit exceeded"}
    puts -nonewline $target $bytes
    flush $target
}
proc proxyFixture::clientRead {ch} {
    variable first
    variable peer
    variable sent
    variable origin
    variable log
    set result [catch {
        set bytes [read $ch 4096]
        if {[info exists first($ch)]} {
            append first($ch) $bytes
            set end [string first "\r\n" $first($ch)]
            if {$end < 0} {
                if {[string length $first($ch)]>8192 || [eof $ch]} {error "invalid request line"}
                return
            }
            if {$end > 8192} {error "request line too long"}
            set request [requestLine [string range $first($ch) 0 [expr {$end-1}]] $origin]
            if {$request eq {}} {error "request destination not the fixed loopback origin"}
            lassign $request method line
            set upstream [socket 127.0.0.1 $origin]
            configure $upstream
            set sent($upstream) 0
            set peer($ch) $upstream
            set peer($upstream) $ch
            puts $log $method
            flush $log
            set remainder [string range $first($ch) [expr {$end+2}] end]
            unset first($ch)
            writeChunk $ch $upstream "$line\r\n$remainder"
            fileevent $upstream readable [list proxyFixture::originRead $upstream]
        } elseif {$bytes ne {}} {
            writeChunk $ch $peer($ch) $bytes
        }
        if {[eof $ch]} {
            fileevent $ch readable {}
            catch {chan close $peer($ch) write}
        }
    } message options]
    if {$result != 0 && $result != 2} {closePair $ch}
}
proc proxyFixture::originRead {ch} {
    variable peer
    if {[catch {
        set bytes [read $ch 4096]
        if {$bytes ne {}} {writeChunk $ch $peer($ch) $bytes}
        if {[eof $ch]} {closePair $ch}
    }]} {closePair $ch}
}
proc proxyFixture::pollStop {} {
    variable stop
    if {[file exists $stop]} {set ::proxyFixture::done 1; return}
    after 100 proxyFixture::pollStop
}
proc proxyFixture::serve {originPort portfile logfile stopfile} {
    variable origin
    variable log
    variable stop
    if {![string is integer -strict $originPort] || $originPort<1 || $originPort>65535} {
        error "invalid loopback origin port"
    }
    set origin $originPort
    set stop $stopfile
    set log [open $logfile {WRONLY CREAT EXCL}]
    set listener [socket -server proxyFixture::accept -myaddr 127.0.0.1 0]
    set port [lindex [fconfigure $listener -sockname] end]
    set fd [open $portfile {WRONLY CREAT EXCL}]
    puts $fd $port
    close $fd
    after 120000 {set ::proxyFixture::done timeout}
    after 100 proxyFixture::pollStop
    vwait ::proxyFixture::done
    close $listener
    close $log
    if {$::proxyFixture::done eq "timeout"} {error "local relay timed out"}
}
if {$argv eq {--selftest}} {
    set argv {}; set argc 0
    package require tcltest 2
    namespace import ::tcltest::test
    test proxy-get-1 {} -body {proxyFixture::requestLine {GET http://127.0.0.1:1234/project HTTP/1.0} 1234} -result {GET {GET /project HTTP/1.0}}
    test proxy-post-1 {} -body {proxyFixture::requestLine {POST http://127.0.0.1:1234/cgi-bin/web_bkd HTTP/1.0} 1234} -result {POST {POST /cgi-bin/web_bkd HTTP/1.0}}
    test exact-port-1 {} -body {proxyFixture::requestLine {GET http://127.0.0.1:1235/project HTTP/1.0} 1234} -result {}
    test fixed-host-1 {} -body {proxyFixture::requestLine {GET http://localhost:1234/project HTTP/1.0} 1234} -result {}
    test no-connect-1 {} -body {proxyFixture::requestLine {CONNECT 127.0.0.1:1234 HTTP/1.0} 1234} -result {}
    test origin-form-1 {} -body {proxyFixture::requestLine {GET /project HTTP/1.0} 1234} -result {}
    set failed $::tcltest::numTests(Failed)
    ::tcltest::cleanupTests
    exit [expr {$failed != 0}]
}
if {[llength $argv]!=4} {error "usage: proxy-http-fixture.tcl ORIGIN_PORT PORTFILE LOGFILE STOPFILE"}
proxyFixture::serve {*}$argv
