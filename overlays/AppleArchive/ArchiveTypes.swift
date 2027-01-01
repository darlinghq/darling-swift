// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Compression
import DarlingAppleArchive

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public enum ArchiveError: Hashable, Error {
    case ioError
    case invalidValue
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public struct ArchiveFlags: Hashable, OptionSet {
    public static let ignoreOperationNotPermitted = ArchiveFlags(rawValue: 1 << 0)
    public static let archiveDeduplicateData = ArchiveFlags(rawValue: 1 << 1)
    public static let replaceAttributes = ArchiveFlags(rawValue: 1 << 3)
    public static let extractNoAutoDeduplicate = ArchiveFlags(rawValue: 1 << 4)
    public static let extractNoAutoSparse = ArchiveFlags(rawValue: 1 << 5)

    /// AA_FLAG_VERBOSITY: the level (clamped to 0...3) in the two top bits.
    public static func verbosity(level: Int) -> ArchiveFlags {
        ArchiveFlags(rawValue: UInt64(max(0, min(level, 3))) << 62)
    }

    public var rawValue: UInt64

    public init() {
        rawValue = 0
    }

    public init(rawValue: UInt64) {
        self.rawValue = rawValue
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public struct ArchiveCompression: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
    public static let none = ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_NONE))
    public static let lz4 = ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_LZ4))
    /// 0x505 (zlib level 5) as in the SDK's AADefs.h (verified on macOS); Darling's C header says 0x205.
    public static let zlib = ArchiveCompression(rawValue: 0x505)
    public static let lzma = ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_LZMA))
    public static let lzfse = ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_LZFSE))
    @available(macOS 13.3, iOS 16.4, tvOS 16.4, watchOS 9.4, *)
    public static let lzbitmap = ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_LZBITMAP))

    public init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    public init(algo: Compression.Algorithm) {
        switch algo {
        case .lzfse: self = .lzfse
        case .zlib: self = .zlib
        case .lz4: self = .lz4
        case .lzma: self = .lzma
        }
    }

    public typealias RawValue = UInt32
    public var rawValue: RawValue

    public var description: String {
        switch self {
        case .none: return "none"
        case .lz4: return "lz4"
        case .zlib: return "zlib"
        case .lzma: return "lzma"
        case .lzfse: return "lzfse"
        default: return rawValue == ArchiveCompression.lzbitmap.rawValue ? "lzbitmap" : "???"
        }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public struct ArchiveHash: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
    public static let crc32 = ArchiveHash(rawValue: UInt32(AA_HASH_FUNCTION_CRC32))
    public static let sha1 = ArchiveHash(rawValue: UInt32(AA_HASH_FUNCTION_SHA1))
    public static let sha256 = ArchiveHash(rawValue: UInt32(AA_HASH_FUNCTION_SHA256))
    public static let sha384 = ArchiveHash(rawValue: UInt32(AA_HASH_FUNCTION_SHA384))
    public static let sha512 = ArchiveHash(rawValue: UInt32(AA_HASH_FUNCTION_SHA512))

    public var rawValue: UInt32

    public init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    /// The digest size in bytes (0 for a value that is not a hash function).
    public var size: Int {
        switch self {
        case .crc32: return 4
        case .sha1: return 20
        case .sha256: return 32
        case .sha384: return 48
        case .sha512: return 64
        default: return 0
        }
    }

    public static let maxSize: Int = 64

    public var description: String {
        switch self {
        case .crc32: return "crc32"
        case .sha1: return "sha1"
        case .sha256: return "sha256"
        case .sha384: return "sha384"
        case .sha512: return "sha512"
        default: return "???"
        }
    }

    public typealias RawValue = UInt32
}
