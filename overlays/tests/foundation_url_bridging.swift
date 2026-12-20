// Copyright (C) 2026 Lubos Dolezel
//
// URLComponents and URLQueryItem bridge to NSURLComponents and NSURLQueryItem and back, through the
// _ObjectiveCBridgeable entry points that Swift programs import and through `as` casts.
import Foundation

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

let item = NSURLQueryItem(name: "key", value: "a b")
let swiftItem = URLQueryItem._unconditionallyBridgeFromObjectiveC(item)
check(swiftItem.name == "key" && swiftItem.value == "a b", "NSURLQueryItem to URLQueryItem")
let nilValue = URLQueryItem._unconditionallyBridgeFromObjectiveC(NSURLQueryItem(name: "flag", value: nil))
check(nilValue.value == nil, "a nil query value stays nil")
let backItem = URLQueryItem(name: "n", value: "v")._bridgeToObjectiveC()
check(backItem.name == "n" && backItem.value == "v", "URLQueryItem to NSURLQueryItem")
let cast = (NSURLQueryItem(name: "c", value: "d") as URLQueryItem)
check(cast == URLQueryItem(name: "c", value: "d"), "as-cast of a query item")
let items = [NSURLQueryItem(name: "a", value: "1"), NSURLQueryItem(name: "b", value: "2")] as [URLQueryItem]
check(items.count == 2 && items[1].name == "b", "array of query items bridges")

let ns: NSURLComponents = NSURLComponents()
ns.scheme = "https"
ns.percentEncodedUser = "user"
ns.percentEncodedHost = "example.com"
ns.port = 8080
ns.percentEncodedPath = "/a%20b"
ns.percentEncodedQuery = "x=1&y=2"
ns.percentEncodedFragment = "frag"
let components = URLComponents._unconditionallyBridgeFromObjectiveC(ns)
check(components.scheme == "https", "scheme")
check(components.host == "example.com" && components.port == 8080, "host and port")
check(components.percentEncodedPath == "/a%20b" && components.path == "/a b", "path")
check(components.queryItems?.count == 2, "query items")
check(components.fragment == "frag" && components.user == "user", "fragment and user")

let round = components._bridgeToObjectiveC()
check(round.scheme == "https" && round.host == "example.com" && round.port == 8080, "value to reference")
check(round.percentEncodedPath == "/a%20b" && round.percentEncodedQuery == "x=1&y=2", "value to reference: path and query")
check((ns as URLComponents) == components, "as-cast of components")

if failures == 0 { print("PASS: foundation_url_bridging") }
exit(failures == 0 ? 0 : 1)
