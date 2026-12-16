// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Foundation

public extension POSIXError {
    static var current: POSIXError? {
        let code = errno
        guard code != 0 else { return nil }
        return POSIXError(uncheckedCode: code, userInfo: [:])
    }

    static func current(or fallback: Int32) -> POSIXError {
        let code = errno
        return POSIXError(uncheckedCode: code == 0 ? fallback : code, userInfo: [:])
    }

    init(uncheckedCode code: Int32, userInfo: [String: Any]) {
        precondition(code != 0, "A POSIX error requires a nonzero code")
        let error: NSError? = NSError(domain: NSPOSIXErrorDomain, code: Int(code), userInfo: userInfo)
        self.init(_nsError: error!)
    }
}
