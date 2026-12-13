// Copyright (C) 2026 Lubos Dolezel

import Foundation // Clang module

public typealias FileHandle = NSFileHandle

extension NSFileHandle {
    @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
    @nonobjc
    public func write<T: DataProtocol>(contentsOf data: T) throws {
        // Use the NSError-returning selector so write failures become Swift errors.
        try write(Data(data), error: ())
    }
}
