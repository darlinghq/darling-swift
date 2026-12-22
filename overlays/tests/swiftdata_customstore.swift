// SPDX-License-Identifier: Apache-2.0
// SwiftData: a custom DataStore written from the public documentation compiles against the framework's protocols, and the
// public result types and defaults behave. Marker: SWIFTOVL-SWIFTDATA-C5E9
import Darwin
import Foundation
@_spi(SwiftDataPrivate) import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-C5E9"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

final class Person: PersistentModel {
    var persistentBackingData: any BackingData<Person>
    init(backingData: any BackingData<Person>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [.init(name: "name", keypath: \Person.name, defaultValue: "")] }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
}

struct MemorySnapshot: DataStoreSnapshot {
    let persistentIdentifier: PersistentIdentifier
    var values: [String: String] = [:]
    init(from backingData: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData]) {
        persistentIdentifier = backingData.persistentModelID ?? (try! PersistentIdentifier.identifier(for: "memory", entityName: "?", primaryKey: UUID().uuidString))
    }
    init(identifier: PersistentIdentifier, values: [String: String]) {
        persistentIdentifier = identifier
        self.values = values
    }
    func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]?) -> MemorySnapshot {
        MemorySnapshot(identifier: persistentIdentifier, values: values)
    }
}

struct MemoryConfiguration: DataStoreConfiguration {
    typealias Store = MemoryStore
    var name: String
    var schema: Schema?
}

final class MemoryStore: DataStoreBatching {
    typealias Configuration = MemoryConfiguration
    typealias Snapshot = MemorySnapshot
    let identifier = "memory-store"
    let configuration: MemoryConfiguration
    var schema: Schema { configuration.schema ?? Schema() }
    var rows: [PersistentIdentifier: MemorySnapshot] = [:]
    required init(_ configuration: MemoryConfiguration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws {
        self.configuration = configuration
    }
    func fetch<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, MemorySnapshot> {
        DataStoreFetchResult(descriptor: request.descriptor, fetchedSnapshots: Array(rows.values))
    }
    func save(_ request: DataStoreSaveChangesRequest<MemorySnapshot>) throws -> DataStoreSaveChangesResult<MemorySnapshot> {
        for snapshot in request.inserted + request.updated { rows[snapshot.persistentIdentifier] = snapshot }
        for snapshot in request.deleted { rows[snapshot.persistentIdentifier] = nil }
        return DataStoreSaveChangesResult(for: identifier)
    }
    func delete<T: PersistentModel>(_ request: DataStoreBatchDeleteRequest<T>) throws { rows = [:] }
}

let configuration = MemoryConfiguration(name: "mem", schema: Schema([Person.self]))
let store = try MemoryStore(configuration, migrationPlan: nil)
check(store.identifier == "memory-store" && store.configuration.name == "mem" && store.schema.entities.count == 1, "a custom store reads its configuration and schema")
check(MemoryConfiguration(name: "a", schema: nil) == MemoryConfiguration(name: "a", schema: nil) && MemoryConfiguration(name: "a", schema: nil) != MemoryConfiguration(name: "b", schema: nil), "a custom configuration is Hashable")
check((try? configuration.validate()) != nil, "the default validate accepts a configuration")
do { try store.erase(); check(false, "the default erase throws") } catch { check(error as? DataStoreError == .unsupportedFeature, "the default erase throws unsupportedFeature") }

// The result types.
let id1 = try PersistentIdentifier.identifier(for: "memory-store", entityName: "Person", primaryKey: 1)
let id2 = try PersistentIdentifier.identifier(for: "memory-store", entityName: "Person", primaryKey: 2)
let fetched = DataStoreFetchResult(descriptor: FetchDescriptor<Person>(), fetchedSnapshots: [MemorySnapshot(identifier: id1, values: [:])])
check(fetched.fetchedSnapshots.count == 1 && fetched.relatedSnapshots.isEmpty, "a fetch result defaults to no related snapshots")
let related = DataStoreFetchResult(descriptor: FetchDescriptor<Person>(), fetchedSnapshots: [], relatedSnapshots: [id2: MemorySnapshot(identifier: id2, values: ["k": "v"])])
check(related.relatedSnapshots[id2]?.values == ["k": "v"], "related snapshots are kept by identifier")
let plainResult = DataStoreSaveChangesResult<MemorySnapshot>(for: "s")
check(plainResult.storeIdentifier == "s" && plainResult.remappedIdentifiers.isEmpty && plainResult.snapshotsToReregister.isEmpty, "a save result defaults to no remapping")
let remapped = DataStoreSaveChangesResult(for: "s", remappedIdentifiers: [id1: id2], snapshotsToReregister: [id2: MemorySnapshot(identifier: id2, values: [:])])
check(remapped.remappedIdentifiers[id1] == id2 && remapped.snapshotsToReregister.count == 1, "a save result keeps its remapping and snapshots")

// The snapshot coding key and the error cases.
check(DataStoreSnapshotCodingKey.persistentIdentifier.stringValue == "persistentIdentifier" && DataStoreSnapshotCodingKey.modeledProperty("age").stringValue == "age", "coding key strings")
check(DataStoreSnapshotCodingKey(stringValue: "persistentIdentifier") != nil && DataStoreSnapshotCodingKey(stringValue: "age")?.stringValue == "age", "coding keys read back from their strings")
check(DataStoreSnapshotCodingKey.modeledProperty("a").intValue == nil && DataStoreSnapshotCodingKey(intValue: 1) == nil, "coding keys have no integer value")
let cases: [DataStoreError] = [.unsupportedFeature, .preferInMemoryFilter, .preferInMemorySort, .invalidPredicate]
check(Set(cases).count == 4 && cases[0] == .unsupportedFeature, "the four error cases are distinct")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
