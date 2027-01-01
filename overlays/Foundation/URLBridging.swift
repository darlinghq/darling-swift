// Copyright (C) 2026 Lubos Dolezel
//
// The Objective-C bridging of URLComponents and URLQueryItem to NSURLComponents and NSURLQueryItem, as the
// public _ObjectiveCBridgeable protocol and Foundation's documentation describe it: a value converts to a
// reference object holding the same parts, and back.

@_exported import Foundation // Clang module

extension URLQueryItem : ReferenceConvertible, _ObjectiveCBridgeable {
    public typealias ReferenceType = NSURLQueryItem

    public func _bridgeToObjectiveC() -> NSURLQueryItem {
        return NSURLQueryItem(name: name, value: value)
    }

    public static func _forceBridgeFromObjectiveC(_ source: NSURLQueryItem, result: inout URLQueryItem?) {
        result = URLQueryItem(name: source.name, value: source.value)
    }

    @discardableResult
    public static func _conditionallyBridgeFromObjectiveC(_ source: NSURLQueryItem, result: inout URLQueryItem?) -> Bool {
        _forceBridgeFromObjectiveC(source, result: &result)
        return true
    }

    public static func _unconditionallyBridgeFromObjectiveC(_ source: NSURLQueryItem?) -> URLQueryItem {
        guard let source = source else { return URLQueryItem(name: "", value: nil) }
        var result: URLQueryItem?
        _forceBridgeFromObjectiveC(source, result: &result)
        return result!
    }
}

extension URLComponents : ReferenceConvertible, _ObjectiveCBridgeable {
    public typealias ReferenceType = NSURLComponents

    public func _bridgeToObjectiveC() -> NSURLComponents {
        let components = NSURLComponents()!
        components.scheme = scheme
        components.percentEncodedUser = percentEncodedUser
        components.percentEncodedPassword = percentEncodedPassword
        components.percentEncodedHost = percentEncodedHost
        components.port = port.map { NSNumber(value: $0) }
        components.percentEncodedPath = percentEncodedPath
        components.percentEncodedQuery = percentEncodedQuery
        components.percentEncodedFragment = percentEncodedFragment
        return components
    }

    public static func _forceBridgeFromObjectiveC(_ source: NSURLComponents, result: inout URLComponents?) {
        var components = URLComponents()
        components.scheme = source.scheme
        components.percentEncodedUser = source.percentEncodedUser
        components.percentEncodedPassword = source.percentEncodedPassword
        components.percentEncodedHost = source.percentEncodedHost
        if let port = source.port as NSNumber? {
            components.port = Int(port.int32Value)
        }
        components.percentEncodedPath = source.percentEncodedPath ?? ""
        components.percentEncodedQuery = source.percentEncodedQuery
        components.percentEncodedFragment = source.percentEncodedFragment
        result = components
    }

    @discardableResult
    public static func _conditionallyBridgeFromObjectiveC(_ source: NSURLComponents, result: inout URLComponents?) -> Bool {
        _forceBridgeFromObjectiveC(source, result: &result)
        return true
    }

    public static func _unconditionallyBridgeFromObjectiveC(_ source: NSURLComponents?) -> URLComponents {
        guard let source = source else { return URLComponents() }
        var result: URLComponents?
        _forceBridgeFromObjectiveC(source, result: &result)
        return result!
    }
}
