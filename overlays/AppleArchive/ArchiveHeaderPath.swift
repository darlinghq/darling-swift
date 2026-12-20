// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader {
    /// The encoded header of the file system object at `directory`/`path` (the object itself, a symbolic link is
    /// not followed) with the fields of `keySet` that stat can fill, in macOS's order: TYP PAT LNK DEV UID GID MOD
    /// FLG CTM (the birth time) MTM, then INO NLK SIZ XAT. Other keys (DAT, BTM, hashes, ACL, cluster ids, ...) are
    /// skipped; writeDirectoryContents adds the DAT blob. Nil only when the object cannot be examined.
    static func encodedHeader(keySet: FieldKeySet, directory: FilePath, path: FilePath) -> [UInt8]? {
        let full = directory.appending(path.components)
        var info = stat()
        guard full.withPlatformString({ lstat($0, &info) }) == 0 else { return nil }
        let kind = info.st_mode & S_IFMT
        let entryType: EntryType
        switch kind {
        case S_IFREG: entryType = .regularFile
        case S_IFDIR: entryType = .directory
        case S_IFLNK: entryType = .link
        case S_IFIFO: entryType = .fifo
        case S_IFCHR: entryType = .characterSpecial
        case S_IFBLK: entryType = .blockSpecial
        case S_IFSOCK: entryType = .socket
        default: return nil
        }

        // A file that changes after this stat is archived inconsistently: writing its blob then fails.
        var fields: [Field] = []
        for name in ["TYP", "PAT", "LNK", "DEV", "UID", "GID", "MOD", "FLG", "CTM", "MTM", "INO", "NLK", "SIZ", "XAT"] {
            let key = FieldKey(name)
            guard keySet.contains(key) else { continue }
            switch name {
            case "TYP": fields.append(.uint(key: key, value: UInt64(entryType.rawValue)))
            case "PAT": fields.append(.string(key: key, value: path.string))
            case "LNK":
                guard kind == S_IFLNK else { continue }
                var buffer = [CChar](repeating: 0, count: Int(PATH_MAX) + 1)
                let length = full.withPlatformString { readlink($0, &buffer, buffer.count - 1) }
                guard length >= 0 else { return nil }
                buffer[length] = 0
                fields.append(.string(key: key, value: String(cString: buffer)))
            case "DEV":
                if kind == S_IFCHR || kind == S_IFBLK { fields.append(.uint(key: key, value: UInt64(info.st_rdev))) }
            case "SIZ":
                if kind == S_IFREG { fields.append(.uint(key: key, value: UInt64(info.st_size))) }
            case "UID": fields.append(.uint(key: key, value: UInt64(info.st_uid)))
            case "GID": fields.append(.uint(key: key, value: UInt64(info.st_gid)))
            case "MOD": fields.append(.uint(key: key, value: UInt64(info.st_mode & 0o7777)))
            case "FLG": fields.append(.uint(key: key, value: UInt64(info.st_flags)))
            case "INO": fields.append(.uint(key: key, value: UInt64(info.st_ino)))
            case "NLK": fields.append(.uint(key: key, value: UInt64(info.st_nlink)))
            case "MTM": fields.append(.timespec(key: key, value: info.st_mtimespec))
            case "CTM": fields.append(.timespec(key: key, value: info.st_birthtimespec))
            case "XAT":
                guard let xat = EntryXATBlob(directory: directory, path: path, flags: []) else { return nil }
                if !xat.isEmpty { fields.append(.blob(key: key, size: UInt64(xat.withAAEncodedData { $0.count }))) }
            default: break
            }
        }
        return encode(fields)
    }
}
