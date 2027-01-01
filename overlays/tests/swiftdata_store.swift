// SPDX-License-Identifier: Apache-2.0
// SwiftData internals, through a test-only build of the same sources made with -enable-testing (swiftdata.cmake).
// Marker: SWIFTOVL-SWIFTDATA-4B7A
import Darwin
import Foundation
@_spi(SwiftDataPrivate) @testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-4B7A"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// The testing build's internals are reachable: this is what the @testable approach has to prove under library evolution.
var loads: [Range<Int>] = []
let collection = FetchResultsCollection<Int>(count: 7, batchSize: 3) { range in
    loads.append(range)
    return range.map { $0 * 10 }
}
check(collection.count == 7 && collection.startIndex == 0 && collection.endIndex == 7, "a collection has the requested count")
check(collection[0] == 0 && collection[1] == 10 && collection[2] == 20 && loads == [0..<3], "positions in one batch load it once")
check(collection[3] == 30 && collection[6] == 60 && loads == [0..<3, 3..<6, 6..<7], "each batch loads when first reached, the last one short")
check(collection[6] == 60 && loads.count == 3, "the last batch stays cached")
check(Array(collection) == [0, 10, 20, 30, 40, 50, 60] && Array(collection.reversed()) == [60, 50, 40, 30, 20, 10, 0], "iteration and reversal read every position")
check(collection[collection.index(collection.startIndex, offsetBy: 4)] == 40 && collection.index(before: collection.endIndex) == 6 && collection.distance(from: 2, to: 5) == 3, "random access arithmetic")
let slice = collection[2..<5]
check(Array(slice) == [20, 30, 40] && slice.count == 3, "a slice reads its range")
let copy = collection
check(copy[5] == 50, "a copy of a collection reads the same elements")
let empty = FetchResultsCollection<Int>(count: 0, batchSize: 4) { _ in [] }
check(empty.isEmpty && empty.startIndex == empty.endIndex, "an empty collection is empty")

// EditingState and the requests: internal initializers, public readers.
let state = EditingState(author: "tester")
check(state.author == "tester" && state.id == state.id && EditingState().id != EditingState().id, "an editing state has an author and a fresh UUID")
let keepId = UUID()
check(EditingState(id: keepId).id == keepId && EditingState(id: keepId).author == nil, "an editing state keeps a given id")
final class Thing: PersistentModel {
    var persistentBackingData: any BackingData<Thing>
    init(backingData: any BackingData<Thing>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [] }
}
let descriptor = FetchDescriptor<Thing>()
let request = DataStoreFetchRequest(editingState: state, descriptor: descriptor)
check(request.editingState.id == state.id && request.descriptor == descriptor, "a fetch request keeps its state and descriptor")
let batch = DataStoreBatchDeleteRequest<Thing>(editingState: state, predicate: nil, includeSubclasses: true)
check(batch.predicate == nil && batch.includeSubclasses && batch.editingState.id == state.id, "a batch delete request keeps its fields")

struct Row: DataStoreSnapshot {
    let persistentIdentifier: PersistentIdentifier
    init(_ identifier: PersistentIdentifier) { persistentIdentifier = identifier }
    init(from backingData: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData]) { fatalError("not used") }
    func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]?) -> Row { Row(persistentIdentifier) }
}
let saveRequest = DataStoreSaveChangesRequest<Row>(inserted: [], updated: [], deleted: [], editingState: state)
check(saveRequest.inserted.isEmpty && saveRequest.editingState.id == state.id, "a save request keeps its fields")

