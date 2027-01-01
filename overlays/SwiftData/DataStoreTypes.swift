// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 10, visionOS 2, *)
public enum DataStoreError: Error {
	case unsupportedFeature
	case preferInMemoryFilter
	case preferInMemorySort
	case invalidPredicate
}

/// The key of a snapshot's coded form: its identifier, or a modeled property by name.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public enum DataStoreSnapshotCodingKey: CodingKey {
	case persistentIdentifier
	case modeledProperty(String)

	// probe: P47 (the key macOS codes the identifier under; a property named persistentIdentifier would clash)
	public var stringValue: String {
		switch self {
		case .persistentIdentifier: return "persistentIdentifier"
		case .modeledProperty(let name): return name
		}
	}

	public init?(stringValue: String) {
		self = stringValue == "persistentIdentifier" ? .persistentIdentifier : .modeledProperty(stringValue)
	}

	public var intValue: Int? {
		return nil
	}

	public init?(intValue: Int) {
		return nil
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public struct DataStoreFetchRequest<T>: Sendable where T: PersistentModel {
	public let editingState: EditingState
	public let descriptor: FetchDescriptor<T>

	init(editingState: EditingState, descriptor: FetchDescriptor<T>) {
		self.editingState = editingState
		self.descriptor = descriptor
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public struct DataStoreFetchResult<ModelType, SnapshotType>: Sendable where ModelType: PersistentModel, SnapshotType: DataStoreSnapshot {
	public let descriptor: FetchDescriptor<ModelType>
	public let fetchedSnapshots: [SnapshotType]
	public let relatedSnapshots: [PersistentIdentifier: SnapshotType]

	public init(descriptor: FetchDescriptor<ModelType>, fetchedSnapshots: [SnapshotType], relatedSnapshots: [PersistentIdentifier: SnapshotType] = [:]) {
		self.descriptor = descriptor
		self.fetchedSnapshots = fetchedSnapshots
		self.relatedSnapshots = relatedSnapshots
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public struct DataStoreSaveChangesRequest<SnapshotType>: Sendable where SnapshotType: DataStoreSnapshot {
	public let inserted: [SnapshotType]
	public let updated: [SnapshotType]
	public let deleted: [SnapshotType]
	public let editingState: EditingState

	init(inserted: [SnapshotType], updated: [SnapshotType], deleted: [SnapshotType], editingState: EditingState) {
		self.inserted = inserted
		self.updated = updated
		self.deleted = deleted
		self.editingState = editingState
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
final public class DataStoreSaveChangesResult<T>: Sendable where T: DataStoreSnapshot {
	final public let remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]
	final public let storeIdentifier: String
	final public let snapshotsToReregister: [PersistentIdentifier: T]

	public init(for storeIdentifier: String, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier] = [:], snapshotsToReregister: [PersistentIdentifier: T] = [:]) {
		self.storeIdentifier = storeIdentifier
		self.remappedIdentifiers = remappedIdentifiers
		self.snapshotsToReregister = snapshotsToReregister
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public struct DataStoreBatchDeleteRequest<T>: Sendable where T: PersistentModel {
	public let editingState: EditingState
	public let predicate: Predicate<T>?
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public let includeSubclasses: Bool

	init(editingState: EditingState, predicate: Predicate<T>?, includeSubclasses: Bool) {
		self.editingState = editingState
		self.predicate = predicate
		self.includeSubclasses = includeSubclasses
	}
}

/// The editing session a request belongs to: a context's identity and author.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public struct EditingState: Identifiable, Sendable {
	public typealias ID = UUID
	public let id: UUID
	public var author: String?

	init(id: UUID = UUID(), author: String? = nil) {
		self.id = id
		self.author = author
	}
}
