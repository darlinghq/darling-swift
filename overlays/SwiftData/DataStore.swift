// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 10, visionOS 2, *)
/// A store that holds models as snapshots; ModelContainer routes a configuration to one.
public protocol DataStore: AnyObject {
	associatedtype Configuration: DataStoreConfiguration where Self == Self.Configuration.Store
	associatedtype Snapshot: DataStoreSnapshot
	var identifier: String { get }
	var schema: Schema { get }
	var configuration: Self.Configuration { get }
	init(_ configuration: Self.Configuration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws
	func erase() throws
	func fetch<T>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, Self.Snapshot> where T: PersistentModel
	func fetchCount<T>(_ request: DataStoreFetchRequest<T>) throws -> Int where T: PersistentModel
	func fetchIdentifiers<T>(_ request: DataStoreFetchRequest<T>) throws -> [PersistentIdentifier] where T: PersistentModel
	func save(_ request: DataStoreSaveChangesRequest<Self.Snapshot>) throws -> DataStoreSaveChangesResult<Self.Snapshot>
	func initializeState(for editingState: EditingState)
	func invalidateState(for editingState: EditingState)
	func cachedSnapshots(for persistentIdentifiers: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier: Self.Snapshot]
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public protocol DataStoreConfiguration: Hashable {
	associatedtype Store: DataStore where Self == Self.Store.Configuration
	var name: String { get }
	var schema: Schema? { get set }
	func validate() throws
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public typealias DataStoreSnapshotValue = Codable & Sendable

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public protocol DataStoreSnapshot: Decodable, Encodable, Sendable {
	var persistentIdentifier: PersistentIdentifier { get }
	init(from: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData])
	func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]?) -> Self
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public protocol DataStoreBatching: DataStore {
	func delete<T>(_ request: DataStoreBatchDeleteRequest<T>) throws where T: PersistentModel
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension DataStoreConfiguration {
	/// A configuration with nothing to check is valid.
	public func validate() throws {}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension DataStore {
	/// By counting what a fetch returns.
	public func fetchCount<T>(_ request: DataStoreFetchRequest<T>) throws -> Int where T: PersistentModel {
		return try fetch(request).fetchedSnapshots.count
	}

	/// By reading the identifiers of what a fetch returns.
	public func fetchIdentifiers<T>(_ request: DataStoreFetchRequest<T>) throws -> [PersistentIdentifier] where T: PersistentModel {
		return try fetch(request).fetchedSnapshots.map { $0.persistentIdentifier }
	}

	// probe: P52 (what a store that does not implement erase does when asked to; Darling fails loudly)
	public func erase() throws {
		throw DataStoreError.unsupportedFeature
	}

	// probe: P49 (when the context calls these; a store without state has nothing to do)
	public func initializeState(for editingState: EditingState) {}
	public func invalidateState(for editingState: EditingState) {}

	// probe: P49 (what macOS's default returns; Darling has no cache, so it returns no snapshots)
	public func cachedSnapshots(for persistentIdentifiers: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier: Self.Snapshot] {
		return [:]
	}
}
