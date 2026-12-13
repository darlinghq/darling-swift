// Copyright (C) 2026 Lubos Dolezel

import Foundation // Clang module

public typealias FileHandle = NSFileHandle

extension NSFileHandle {
    @available(macOS 10.15.4, iOS 13.4, tvOS 13.4, watchOS 6.2, *)
    @nonobjc
    public func read(upToCount count: Int) throws -> Data? {
        let data = try readDataUp(toLength: count)
        return data.isEmpty ? nil : data
    }

    @available(macOS 10.15.4, iOS 13.4, tvOS 13.4, watchOS 6.2, *)
    @nonobjc
    public func readToEnd() throws -> Data? {
        let data = try readDataToEndOfFileAndReturnError()
        return data.isEmpty ? nil : data
    }

    @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
    @nonobjc
    public func offset() throws -> UInt64 {
        var offset: UInt64 = 0
        try getOffset(&offset)
        return offset
    }

    @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
    @nonobjc
    public func write<T: DataProtocol>(contentsOf data: T) throws {
        // Use the NSError-returning selector so write failures become Swift errors.
        try write(Data(data), error: ())
    }
}
