// URL.host(percentEncoded:), user(percentEncoded:), password(percentEncoded:), query(percentEncoded:) and
// fragment(percentEncoded:) through the Foundation overlay, under Darling. Applications bind these functions by name;
// a libswiftFoundation without them makes dyld collect the names as missing and the first call aborts the program.
// Expected output: "ok:" for every check and "PASS: url percentEncoded".
import Foundation

setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let url = URL(string: "https://us%20er:p%40ss@example.com:8080/p/a?q=a%20b&c=d#fr%20ag")!

check(url.host(percentEncoded: true) == "example.com", "host, encoded")
check(url.host(percentEncoded: false) == "example.com", "host, decoded")
check(url.host() == "example.com", "host() defaults to encoded")
check(url.user(percentEncoded: true) == "us%20er", "user, encoded")
check(url.user(percentEncoded: false) == "us er", "user, decoded")
check(url.password(percentEncoded: true) == "p%40ss", "password, encoded")
check(url.password(percentEncoded: false) == "p@ss", "password, decoded")
check(url.query() == "q=a%20b&c=d", "query() defaults to encoded")
check(url.user() == "us%20er", "user() defaults to encoded")
check(url.query(percentEncoded: true) == "q=a%20b&c=d", "query, encoded")
check(url.query(percentEncoded: false) == "q=a b&c=d", "query, decoded")
check(url.fragment(percentEncoded: true) == "fr%20ag", "fragment, encoded")
check(url.fragment(percentEncoded: false) == "fr ag", "fragment, decoded")

let plain = URL(string: "https://example.org/path")!
check(plain.user(percentEncoded: true) == nil && plain.user(percentEncoded: false) == nil, "no user is nil")
check(plain.password(percentEncoded: true) == nil, "no password is nil")
check(plain.query(percentEncoded: true) == nil && plain.query(percentEncoded: false) == nil, "no query is nil")
check(plain.fragment(percentEncoded: false) == nil, "no fragment is nil")

let file = URL(fileURLWithPath: "/tmp/file.txt")
check(file.host(percentEncoded: true) == nil, "a file URL without a host has none")

let escapedHost = URL(string: "http://ex%61mple.com/")!
check(escapedHost.host(percentEncoded: true) == "ex%61mple.com", "an escaped host, encoded")
check(escapedHost.host(percentEncoded: false) == "example.com", "an escaped host, decoded")
check(escapedHost.host() == "ex%61mple.com", "host() defaults to encoded for an escaped host")
check(URL(string: "http://:8080/x")?.host(percentEncoded: true) == "", "an empty host with a port stays empty")
check(URL(string: "http://%5Bab%5D/")?.host(percentEncoded: false) == "[ab]", "brackets that were escaped in the URL are not stripped")

let ipv6 = URL(string: "http://[::1]:8080/x")!
check(ipv6.host(percentEncoded: true) == "::1", "an IPv6 host has no brackets, as in swift-foundation")
check(URL(string: "https:///x")!.host(percentEncoded: true) == nil, "an empty host without user, password or port is nil")
check(URL(string: "http://u@/x")?.host(percentEncoded: true) == "", "an empty host with a user stays empty")

let relative = URL(string: "next?x=1%202", relativeTo: URL(string: "https://example.net/dir/")!)!
check(relative.host(percentEncoded: true) == "example.net", "host resolves against the base URL")
check(relative.query(percentEncoded: true) == "x=1%202", "query of the relative part, encoded")
check(relative.query(percentEncoded: false) == "x=1 2", "query of the relative part, decoded")

print(failures == 0 ? "PASS: url percentEncoded" : "FAILED: \(failures)")
exit(failures == 0 ? 0 : 1)
