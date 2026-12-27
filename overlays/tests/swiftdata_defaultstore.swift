// SPDX-License-Identifier: Apache-2.0
// SwiftData: DefaultStore in memory, driven through the internal request initializers, so this uses the -enable-testing build.
// Marker: SWIFTOVL-SWIFTDATA-6E02
import Darwin
import Foundation
@testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-6E02"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

final class Person: PersistentModel {
    var persistentBackingData: any BackingData<Person>
    init(backingData: any BackingData<Person>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "name", keypath: \Person.name, defaultValue: ""),
            .init(name: "friend", keypath: \Person.friend, defaultValue: nil, metadata: Schema.Relationship()),
            .init(name: "others", keypath: \Person.others, defaultValue: [Person](), metadata: Schema.Relationship()),
        ]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var friend: Person? { get { getValue(forKey: \.friend) } set { setValue(forKey: \.friend, to: newValue) } }
    var others: [Person] { get { getValue(forKey: \.others) } set { setValue(forKey: \.others, to: newValue) } }
}

func person(_ name: String) -> Person {
    let result = Person(backingData: Person.createBackingData())
    result.name = name
    return result
}
func snapshot(_ model: Person) -> DefaultSnapshot {
    var related: [PersistentIdentifier: any BackingData] = [:]
    return DefaultSnapshot(from: model.persistentBackingData, relatedBackingDatas: &related)
}
/// The snapshot of a saved row with some values replaced.
func edited(_ row: DefaultSnapshot, _ values: [String: StoredValue]) -> DefaultSnapshot {
    DefaultSnapshot(persistentIdentifier: row.persistentIdentifier, values: row.values.merging(values) { $1 })
}

let schema = Schema([Person.self])
let memory = ModelConfiguration("mem", schema: schema, isStoredInMemoryOnly: true)
let state = EditingState()
func save(_ store: DefaultStore, inserted: [DefaultSnapshot] = [], updated: [DefaultSnapshot] = [], deleted: [DefaultSnapshot] = []) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
    try store.save(DataStoreSaveChangesRequest(inserted: inserted, updated: updated, deleted: deleted, editingState: state))
}
func row(_ store: DefaultStore, _ id: PersistentIdentifier) -> DefaultSnapshot? {
    try! store.cachedSnapshots(for: [id], editingState: state)[id]
}
func fails(_ label: String, with expected: any Error & Equatable, _ body: () throws -> Void) {
    func matches<E: Error & Equatable>(_ error: any Error, _ expected: E) -> Bool { error as? E == expected }
    do { try body(); check(false, "\(label): nothing thrown") } catch { check(matches(error, expected), "\(label): \(type(of: error))") }
}

// Opening.
let store = try DefaultStore(memory)
check(store.name == "mem" && store.configuration == memory && store.schema === schema, "a store keeps its configuration, name and schema")
let other = try DefaultStore(memory, migrationPlan: nil)
check(UUID(uuidString: store.identifier) != nil && other.identifier != store.identifier, "each in-memory store has its own identifier")
fails("a store file is not written yet", with: DataStoreError.unsupportedFeature) { _ = try DefaultStore(ModelConfiguration(schema: schema, url: URL(fileURLWithPath: "/tmp/never.store"))) }
fails("no schema", with: SwiftDataError.loadIssueModelContainer) { _ = try DefaultStore(ModelConfiguration(isStoredInMemoryOnly: true)) }
func open(_ entities: Schema) throws -> DefaultStore { try DefaultStore(ModelConfiguration(schema: entities, isStoredInMemoryOnly: true)) }
let base = Schema.Entity("Base", subentities: Schema.Entity("Derived"))
fails("an entity with subentities", with: DataStoreError.unsupportedFeature) { _ = try open(Schema(base)) }
let orphan = Schema.Entity("Derived")
orphan.superentityName = "Base"
fails("an entity with a superentity", with: DataStoreError.unsupportedFeature) { _ = try open(Schema(orphan)) }
let constrained = Schema.Entity("Row")
constrained.uniquenessConstraints = [["missing"]]
fails("a uniqueness constraint", with: DataStoreError.unsupportedFeature) { _ = try open(Schema(constrained)) }

// Insert: permanent identifiers, references rewritten.
let ada = person("Ada"), bob = person("Bob")
ada.friend = bob
bob.others = [ada, bob]
let adaTemporary = ada.persistentModelID, bobTemporary = bob.persistentModelID
let first = try save(store, inserted: [snapshot(ada), snapshot(bob)])
let adaID = first.remappedIdentifiers[adaTemporary]!, bobID = first.remappedIdentifiers[bobTemporary]!
check(first.storeIdentifier == store.identifier && first.remappedIdentifiers.count == 2 && first.snapshotsToReregister.isEmpty, "an insert remaps every temporary identifier")
check(adaID.storeIdentifier == store.identifier && adaID.entityName == "Person" && adaID != bobID, "permanent identifiers name the store and entity and differ")
check(row(store, adaID)?.persistentIdentifier == adaID && row(store, adaTemporary) == nil, "rows are kept under permanent identifiers only")
check(row(store, adaID)?.values["friend"] == .ref(bobID) && row(store, bobID)?.values["others"] == .refs([adaID, bobID]), "references to new rows are rewritten, forward ones too")

