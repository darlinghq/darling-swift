// Copyright (C) 2026 Lubos Dolezel

@_exported import QuartzCore
import Darwin
import Foundation

// Preserve the CATransform3D bridge of the historical Swift SDK overlay.
extension CATransform3D: _ObjectiveCBridgeable {
    private static var objCType: UnsafePointer<CChar> {
        _getObjCTypeEncoding(CATransform3D.self)
    }

    public func _bridgeToObjectiveC() -> NSValue {
        var transform = self
        return NSValue(bytes: &transform, objCType: Self.objCType)
    }

    public static func _forceBridgeFromObjectiveC(_ source: NSValue, result: inout CATransform3D?) {
        let bridged = _conditionallyBridgeFromObjectiveC(source, result: &result)
        precondition(bridged, "NSValue does not contain a CATransform3D")
    }

    public static func _conditionallyBridgeFromObjectiveC(_ source: NSValue, result: inout CATransform3D?) -> Bool {
        guard strcmp(source.objCType, objCType) == 0 else {
            result = nil
            return false
        }
        var transform = CATransform3D()
        source.getValue(&transform)
        result = transform
        return true
    }

    public static func _unconditionallyBridgeFromObjectiveC(_ source: NSValue?) -> CATransform3D {
        var result: CATransform3D?
        _forceBridgeFromObjectiveC(source!, result: &result)
        return result!
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, *)
extension CAFrameRateRange {
    public init(minimum: Float, maximum: Float, preferred: Float? = nil) {
        self = CAFrameRateRangeMake(minimum, maximum, preferred ?? 0)
    }
}
