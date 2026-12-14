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