// Update.
_ = try save(store, updated: [edited(row(store, adaID)!, ["name": .string("Ada L")])])
check(row(store, adaID)?.values["name"] == .string("Ada L") && row(store, bobID)?.values["name"] == .string("Bob"), "an update replaces its row only")
let ghost = snapshot(person("ghost"))
_ = try save(store, updated: [ghost])
check(row(store, ghost.persistentIdentifier) == nil, "an update of a row that does not exist is skipped")
let adaRow = row(store, adaID)!
fails("one identifier updated twice", with: SwiftDataError.modelValidationFailure) { _ = try save(store, updated: [adaRow, adaRow]) }
let twin = snapshot(person("twin"))
fails("one identifier inserted twice", with: SwiftDataError.modelValidationFailure) { _ = try save(store, inserted: [twin, twin]) }
let stray = person("stray")
stray.friend = person("never inserted")
fails("a reference to a model not in the request", with: SwiftDataError.modelValidationFailure) {
    _ = try save(store, inserted: [snapshot(stray)], updated: [edited(row(store, adaID)!, ["name": .string("half saved")])])
}
check(row(store, adaID)?.values["name"] == .string("Ada L"), "a failed save changes nothing")
fails("an entity the schema lacks", with: SwiftDataError.unknownSchema) {
    let id = try PersistentIdentifier.identifier(for: "x", entityName: "Nothing", primaryKey: 1)
    _ = try save(store, inserted: [DefaultSnapshot(persistentIdentifier: id, values: [:])])
}

// Delete: references go with the row.
let gone = row(store, adaID)!
_ = try save(store, deleted: [gone])
check(row(store, adaID) == nil, "a deleted row is gone")
check(row(store, bobID)?.values["others"] == .refs([bobID]), "a to-many drops a deleted row")
let follower = person("follower")
follower.friend = Person(backingData: ModelBackingData<Person>(baseline: [:], modelID: bobID, host: nil))
let followerTemporary = follower.persistentModelID
let followerID = try save(store, inserted: [snapshot(follower)]).remappedIdentifiers[followerTemporary]!
_ = try save(store, deleted: [row(store, bobID)!])
check(row(store, followerID)?.values["friend"] == .ref(nil), "a to-one to a deleted row is emptied")
check((try? save(store, deleted: [gone])) != nil, "deleting a row that is already gone does nothing")

// A reference to a row that is gone is dropped, whichever way it arrives.
func stored(_ id: PersistentIdentifier) -> Person { Person(backingData: ModelBackingData<Person>(baseline: [:], modelID: id, host: nil)) }
let target = person("target"), holder = person("holder")
holder.friend = target
holder.others = [target, holder]
let targetTemporary = target.persistentModelID, holderTemporary = holder.persistentModelID
let linked = try save(store, inserted: [snapshot(target), snapshot(holder)])
let targetID = linked.remappedIdentifiers[targetTemporary]!, holderID = linked.remappedIdentifiers[holderTemporary]!
let stale = row(store, holderID)!
_ = try save(store, deleted: [row(store, targetID)!])
_ = try save(store, updated: [edited(stale, ["name": .string("stale")])])
check(row(store, holderID)?.values["name"] == .string("stale") && row(store, holderID)?.values["friend"] == .ref(nil), "a stale update does not restore a to-one to a deleted row")
check(row(store, holderID)?.values["others"] == .refs([holderID]), "nor a to-many member")
_ = try save(store, deleted: [stale])
_ = try save(store, updated: [edited(stale, ["name": .string("back")])])
check(row(store, holderID) == nil, "an update does not bring a deleted row back")
let late = person("late")
late.friend = stored(targetID)
let lateTemporary = late.persistentModelID
let lateID = try save(store, inserted: [snapshot(late)]).remappedIdentifiers[lateTemporary]!
check(row(store, lateID)?.values["friend"] == .ref(nil), "an insert cannot refer to a deleted row")
let elsewhere = try PersistentIdentifier.identifier(for: "elsewhere", entityName: "Person", primaryKey: 1)
_ = try save(store, updated: [edited(row(store, lateID)!, ["friend": .ref(elsewhere)])])
check(row(store, lateID)?.values["friend"] == .ref(elsewhere), "a reference into another store is kept")

// erase, and a store that may not save.
try store.erase()
check(row(store, followerID) == nil, "erase removes every row")
let ghostly = person("ghostly")
ghostly.friend = stored(followerID)
let ghostlyTemporary = ghostly.persistentModelID
let ghostlyID = try save(store, inserted: [snapshot(ghostly)]).remappedIdentifiers[ghostlyTemporary]!
check(row(store, ghostlyID)?.values["friend"] == .ref(nil), "a reference to an erased row is dropped")
let fresh = person("after")
let freshTemporary = fresh.persistentModelID
let after = try save(store, inserted: [snapshot(fresh)])
check(![adaID, bobID, followerID].contains(after.remappedIdentifiers[freshTemporary]!), "after erase no identifier is used again")
store.initializeState(for: state); store.invalidateState(for: state)
check(row(store, after.remappedIdentifiers[freshTemporary]!) != nil, "the editing state methods leave the rows alone")
let readOnly = try DefaultStore(ModelConfiguration("ro", schema: schema, isStoredInMemoryOnly: true, allowsSave: false))
fails("save without allowsSave", with: DataStoreError.unsupportedFeature) { _ = try save(readOnly, inserted: [snapshot(person("x"))]) }
fails("erase without allowsSave", with: DataStoreError.unsupportedFeature) { try readOnly.erase() }

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
