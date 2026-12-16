// FileHandle.seekToEnd(), written from the public Foundation API documentation on top of the NSError-returning
// methods of Darling's NSFileHandle.

@_exported import Foundation // Clang module

extension NSFileHandle {
    /// Moves to the end of the file and returns the new offset.
    @available(macOS 10.15.4, iOS 13.4, watchOS 6.2, tvOS 13.4, *)
    @nonobjc
    @discardableResult
    public func seekToEnd() throws -> UInt64 {
        var offset: UInt64 = 0
        try seek(toEndReturningOffset: &offset)
        return offset
    }
}
