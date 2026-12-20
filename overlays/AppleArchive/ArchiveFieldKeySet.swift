// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import DarlingAppleArchive

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
final class _FieldKeySetStorage {
    var keys: [ArchiveHeader.FieldKey]

    init(_ keys: [ArchiveHeader.FieldKey] = []) {
        self.keys = keys
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader {
    /// An ordered set of the three-letter field keys that an archive entry records (for example "TYP,PAT,DAT").
    /// Darling's C library has no key set type: the keys live in Swift.
    final public class FieldKeySet: _AAObjectWrapper<_AAFieldKeySetTraits> {
        var storage: _FieldKeySetStorage { _AABox.get(aaObject) }

        required public init() {
            super.init(object: _AABox.make(_FieldKeySetStorage()), owned: true)
        }

        /// Parses a comma-separated list of field keys; nil when an element is not a field key.
        public init?(_ s: String) {
            var keys: [FieldKey] = []
            for element in s.split(separator: ",", omittingEmptySubsequences: true) {
                guard element.utf8.count == 3, !element.utf8.contains(0) else { return nil }
                let key = FieldKey(String(element))
                if !keys.contains(key) { keys.append(key) }
            }
            super.init(object: _AABox.make(_FieldKeySetStorage(keys)), owned: true)
        }

        public init(copying s: FieldKeySet) {
            super.init(object: _AABox.make(_FieldKeySetStorage(s.storage.keys)), owned: true)
        }

        override public init(object aaObject: OpaquePointer, owned aaObjectOwned: Bool) {
            super.init(object: aaObject, owned: aaObjectOwned)
        }

        /// The keys of an entry written by an archive-creating tool by default: type, path, link target, device,
        /// data, owner, group, mode, flags and the modification, birth and change times (the original's default
        /// set is not documented in terms of keys).
        public static var defaultForArchive: FieldKeySet {
            FieldKeySet("TYP,PAT,LNK,DEV,DAT,UID,GID,MOD,FLG,MTM,BTM,CTM")!
        }

        /// The keys of a manifest of a file tree: the archive keys without the data, plus its SHA-256 (not
        /// documented either).
        public static var defaultForManifest: FieldKeySet {
            FieldKeySet("TYP,PAT,LNK,DEV,UID,GID,MOD,FLG,MTM,BTM,CTM,SH2")!
        }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveHeader.FieldKeySet: CustomStringConvertible, RandomAccessCollection, SetAlgebra {
    public typealias Index = Int
    public typealias Element = ArchiveHeader.FieldKey

    @discardableResult
    final public func insert(_ newMember: __owned Element) -> (inserted: Bool, memberAfterInsert: Element) {
        if storage.keys.contains(newMember) { return (false, newMember) }
        storage.keys.append(newMember)
        return (true, newMember)
    }

    @discardableResult
    final public func remove(_ member: Element) -> Element? {
        guard let index = storage.keys.firstIndex(of: member) else { return nil }
        return storage.keys.remove(at: index)
    }

    @discardableResult
    final public func update(with newMember: __owned Element) -> Element? {
        if let index = storage.keys.firstIndex(of: newMember) {
            let old = storage.keys[index]
            storage.keys[index] = newMember
            return old
        }
        storage.keys.append(newMember)
        return nil
    }

    final public func formUnion(_ other: ArchiveHeader.FieldKeySet) {
        for key in other.storage.keys { insert(key) }
    }

    final public func formIntersection(_ other: ArchiveHeader.FieldKeySet) {
        storage.keys.removeAll { !other.contains($0) }
    }

    final public func formSymmetricDifference(_ other: __owned ArchiveHeader.FieldKeySet) {
        let shared = storage.keys.filter(other.contains)
        for key in other.storage.keys where !shared.contains(key) { insert(key) }
        storage.keys.removeAll { shared.contains($0) }
    }

    final public func union(_ other: ArchiveHeader.FieldKeySet) -> ArchiveHeader.FieldKeySet {
        let result = ArchiveHeader.FieldKeySet(copying: self)
        result.formUnion(other)
        return result
    }

    final public func intersection(_ other: ArchiveHeader.FieldKeySet) -> ArchiveHeader.FieldKeySet {
        let result = ArchiveHeader.FieldKeySet(copying: self)
        result.formIntersection(other)
        return result
    }

    final public __consuming func symmetricDifference(_ other: __owned ArchiveHeader.FieldKeySet) -> ArchiveHeader.FieldKeySet {
        let result = ArchiveHeader.FieldKeySet(copying: self)
        result.formSymmetricDifference(other)
        return result
    }

    final public var isEmpty: Bool { storage.keys.isEmpty }
    final public var startIndex: Int { 0 }
    final public var endIndex: Int { storage.keys.count }
    final public subscript(i: Int) -> ArchiveHeader.FieldKey { storage.keys[i] }

    final public func contains(_ member: ArchiveHeader.FieldKey) -> Bool {
        storage.keys.contains(member)
    }

    public static func == (lhs: ArchiveHeader.FieldKeySet, rhs: ArchiveHeader.FieldKeySet) -> Bool {
        Set(lhs.storage.keys) == Set(rhs.storage.keys)
    }

    final public var description: String {
        storage.keys.map(\.description).joined(separator: ",")
    }

    public typealias ArrayLiteralElement = Element
    public typealias Indices = Range<Index>
    public typealias Iterator = IndexingIterator<ArchiveHeader.FieldKeySet>
    public typealias SubSequence = Slice<ArchiveHeader.FieldKeySet>
}
