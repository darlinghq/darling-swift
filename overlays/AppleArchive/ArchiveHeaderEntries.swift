// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader {
    public struct EntryMessage: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
        public static let searchPruneDirectory = EntryMessage(rawValue: 10)
        public static let searchExclude = EntryMessage(rawValue: 11)
        public static let searchFail = EntryMessage(rawValue: 12)
        public static let extractBegin = EntryMessage(rawValue: 20)
        public static let extractEnd = EntryMessage(rawValue: 21)
        public static let extractFail = EntryMessage(rawValue: 22)
        public static let extractAttributes = EntryMessage(rawValue: 23)
        public static let extractXAT = EntryMessage(rawValue: 24)
        public static let extractACL = EntryMessage(rawValue: 25)
        public static let convertExclude = EntryMessage(rawValue: 40)
        public static let encodeScanning = EntryMessage(rawValue: 30)
        public static let encodeWriting = EntryMessage(rawValue: 31)
        public static let decodeReading = EntryMessage(rawValue: 60)
        public static let processExclude = EntryMessage(rawValue: UInt32(AA_ENTRY_MESSAGE_PROCESS_EXCLUDE))

        public var rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .searchPruneDirectory: return "searchPruneDirectory"
            case .searchExclude: return "searchExclude"
            case .searchFail: return "searchFail"
            case .extractBegin: return "extractBegin"
            case .extractEnd: return "extractEnd"
            case .extractFail: return "extractFail"
            case .extractAttributes: return "extractAttributes"
            case .extractXAT: return "extractXAT"
            case .extractACL: return "extractACL"
            case .convertExclude: return "convertExclude"
            case .encodeScanning: return "encodeScanning"
            case .encodeWriting: return "encodeWriting"
            case .decodeReading: return "decodeReading"
            case .processExclude: return "processExclude"
            default: return String(rawValue)
            }
        }

        public typealias RawValue = UInt32
    }

    public struct EntryMessageStatus: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
        public static let ok = EntryMessageStatus(rawValue: 0)
        public static let skip = EntryMessageStatus(rawValue: 1)
        public static let cancel = EntryMessageStatus(rawValue: -1)

        public var rawValue: Int32

        public init(rawValue: Int32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .ok: return "ok"
            case .skip: return "skip"
            case .cancel: return "cancel"
            default: return String(rawValue)
            }
        }

        public typealias RawValue = Int32
    }

    /// The attributes of an entry that an `extractAttributes` message lets the filter change.
    public class EntryAttributes {
        public var uid: UInt32?
        public var gid: UInt32?
        public var flg: UInt32?
        public var mod: UInt32?
        public var mtm: Darwin.timespec?
        public var ctm: Darwin.timespec?
        public var btm: Darwin.timespec?

        init() {}
    }

    public enum EntryFilterData {
        case header(ArchiveHeader)
        case entryAttributes(EntryAttributes)
        case entryXAT(EntryXATBlob)
    }

    public typealias EntryFilter = (EntryMessage, FilePath, EntryFilterData?) -> EntryMessageStatus

    /// Adapts a Swift entry filter to the C message callback; the stream that uses it keeps it alive.
    public class _EntryFilterWrapper {
        let filter: EntryFilter

        init(_ filter: @escaping EntryFilter) {
            self.filter = filter
        }

        var pointer: UnsafeMutableRawPointer {
            Unmanaged.passUnretained(self).toOpaque()
        }

        static let invoke: AAEntryMessageProc = { context, message, path, data in
            guard let context, let path else { return EntryMessageStatus.cancel.rawValue }
            let wrapper = Unmanaged<_EntryFilterWrapper>.fromOpaque(context).takeUnretainedValue()
            let message = EntryMessage(rawValue: message)
            var details: EntryFilterData?
            if [.extractBegin, .convertExclude, .processExclude].contains(message), let data {
                let header = OpaquePointer(data)
                guard let copy = AAHeaderCreateWithEncodedData(AAHeaderGetEncodedSize(header), AAHeaderGetEncodedData(header)) else {
                    return EntryMessageStatus.cancel.rawValue
                }
                details = .header(ArchiveHeader(object: copy, owned: true))
            }
            return wrapper.filter(message, FilePath(platformString: path), details).rawValue
        }
    }
}
