// Copyright (C) 2026 Lubos Dolezel
//
// The device types of UTType that Swift programs import as static getters. Each returns the declared type of the Apple
// device family it is named after. Observed on macOS 26.7.3 by calling the getters of the system framework: the
// identifiers below, all declared and all conforming to com.apple.device (the iPod Touch type is com.apple.ipod and the
// Apple Vision Pro type is com.apple.visionpro).

import Foundation

extension UTType {
    public static var _mac: UTType { _deviceType("com.apple.mac") }
    public static var _iPhone: UTType { _deviceType("com.apple.iphone") }
    public static var _iPad: UTType { _deviceType("com.apple.ipad") }
    public static var _iPodTouch: UTType { _deviceType("com.apple.ipod") }
    public static var _appleWatch: UTType { _deviceType("com.apple.watch") }
    public static var _appleTV: UTType { _deviceType("com.apple.apple-tv") }
    public static var _homePod: UTType { _deviceType("com.apple.homepod") }
    public static var _appleVisionPro: UTType { _deviceType("com.apple.visionpro") }

    private static func _deviceType(_ identifier: String) -> UTType {
        return UTType(identifier) ?? UTType(importedAs: identifier, conformingTo: nil)
    }
}