// The default DataStore members, through a store that only fetches.
final class FetchOnlyStore: DataStore {
    struct Configuration: DataStoreConfiguration {
        typealias Store = FetchOnlyStore
        var name = "fetch-only"
        var schema: Schema?
    }
    typealias Snapshot = Row
    let identifier = "fetch-only"
    let configuration = Configuration()
    let schema = Schema()
    let rows: [Row]
    var fetches = 0
    init(rows: [Row]) { self.rows = rows }
    required init(_ configuration: Configuration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws { rows = [] }
    func fetch<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, Row> {
        fetches += 1
        return DataStoreFetchResult(descriptor: request.descriptor, fetchedSnapshots: rows)
    }
    func save(_ request: DataStoreSaveChangesRequest<Row>) throws -> DataStoreSaveChangesResult<Row> { DataStoreSaveChangesResult(for: identifier) }
}
let idA = try PersistentIdentifier.identifier(for: "s", entityName: "Thing", primaryKey: 1)
let idB = try PersistentIdentifier.identifier(for: "s", entityName: "Thing", primaryKey: 2)
let fetchOnly = FetchOnlyStore(rows: [Row(idA), Row(idB)])
check(try fetchOnly.fetchCount(request) == 2 && fetchOnly.fetches == 1, "the default fetchCount counts a fetch")
check(try fetchOnly.fetchIdentifiers(request) == [idA, idB] && fetchOnly.fetches == 2, "the default fetchIdentifiers reads a fetch")
check(try fetchOnly.cachedSnapshots(for: [idA], editingState: state).isEmpty, "the default caches nothing")
fetchOnly.initializeState(for: state); fetchOnly.invalidateState(for: state)
check(fetchOnly.fetches == 2, "the state hooks do nothing")

// StoredSchema: encode, decode, classify.
func attribute(_ name: String, _ type: Any.Type, original: String? = nil, options: [Schema.Attribute.Option] = [], defaultValue: Any? = nil) -> Schema.Attribute {
    Schema.Attribute(name: name, originalName: original, options: options, valueType: type, defaultValue: defaultValue)
}
func relationship(_ name: String, _ type: Any.Type, to destination: String, rule: Schema.Relationship.DeleteRule = .nullify) -> Schema.Relationship {
    let result = Schema.Relationship(deleteRule: rule)
    result.name = name; result.valueType = type; result.destination = destination
    return result
}
// Schema takes its entities as a variadic list, which cannot be forwarded from an array.
func schema(version: Schema.Version = Schema.Version(1, 0, 0), _ entities: Schema.Entity...) -> StoredSchema {
    switch entities.count {
    case 1: return StoredSchema(Schema(entities[0], version: version))
    case 2: return StoredSchema(Schema(entities[0], entities[1], version: version))
    case 3: return StoredSchema(Schema(entities[0], entities[1], entities[2], version: version))
    default: fatalError("the test helper takes one to three entities")
    }
}
let base = schema(version: Schema.Version(1, 0, 0),
    Schema.Entity("Person", properties: attribute("name", String.self), attribute("age", Int.self), attribute("nick", String?.self),
                  relationship("pets", [Thing].self, to: "Thing")),
    Schema.Entity("Thing", properties: attribute("label", String.self)))
let again = schema(version: Schema.Version(2, 0, 0),
    Schema.Entity("Thing", properties: attribute("label", String.self)),
    Schema.Entity("Person", properties: relationship("pets", [Thing].self, to: "Thing"), attribute("nick", String?.self), attribute("age", Int.self), attribute("name", String.self)))
check(base.version == Schema.Version(1, 0, 0) && base.entities.map(\.name) == ["Person", "Thing"], "a stored schema sorts entities and keeps the version")
check(base.entities[0].properties.map(\.name) == ["age", "name", "nick", "pets"], "a stored entity sorts its properties")
let data = try base.encoded()
check(try StoredSchema.decode(data) == base && (try StoredSchema.decode(data)) != again, "a stored schema survives encode and decode")
check(try base.encoded() == data, "encoding is deterministic")
check(base.compatibility(with: again) == .equal, "declaration order and version do not matter")

func verdict(_ requested: StoredSchema) -> SchemaCompatibility { base.compatibility(with: requested) }
func person(_ properties: any SchemaProperty...) -> Schema.Entity {
    let entity = Schema.Entity("Person")
    entity.storedProperties = properties
    return entity
}
let thing = Schema.Entity("Thing", properties: attribute("label", String.self))
let name = attribute("name", String.self), age = attribute("age", Int.self), nick = attribute("nick", String?.self), pets = relationship("pets", [Thing].self, to: "Thing")
check(verdict(schema(person(name, age, nick, pets), thing)) == .equal, "the same schema is equal")
check(verdict(schema(person(name, age, nick, pets, attribute("email", String?.self)), thing)) == .lightweight, "an added optional attribute is lightweight")
check(verdict(schema(person(name, age, nick, pets, attribute("rank", Int.self, defaultValue: 0)), thing)) == .lightweight, "an added attribute with a default is lightweight")
if case .incompatible = verdict(schema(person(name, age, nick, pets, attribute("rank", Int.self)), thing)) {} else { check(false, "an added required attribute with no default is incompatible") }
check(verdict(schema(person(name, age, pets), thing)) == .lightweight, "a removed optional attribute is lightweight")
check(verdict(schema(person(age, nick, pets), thing)) == .lightweight, "a removed required attribute is lightweight")
check(verdict(schema(person(name, age, nick, pets), thing, Schema.Entity("Extra"))) == .lightweight, "an added entity is lightweight")
check(verdict(schema(person(name, age, nick, pets))) == .lightweight, "a removed entity is lightweight")
check(verdict(schema(person(name, age, nick), thing)) == .lightweight, "a removed relationship is lightweight")
check(verdict(schema(person(name, attribute("years", Int.self, original: "age"), nick, pets), thing)) == .lightweight, "a rename through originalName is lightweight")
if case .incompatible = verdict(schema(person(name, attribute("years", Int.self), nick, pets), thing)) {} else { check(false, "a rename without originalName is an addition of a required attribute: incompatible") }
if case .incompatible(let why) = verdict(schema(person(name, attribute("age", String.self), nick, pets), thing)) { check(why.contains("type changed"), "a type change is incompatible") } else { check(false, "a type change is incompatible") }
if case .incompatible = verdict(schema(person(name, age, attribute("nick", String.self), pets), thing)) {} else { check(false, "optional to required with no default is incompatible") }
check(verdict(schema(person(name, age, attribute("nick", String.self, defaultValue: ""), pets), thing)) == .lightweight, "optional to required with a default is lightweight")
if case .incompatible(let why) = verdict(schema(person(name, age, attribute("nick", String?.self, options: [.unique]), pets), thing)) { check(why.contains("became unique"), "an attribute that became unique is incompatible") } else { check(false, "an attribute that became unique is incompatible") }
let constrained = person(name, age, nick, pets)
constrained.uniquenessConstraints = [["name"]]
if case .incompatible(let why) = verdict(schema(constrained, thing)) { check(why.contains("uniqueness constraint"), "a new uniqueness constraint is incompatible") } else { check(false, "a new uniqueness constraint is incompatible") }
let derived = person(name, age, nick, pets)
derived.superentityName = "Thing"
if case .incompatible(let why) = verdict(schema(derived, thing)) { check(why.contains("superentity"), "a superentity change is incompatible") } else { check(false, "a superentity change is incompatible") }
if case .incompatible = verdict(schema(person(name, age, nick, relationship("pets", [Thing].self, to: "Other")), thing)) {} else { check(false, "a destination change is incompatible") }
if case .incompatible = verdict(schema(person(name, age, nick, relationship("pets", Thing?.self, to: "Thing")), thing)) {} else { check(false, "a to-many to to-one change is incompatible") }
check(verdict(schema(person(name, age, nick, relationship("pets", [Thing].self, to: "Thing", rule: .cascade)), thing)) == .lightweight, "a delete rule change is lightweight")
check(storedTypeKey(Int?.self) == "int" && storedTypeKey(UInt.self) == "json" && storedTypeKey([Int].self) == "json" && storedTypeKey(Decimal.self) == "decimal", "type keys unwrap optionals and send wide integers and collections to json")
check(["bool": Bool.self, "int": Int64.self, "double": Float.self, "string": String.self, "date": Date.self, "data": Data.self, "uuid": UUID.self, "url": URL.self].allSatisfy { storedTypeKey($0.value) == $0.key }, "each scalar type has its key")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
