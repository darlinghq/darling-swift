// Copyright (C) 2026 Lubos Dolezel
//
// The device types of UTType that Swift programs import as static getters. Their exact declarations are not
// documented: each returns the type of the Apple device family it is named after, taken to be the identifier
// below (an inference from the names; the identifiers exist on macOS 26.7.3 and conform to com.apple.device).

import Foundation

extension UTType {
    public static var _mac: UTType { _deviceType("com.apple.mac") }
    public static var _iPhone: UTType { _deviceType("com.apple.iphone") }
    public static var _iPad: UTType { _deviceType("com.apple.ipad") }
    public static var _iPodTouch: UTType { _deviceType("com.apple.ipod-touch") }
    public static var _appleWatch: UTType { _deviceType("com.apple.watch") }
    public static var _appleTV: UTType { _deviceType("com.apple.apple-tv") }
    public static var _homePod: UTType { _deviceType("com.apple.homepod") }
    public static var _appleVisionPro: UTType { _deviceType("com.apple.vision-pro") }

    private static func _deviceType(_ identifier: String) -> UTType {
        return UTType(identifier) ?? UTType(importedAs: identifier, conformingTo: nil)
    }
}
