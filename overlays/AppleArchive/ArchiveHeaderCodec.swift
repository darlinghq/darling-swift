// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

// Reading fields goes through Darling's AAHeader getters. Darling's library has no header setters, so a changed
// header is encoded here (the AA01 field representations of libAppleArchive/header.c) and parsed back by
// AAHeaderCreateWithEncodedData.

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader {
    func decodeField(at i: Int) -> Field {
        let header: OpaquePointer = aaObject
        let index = UInt32(i)
        let key = FieldKey(cKey: AAHeaderGetFieldKey(header, index))
        switch AAHeaderGetFieldType(header, index) {
        case Int32(AA_FIELD_TYPE_UINT):
            var value: UInt64 = 0
            _ = AAHeaderGetFieldUInt(header, index, &value)
            return .uint(key: key, value: value)
        case Int32(AA_FIELD_TYPE_STRING):
            var length = 0
            _ = AAHeaderGetFieldString(header, index, 0, nil, &length)
            var bytes = [CChar](repeating: 0, count: length + 1)
            _ = AAHeaderGetFieldString(header, index, length + 1, &bytes, nil)
            return .string(key: key, value: String(cString: bytes))
        case Int32(AA_FIELD_TYPE_HASH):
            var function: AAHashFunction = 0
            _ = AAHeaderGetFieldHash(header, index, 0, &function, nil)
            var value = [UInt8](repeating: 0, count: ArchiveHash(rawValue: function).size)
            _ = AAHeaderGetFieldHash(header, index, value.count, nil, &value)
            return .hash(key: key, hashFunction: ArchiveHash(rawValue: function), value: ContiguousArray(value))
        case Int32(AA_FIELD_TYPE_TIMESPEC):
            var value = timespec()
            _ = AAHeaderGetFieldTimespec(header, index, &value)
            return .timespec(key: key, value: value)
        case Int32(AA_FIELD_TYPE_BLOB):
            var size: UInt64 = 0
            var offset: UInt64 = 0
            _ = AAHeaderGetFieldBlob(header, index, &size, &offset)
            return .blob(key: key, size: size, offset: offset)
        default:
            return .flag(key: key)
        }
    }

    private static let hashRepresentation: [Int: UInt8] = [4: UInt8(ascii: "F"), 20: UInt8(ascii: "G"), 32: UInt8(ascii: "H"), 48: UInt8(ascii: "I"), 64: UInt8(ascii: "J")]

    /// The AA01 header record for `fields`; nil when it exceeds the 16-bit record size, a timespec has nanoseconds
    /// outside 0..<1e9, or a hash is not the digest size of its function.
    static func encode(_ fields: [Field]) -> [UInt8]? {
        var out: [UInt8] = Array("AA01".utf8) + [0, 0]
        func le(_ value: UInt64, _ bytes: Int) {
            for shift in 0..<bytes { out.append(UInt8(truncatingIfNeeded: value >> (8 * UInt64(shift)))) }
        }
        for field in fields {
            out += Array(field.key.description.utf8)
            switch field {
            case .flag:
                out.append(UInt8(ascii: "*"))
            case .uint(_, let value):
                let (tag, bytes): (Character, Int) = value <= 0xFF ? ("1", 1) : value <= 0xFFFF ? ("2", 2) : value <= 0xFFFF_FFFF ? ("4", 4) : ("8", 8)
                out.append(tag.asciiValue!)
                le(value, bytes)
            case .string(_, let value):
                let utf8 = Array(value.utf8)
                guard utf8.count <= 0xFFFF else { return nil }
                out.append(UInt8(ascii: "P"))
                le(UInt64(utf8.count), 2)
                out += utf8
            case .hash(_, let function, let value):
                guard value.count == function.size, let tag = Self.hashRepresentation[function.size] else { return nil }
                out.append(tag)
                out += value
            case .timespec(_, let value):
                guard value.tv_nsec >= 0 && value.tv_nsec < 1_000_000_000 else { return nil }
                let nanoseconds = UInt64(value.tv_nsec)
                out.append(UInt8(ascii: nanoseconds == 0 ? "S" : "T"))
                le(UInt64(bitPattern: Int64(value.tv_sec)), 8)
                if nanoseconds != 0 { le(nanoseconds, 4) }
            case .blob(_, let size, _):
                let (tag, bytes): (Character, Int) = size <= 0xFFFF ? ("A", 2) : size <= 0xFFFF_FFFF ? ("B", 4) : ("C", 8)
                out.append(tag.asciiValue!)
                le(size, bytes)
            }
        }
        guard out.count <= Int(UInt16.max) else { return nil }
        out[4] = UInt8(truncatingIfNeeded: out.count)
        out[5] = UInt8(truncatingIfNeeded: out.count >> 8)
        return out
    }
}
