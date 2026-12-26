// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import DarlingAppleArchive

// The generic wrappers the Apple Archive classes derive from. A wrapper owns (or borrows) one C object and its
// traits type says how to destroy it; the public classes (ArchiveHeader, ArchiveByteStream, ...) specialise them.

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public protocol _AAObjectTraits {
    associatedtype AAType
    static func aaDestroy(_: AAType?)
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public protocol _AAEncodableProtocol {
    init?(withAAEncodedData data: UnsafeBufferPointer<UInt8>)
    func withAAEncodedData<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public class _AAObjectWrapper<T: _AAObjectTraits> {
    public typealias AAType = T.AAType

    var aaObject: T.AAType
    var aaObjectOwned: Bool

    public init(object aaObject: T.AAType, owned aaObjectOwned: Bool) {
        self.aaObject = aaObject
        self.aaObjectOwned = aaObjectOwned
    }

    deinit {
        if aaObjectOwned { T.aaDestroy(aaObject) }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public class _AAOptionalObjectWrapper<T: _AAObjectTraits> {
    public typealias AAType = T.AAType

    var aaObject: T.AAType?
    var aaObjectOwned: Bool

    public init(object aaObject: T.AAType?, owned aaObjectOwned: Bool) {
        self.aaObject = aaObject
        self.aaObjectOwned = aaObjectOwned
    }

    deinit {
        if aaObjectOwned, let aaObject { T.aaDestroy(aaObject) }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public class _AAOptionalObjectWrapperWithFilter<T: _AAObjectTraits> {
    public typealias AAType = T.AAType

    var aaObject: T.AAType?
    var aaObjectOwned: Bool
    /// Keeps the entry filter alive for as long as the C object may call it.
    var filter: ArchiveHeader._EntryFilterWrapper?

    public init(object aaObject: T.AAType?, owned aaObjectOwned: Bool, messageProc filter: ArchiveHeader._EntryFilterWrapper? = nil) {
        self.aaObject = aaObject
        self.aaObjectOwned = aaObjectOwned
        self.filter = filter
    }

    deinit {
        if aaObjectOwned, let aaObject { T.aaDestroy(aaObject) }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public struct _AAHeaderTraits: _AAObjectTraits {
    public typealias AAType = OpaquePointer
    public static func aaDestroy(_ object: OpaquePointer?) {
        if let object { AAHeaderDestroy(object) }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public struct _AAByteStreamTraits: _AAObjectTraits {
    public typealias AAType = OpaquePointer
    public static func aaDestroy(_ object: OpaquePointer?) {
        if let object { _ = AAByteStreamClose(object) }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public struct _AAArchiveStreamTraits: _AAObjectTraits {
    public typealias AAType = OpaquePointer
    public static func aaDestroy(_ object: OpaquePointer?) {
        if let object { _ = AAArchiveStreamClose(object) }
    }
}

/// Objects Darling's C library has no type for (field key sets, extended attribute blobs, encryption contexts) live
/// in Swift: the "C object" is the address of a retained `AnyObject`.
@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
enum _AABox {
    static func make(_ object: AnyObject) -> OpaquePointer {
        OpaquePointer(Unmanaged.passRetained(object).toOpaque())
    }

    static func get<Box: AnyObject>(_ pointer: OpaquePointer, as type: Box.Type = Box.self) -> Box {
        Unmanaged<Box>.fromOpaque(UnsafeRawPointer(pointer)).takeUnretainedValue()
    }

    static func destroy(_ pointer: OpaquePointer?) {
        if let pointer { Unmanaged<AnyObject>.fromOpaque(UnsafeRawPointer(pointer)).release() }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public struct _AAFieldKeySetTraits: _AAObjectTraits {
    public typealias AAType = OpaquePointer
    public static func aaDestroy(_ object: OpaquePointer?) { _AABox.destroy(object) }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public struct _AAEntryXATBlobTraits: _AAObjectTraits {
    public typealias AAType = OpaquePointer
    public static func aaDestroy(_ object: OpaquePointer?) { _AABox.destroy(object) }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
public struct AEAContextTraits: _AAObjectTraits {
    public typealias AAType = OpaquePointer
    public static func aaDestroy(_ object: OpaquePointer?) { _AABox.destroy(object) }
}
