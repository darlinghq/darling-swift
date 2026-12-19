// Copyright (C) 2026 Lubos Dolezel

import Foundation
import XPC
#if DARLING_MERCURY
@_implementationOnly import _SwiftXPCOverlayShims
#endif

public protocol _Error: CustomNSError {}

extension _Error {
    public static func ~= (pattern: Self, error: any Error) -> Bool {
        let other = error as NSError
        #if DARLING_MERCURY
        return other.domain() == Self.errorDomain && other.code() == pattern.errorCode
        #else
        return other.domain == Self.errorDomain && other.code == pattern.errorCode
        #endif
    }

    public static func ~= (pattern: Self, error: Self) -> Bool {
        pattern.errorCode == error.errorCode
    }
}

public struct XPCError: _Error {
    public static var errorDomain: String { "com.apple.Mercury.error" }
    public let errorCode: Int
    public let errorUserInfo: [String: Any]

    public init(code: Int32, userInfo: [String: Any]) {
        errorCode = Int(code)
        errorUserInfo = userInfo
    }

    public static var connectionInvalid: Self {
        Self(code: 1001, userInfo: [NSLocalizedDescriptionKey: "The connection was invalidated."])
    }

    public static var connectionInterrupted: Self {
        Self(code: 1000, userInfo: [NSLocalizedDescriptionKey: "The connection was interrupted."])
    }

    static func unexpected(_ description: String) -> Self {
        Self(code: -1, userInfo: [NSLocalizedDescriptionKey: description])
    }

    static func received(_ object: xpc_object_t) -> Self {
        #if DARLING_MERCURY
        let interrupted = _swift_xpc_connection_interrupted()
        let invalid = _swift_xpc_connection_invalid()
        #else
        let interrupted: xpc_object_t? = XPC_ERROR_CONNECTION_INTERRUPTED
        let invalid: xpc_object_t? = XPC_ERROR_CONNECTION_INVALID
        #endif
        if let interrupted, object === interrupted { return .connectionInterrupted }
        if let invalid, object === invalid { return .connectionInvalid }
        return .unexpected("Expected an XPC dictionary.")
    }
}
