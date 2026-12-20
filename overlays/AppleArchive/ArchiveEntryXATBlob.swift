// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
final class _XATBlobStorage {
    var attributes: [ArchiveHeader.EntryXATBlob.ExtendedAttribute]

    init(_ attributes: [ArchiveHeader.EntryXATBlob.ExtendedAttribute] = []) {
        self.attributes = attributes
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader {
    /// The extended attributes of an entry. Darling's C library has no such type: the attributes live in Swift and
    /// the encoding is the XAT blob layout (a little-endian 32-bit record size, a NUL-terminated name, the value).
    public class EntryXATBlob: _AAObjectWrapper<_AAEntryXATBlobTraits>, _AAEncodableProtocol {
        public struct ExtendedAttribute: CustomStringConvertible, Equatable, Hashable {
            var key: String
            var data: ContiguousArray<UInt8>

            public init(key: String, data: ContiguousArray<UInt8>) {
                self.key = key
                self.data = data
            }

            public var description: String {
                "\(key): \(data.count) bytes"
            }

            public static func == (a: ExtendedAttribute, b: ExtendedAttribute) -> Bool {
                a.key == b.key && a.data == b.data
            }

            public func hash(into hasher: inout Hasher) {
                hasher.combine(key)
                hasher.combine(data)
            }
        }

        var storage: _XATBlobStorage { _AABox.get(aaObject) }

        required public init() {
            super.init(object: _AABox.make(_XATBlobStorage()), owned: true)
        }

        /// The extended attributes of the file at `directory`/`path` (the link itself, not its target).
        public init?(directory: FilePath, path: FilePath, flags: ArchiveFlags) {
            let full = directory.appending(path.components)
            guard let attributes = full.withPlatformString({ Self.readAttributes($0) }) else { return nil }
            super.init(object: _AABox.make(_XATBlobStorage(attributes)), owned: true)
        }

        override public init(object aaObject: OpaquePointer, owned aaObjectOwned: Bool) {
            super.init(object: aaObject, owned: aaObjectOwned)
        }

        required public init?(withAAEncodedData data: UnsafeBufferPointer<UInt8>) {
            var attributes: [ExtendedAttribute] = []
            var rest = data[...]
            while !rest.isEmpty {
                guard rest.count >= 6 else { return nil }
                let length = (0..<4).reduce(0) { $0 | Int(rest[rest.startIndex + $1]) << (8 * $1) }
                guard length >= 6, length <= rest.count else { return nil }
                let record = rest.prefix(length).dropFirst(4)
                guard let nul = record.firstIndex(of: 0), nul > record.startIndex else { return nil }
                attributes.append(ExtendedAttribute(
                    key: String(decoding: record[record.startIndex..<nul], as: UTF8.self),
                    data: ContiguousArray(record[(nul + 1)...])))
                rest = rest.dropFirst(length)
            }
            super.init(object: _AABox.make(_XATBlobStorage(attributes)), owned: true)
        }

        public func withAAEncodedData<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R {
            var bytes: [UInt8] = []
            for attribute in storage.attributes {
                let name = Array(attribute.key.utf8)
                let length = 4 + name.count + 1 + attribute.data.count
                bytes += (0..<4).map { UInt8(truncatingIfNeeded: length >> (8 * $0)) }
                bytes += name
                bytes.append(0)
                bytes += attribute.data
            }
            return try bytes.withUnsafeBufferPointer(body)
        }

        public func apply(directory: FilePath, path: FilePath, flags: ArchiveFlags = []) throws {
            let full = directory.appending(path.components)
            try full.withPlatformString { file in
                for attribute in storage.attributes {
                    let status = attribute.data.withUnsafeBytes {
                        setxattr(file, attribute.key, $0.baseAddress, $0.count, 0, XATTR_NOFOLLOW)
                    }
                    if status < 0 && !(errno == EPERM && flags.contains(.ignoreOperationNotPermitted)) {
                        throw ArchiveError.ioError
                    }
                }
            }
        }

        private static func readAttributes(_ file: UnsafePointer<CChar>) -> [ExtendedAttribute]? {
            let namesSize = listxattr(file, nil, 0, XATTR_NOFOLLOW)
            if namesSize < 0 { return errno == ENOTSUP ? [] : nil }
            var names = [CChar](repeating: 0, count: namesSize)
            guard listxattr(file, &names, namesSize, XATTR_NOFOLLOW) >= 0 else { return nil }
            var attributes: [ExtendedAttribute] = []
            var start = 0
            while start < namesSize {
                let name = names.withUnsafeBufferPointer { String(cString: $0.baseAddress! + start) }
                start += name.utf8.count + 1
                let size = getxattr(file, name, nil, 0, 0, XATTR_NOFOLLOW)
                guard size >= 0 else { return nil }
                var value = [UInt8](repeating: 0, count: size)
                guard getxattr(file, name, &value, size, 0, XATTR_NOFOLLOW) >= 0 else { return nil }
                attributes.append(ExtendedAttribute(key: name, data: ContiguousArray(value)))
            }
            return attributes
        }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader.EntryXATBlob: RandomAccessCollection, MutableCollection {
    public var startIndex: Int { 0 }
    public var endIndex: Int { storage.attributes.count }

    public subscript(i: Int) -> ExtendedAttribute {
        get { storage.attributes[i] }
        set { storage.attributes[i] = newValue }
    }

    public func removeAll() {
        storage.attributes.removeAll()
    }

    @discardableResult
    public func remove(at i: Int) -> ExtendedAttribute {
        storage.attributes.remove(at: i)
    }

    public func append(_ newElement: ExtendedAttribute) {
        storage.attributes.append(newElement)
    }

    public typealias Element = ExtendedAttribute
    public typealias Index = Int
    public typealias Indices = Range<Int>
    public typealias Iterator = IndexingIterator<ArchiveHeader.EntryXATBlob>
    public typealias SubSequence = Slice<ArchiveHeader.EntryXATBlob>
}
