// Copyright (C) 2026 Lubos Dolezel
//
// The UTType device accessors resolve and return the declared device types (inferred identifiers, see
// UTTypeDevices.swift); each conforms to com.apple.device, as the equivalent macOS types do (observed on
// macOS 26.7.3 through UTType(identifier)).
import Foundation
import UniformTypeIdentifiers

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

let expected: [(String, UTType, String)] = [
    ("_mac", UTType._mac, "com.apple.mac"),
    ("_iPhone", UTType._iPhone, "com.apple.iphone"),
    ("_iPad", UTType._iPad, "com.apple.ipad"),
    ("_iPodTouch", UTType._iPodTouch, "com.apple.ipod-touch"),
    ("_appleWatch", UTType._appleWatch, "com.apple.watch"),
    ("_appleTV", UTType._appleTV, "com.apple.apple-tv"),
    ("_homePod", UTType._homePod, "com.apple.homepod"),
    ("_appleVisionPro", UTType._appleVisionPro, "com.apple.vision-pro"),
]
let device = UTType("com.apple.device")
check(device != nil, "com.apple.device is declared")
for (name, type, identifier) in expected {
    check(type.identifier == identifier, "\(name) is \(identifier), got \(type.identifier)")
    check(type.isDeclared, "\(name) is a declared type")
    if let device = device { check(type.conforms(to: device), "\(name) conforms to com.apple.device") }
}

if failures == 0 { print("PASS: uttype_devices") }
exit(failures == 0 ? 0 : 1)
