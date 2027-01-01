// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public class ArchiveHeader: _AAObjectWrapper<_AAHeaderTraits>, _AAEncodableProtocol {
    required public init() {
        // AAHeaderCreate only fails when memory is exhausted.
        super.init(object: AAHeaderCreate()!, owned: true)
    }

    public init(copying s: ArchiveHeader) {
        super.init(object: AAHeaderCreateWithEncodedData(AAHeaderGetEncodedSize(s.aaObject), AAHeaderGetEncodedData(s.aaObject))!, owned: true)
    }

    /// The header of the file system object at `directory`/`path` with the fields of `keySet` (see `encodedHeader`).
    public init?(keySet: FieldKeySet, directory: FilePath, path: FilePath, flags: ArchiveFlags) {
        guard let encoded = Self.encodedHeader(keySet: keySet, directory: directory, path: path),
              let object = encoded.withUnsafeBufferPointer({ AAHeaderCreateWithEncodedData($0.count, $0.baseAddress) }) else {
            return nil
        }
        super.init(object: object, owned: true)
    }

    override public init(object aaObject: OpaquePointer, owned aaObjectOwned: Bool) {
        super.init(object: aaObject, owned: aaObjectOwned)
    }

    required public init?(withAAEncodedData data: UnsafeBufferPointer<UInt8>) {
        guard let base = data.baseAddress, let object = AAHeaderCreateWithEncodedData(data.count, base) else { return nil }
        super.init(object: object, owned: true)
    }

    public func withAAEncodedData<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R {
        try body(UnsafeBufferPointer(start: AAHeaderGetEncodedData(aaObject), count: AAHeaderGetEncodedSize(aaObject)))
    }

    public func field(forKey key: FieldKey) -> Field? {
        let index = AAHeaderGetKeyIndex(aaObject, key.cKey)
        return index < 0 ? nil : decodeField(at: Int(index))
    }

    /// Replaces the header by one that encodes `fields`. Traps when they cannot be encoded (an invalid field value,
    /// or more than 65535 encoded bytes), as the non-throwing mutators have no way to report it.
    func replaceFields(_ fields: [Field]) {
        guard let encoded = Self.encode(fields),
              let replacement = encoded.withUnsafeBufferPointer({ AAHeaderCreateWithEncodedData($0.count, $0.baseAddress) }) else {
            preconditionFailure("The fields are not valid or do not fit in the 65535 bytes of an Apple Archive header")
        }
        if aaObjectOwned { AAHeaderDestroy(aaObject) }
        aaObject = replacement
        aaObjectOwned = true
    }

    func allFields() -> [Field] {
        (0..<count).map(decodeField(at:))
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader: RandomAccessCollection, MutableCollection {
    public var startIndex: Int { 0 }
    public var endIndex: Int { Int(AAHeaderGetFieldCount(aaObject)) }

    public subscript(i: Int) -> Field {
        get {
            precondition(i >= 0 && i < endIndex, "Index out of range")
            return decodeField(at: i)
        }
        set {
            precondition(i >= 0 && i < endIndex, "Index out of range")
            var fields = allFields()
            fields[i] = newValue
            replaceFields(fields)
        }
    }

    public func removeAll() {
        replaceFields([])
    }

    @discardableResult
    public func remove(at i: Int) -> Field {
        precondition(i >= 0 && i < endIndex, "Index out of range")
        var fields = allFields()
        let removed = fields.remove(at: i)
        replaceFields(fields)
        return removed
    }

    public func append(_ newElement: Field) {
        replaceFields(allFields() + [newElement])
    }

    public typealias Element = Field
    public typealias Index = Int
    public typealias Indices = Range<Int>
    public typealias Iterator = IndexingIterator<ArchiveHeader>
    public typealias SubSequence = Slice<ArchiveHeader>
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader {
    public struct _FieldTypes: RandomAccessCollection {
        public let base: ArchiveHeader
        public var startIndex: Int { 0 }
        public var endIndex: Int { base.endIndex }
        public subscript(i: Int) -> FieldType { FieldType(rawValue: UInt32(truncatingIfNeeded: AAHeaderGetFieldType(base.aaObject, UInt32(i)))) }
        public typealias Element = FieldType
        public typealias Index = Int
        public typealias Indices = Range<Int>
        public typealias Iterator = IndexingIterator<_FieldTypes>
        public typealias SubSequence = Slice<_FieldTypes>
    }

    public struct _FieldKeys: RandomAccessCollection {
        public let base: ArchiveHeader
        public var startIndex: Int { 0 }
        public var endIndex: Int { base.endIndex }
        public subscript(i: Int) -> FieldKey { FieldKey(cKey: AAHeaderGetFieldKey(base.aaObject, UInt32(i))) }

        public func _customIndexOfEquatableElement(_ element: FieldKey) -> Int?? {
            let index = AAHeaderGetKeyIndex(base.aaObject, element.cKey)
            return .some(index < 0 ? nil : Int(index))
        }

        public typealias Element = FieldKey
        public typealias Index = Int
        public typealias Indices = Range<Int>
        public typealias Iterator = IndexingIterator<_FieldKeys>
        public typealias SubSequence = Slice<_FieldKeys>
    }

    public var fieldType: _FieldTypes { _FieldTypes(base: self) }
    public var fieldKey: _FieldKeys { _FieldKeys(base: self) }

    public var entryType: EntryType? {
        guard case .uint(_, let value)? = field(forKey: FieldKey("TYP")), let raw = UInt32(exactly: value) else { return nil }
        return EntryType(rawValue: raw)
    }

    public var entryPath: FilePath? {
        guard case .string(_, let value)? = field(forKey: FieldKey("PAT")) else { return nil }
        return FilePath(value)
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader {
    public struct FieldKey: Equatable, Hashable, CustomStringConvertible {
        let ikey: UInt32

        public init(_ key: String) {
            precondition(key.utf8.count == 3 && key.utf8.allSatisfy { ($0 >= 65 && $0 <= 90) || ($0 >= 48 && $0 <= 57) },
                         "Archive field keys are three characters of A-Z and 0-9")
            var value: UInt32 = 0
            for (index, byte) in key.utf8.enumerated() {
                value |= UInt32(byte) << (index * 8)
            }
            ikey = value
        }

        init(cKey: AAFieldKey) {
            ikey = UInt32(littleEndian: cKey.ikey) & 0xFFFFFF
        }

        var cKey: AAFieldKey {
            AAFieldKey(ikey: ikey.littleEndian)
        }

        public var description: String {
            String(decoding: [UInt8(truncatingIfNeeded: ikey), UInt8(truncatingIfNeeded: ikey >> 8), UInt8(truncatingIfNeeded: ikey >> 16)], as: UTF8.self)
        }

        public static func == (lhs: FieldKey, rhs: FieldKey) -> Bool {
            lhs.ikey == rhs.ikey
        }

        public func hash(into hasher: inout Hasher) {
            hasher.combine(ikey)
        }
    }

    public struct FieldType: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
        public static let flag = FieldType(rawValue: UInt32(AA_FIELD_TYPE_FLAG))
        public static let uint = FieldType(rawValue: UInt32(AA_FIELD_TYPE_UINT))
        public static let string = FieldType(rawValue: UInt32(AA_FIELD_TYPE_STRING))
        public static let hash = FieldType(rawValue: UInt32(AA_FIELD_TYPE_HASH))
        public static let timespec = FieldType(rawValue: UInt32(AA_FIELD_TYPE_TIMESPEC))
        public static let blob = FieldType(rawValue: UInt32(AA_FIELD_TYPE_BLOB))

        public var rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .flag: return "flag"
            case .uint: return "uint"
            case .string: return "string"
            case .hash: return "hash"
            case .timespec: return "timespec"
            case .blob: return "blob"
            default: return "???"
            }
        }

        public typealias RawValue = UInt32
    }

    public enum Field {
        case flag(key: FieldKey)
        case uint(key: FieldKey, value: UInt64)
        case string(key: FieldKey, value: String)
        case hash(key: FieldKey, hashFunction: ArchiveHash, value: ContiguousArray<UInt8>)
        case timespec(key: FieldKey, value: Darwin.timespec)
        case blob(key: FieldKey, size: UInt64, offset: UInt64 = 0)

        public var type: FieldType {
            switch self {
            case .flag: return .flag
            case .uint: return .uint
            case .string: return .string
            case .hash: return .hash
            case .timespec: return .timespec
            case .blob: return .blob
            }
        }

        public var key: FieldKey {
            switch self {
            case .flag(let key), .uint(let key, _), .string(let key, _), .hash(let key, _, _), .timespec(let key, _), .blob(let key, _, _):
                return key
            }
        }
    }

    public struct EntryType: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
        public static let regularFile = EntryType(rawValue: UInt32(UInt8(ascii: "F")))
        public static let directory = EntryType(rawValue: UInt32(UInt8(ascii: "D")))
        public static let link = EntryType(rawValue: UInt32(UInt8(ascii: "L")))
        public static let fifo = EntryType(rawValue: UInt32(UInt8(ascii: "P")))
        public static let characterSpecial = EntryType(rawValue: UInt32(UInt8(ascii: "C")))
        public static let blockSpecial = EntryType(rawValue: UInt32(UInt8(ascii: "B")))
        public static let socket = EntryType(rawValue: UInt32(UInt8(ascii: "S")))
        public static let whiteout = EntryType(rawValue: UInt32(UInt8(ascii: "W")))
        public static let door = EntryType(rawValue: UInt32(UInt8(ascii: "R")))
        public static let port = EntryType(rawValue: UInt32(UInt8(ascii: "T")))
        public static let metadata = EntryType(rawValue: UInt32(UInt8(ascii: "M")))

        public var rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .regularFile: return "regularFile"
            case .directory: return "directory"
            case .link: return "link"
            case .fifo: return "fifo"
            case .characterSpecial: return "characterSpecial"
            case .blockSpecial: return "blockSpecial"
            case .socket: return "socket"
            case .whiteout: return "whiteout"
            case .door: return "door"
            case .port: return "port"
            case .metadata: return "metadata"
            default: return "???"
            }
        }

        public typealias RawValue = UInt32
    }
}
