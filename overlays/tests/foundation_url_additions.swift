// Copyright (C) 2026 Lubos Dolezel
//
// URLComponents <-> NSURLComponents bridging keeps percent-encoding; URL(resolvingAliasFileAt:) on a plain file;
// URLRequest.assumesHTTP3Capable survives a copy.

import Foundation

func check(_ condition: Bool, _ label: String) {
    guard condition else { print("FAIL", label); exit(1) }
}

let components = URLComponents(string: "https://host/a%2Fb?q=a%26b&r=1#f%20g")!
let ns = components as NSURLComponents
check(ns.percentEncodedPath == "/a%2Fb", "NS path \(ns.percentEncodedPath ?? "nil")")
check(ns.percentEncodedQuery == "q=a%26b&r=1", "NS query \(ns.percentEncodedQuery ?? "nil")")
let back = ns as URLComponents
check(back.percentEncodedPath == "/a%2Fb", "back path")
check(back.percentEncodedQuery == "q=a%26b&r=1", "back query")
check(back.percentEncodedFragment == "f%20g", "back fragment")
check(back.queryItems?.count == 2 && back.queryItems?[0].value == "a&b", "back query items")

let file = NSTemporaryDirectory() + "/url_additions_plain.txt"
try "x".write(toFile: file, atomically: true, encoding: .utf8)
let plain = URL(fileURLWithPath: file)
check(try URL(resolvingAliasFileAt: plain) == plain, "a plain file resolves to itself")

var request = URLRequest(url: URL(string: "https://host/")!)
request.assumesHTTP3Capable = true
var copy = request
copy.httpMethod = "POST"
check(copy.assumesHTTP3Capable, "assumesHTTP3Capable survives a copy")
check((request as NSURLRequest).copy() is NSURLRequest, "bridged")

var host = URLComponents(string: "https://a/")!
host.encodedHost = "example.com"
check(host.host == "example.com", "encodedHost setter")
print("PASS url additions")
