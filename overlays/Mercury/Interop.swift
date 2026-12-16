// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Foundation
import XPC

extension NSLocking {
    public func withLock<Result>(perform body: () throws -> Result) rethrows -> Result {
        lock()
        defer { unlock() }
        return try body()
    }
}

extension OS_xpc_object {
    public var type: OpaquePointer { xpc_get_type(self) }
}

extension audit_token_t {
    public var processIdentifier: Int32 {
        // The sixth word is the PID in the Darwin audit token ABI.
        Int32(bitPattern: val.5)
    }
}

extension CustomNSError {
    public func wrapping(_ error: Error?) -> Self {
        guard let error, let storedType = Self.self as? any _BridgedStoredNSError.Type else {
            return self
        }

        var userInfo = errorUserInfo
        var causes: [Error] = []
        if let cause = userInfo.removeValue(forKey: NSUnderlyingErrorKey) as? Error {
            causes.append(cause)
        }
        let multipleKey = "NSMultipleUnderlyingErrorsKey"
        if let prior = userInfo.removeValue(forKey: multipleKey) as? [Any] {
            causes.append(contentsOf: prior.compactMap { $0 as? Error })
        }
        causes.append(error)

        if causes.count == 1 {
            userInfo[NSUnderlyingErrorKey] = causes[0] as NSError
        } else {
            userInfo[multipleKey] = causes.map { $0 as NSError }
        }

        let wrapped: NSError? = NSError(domain: Self.errorDomain, code: errorCode, userInfo: userInfo)
        guard let wrapped else { return self }
        return storedType.init(_nsError: wrapped) as? Self ?? self
    }
}
