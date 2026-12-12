// Copyright (C) 2026 Lubos Dolezel

import Foundation
@_exported import System

extension FilePath {
    // https://developer.apple.com/documentation/system/filepath/init(_:)-2gkpw
    @available(macOS 11.0, *)
    public init?(_ url: URL) {
        guard url.isFileURL else { return nil }
        // An omitted authority and localhost both denote the local file system.
        if let host = url.host, !host.isEmpty, host.lowercased() != "localhost" {
            return nil
        }
        guard let path = url.withUnsafeFileSystemRepresentation({ bytes in
            bytes.map { FilePath(platformString: $0) }
        }) else { return nil }
        self = path
    }
}
