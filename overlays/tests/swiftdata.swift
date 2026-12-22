// SPDX-License-Identifier: Apache-2.0
// SwiftData: errors, identifiers, models, schema and configuration. States Darling's behaviour where overlays/SwiftData/PROBES.md is open.
// Marker: SWIFTOVL-SWIFTDATA-7D3E
import Darwin
import Foundation
@_spi(SwiftDataPrivate) import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-7D3E"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var image = Dl_info()
if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s9SwiftData15SwiftDataErrorVMa"), dladdr(symbol, &image) != 0 {
    print("LOADED: \(marker): \(String(cString: image.dli_fname))")
}

// SwiftDataError: constants are equal to themselves, distinct from each other, hash consistently.
let errors: [SwiftDataError] = [
    .includePendingChangesWithBatchSize, .unsupportedPredicate, .unsupportedKeyPath, .sortingPendingChangesWithIdentifiers,
    .unsupportedSortDescriptor, .duplicateConfiguration, .configurationFileNameTooLong,
    .configurationFileNameContainsInvalidCharacters, .configurationSchemaNotFoundInContainerSchema, .loadIssueModelContainer,
    .modelValidationFailure, .missingModelContext, .backwardMigration, .unknownSchema, .historyTokenExpired,
    .invalidTransactionFetchRequest,
]
check(Set(errors).count == errors.count, "the 16 error constants are distinct")
check(errors.allSatisfy { $0 == $0 && $0.hashValue == $0.hashValue }, "each error equals itself and hashes stably")
check(SwiftDataError.unknownSchema != SwiftDataError.backwardMigration, "different constants differ")

func thrown(_ error: any Error) -> String {
    switch error {
    case SwiftDataError.unsupportedPredicate: return "predicate"
    case SwiftDataError.unknownSchema: return "schema"
    default: return "other"
    }
}
check(thrown(SwiftDataError.unsupportedPredicate) == "predicate", "pattern ~= matches the thrown constant")
check(thrown(SwiftDataError.unknownSchema) == "schema", "pattern ~= matches a second constant")
check(thrown(CocoaError(.fileNoSuchFile)) == "other", "pattern ~= does not match another error type")

// PersistentIdentifier.
struct Wrapper: Codable { let id: PersistentIdentifier }
if #available(macOS 15, *) {
    let a = try PersistentIdentifier.identifier(for: "store-1", entityName: "Person", primaryKey: 42)
    let b = try PersistentIdentifier.identifier(for: "store-1", entityName: "Person", primaryKey: 42)
    let c = try PersistentIdentifier.identifier(for: "store-1", entityName: "Person", primaryKey: 43)
    let d = try PersistentIdentifier.identifier(for: "store-2", entityName: "Person", primaryKey: 42)
    let e = try PersistentIdentifier.identifier(for: "store-1", entityName: "Pet", primaryKey: 42)
    check(a == b && a.hashValue == b.hashValue && a.id == b.id, "same store, entity and key are equal")
    check(a != c && a != d && a != e, "a different key, store or entity differs")
    check(a.entityName == "Person" && a.storeIdentifier == "store-1", "entityName and storeIdentifier read back")
    check(a < e && a < d && !(e < a), "ordering is by entity name, then store")
    let data = try JSONEncoder().encode(Wrapper(id: a))
    let back = try JSONDecoder().decode(Wrapper.self, from: data)
    check(back.id == a && back.id.entityName == "Person", "an identifier survives a JSON round trip")
    check(Set([a, b, c, d, e]).count == 4, "a set keeps four distinct identifiers")
    let s = try PersistentIdentifier.identifier(for: "store-1", entityName: "Person", primaryKey: "42")
    check(s != a, "the string key 42 differs from the integer key 42")
}

// A model written out by hand: what the @Model macro expands to is the plugin's job, not this library's.
final class Person: PersistentModel {
    var persistentBackingData: any BackingData<Person>
    init(backingData: any BackingData<Person>) { persistentBackingData = backingData }
    convenience init(name: String) {
        self.init(backingData: Person.createBackingData())
        self.name = name
    }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "name", keypath: \Person.name, defaultValue: "", metadata: Schema.Attribute(.unique)),
            .init(name: "nickname", keypath: \Person.nickname, defaultValue: nil),
            .init(name: "pets", keypath: \Person.pets, defaultValue: nil, metadata: Schema.Relationship(deleteRule: .cascade)),
        ]
    }
    var name: String {
        get { getValue(forKey: \.name) }
        set { setValue(forKey: \.name, to: newValue) }
    }
    var nickname: String? {
        get { getValue(forKey: \.nickname) }
        set { setValue(forKey: \.nickname, to: newValue) }
    }
    var pets: [Pet] {
        get { getValue(forKey: \.pets) }
        set { setValue(forKey: \.pets, to: newValue) }
    }
}

final class Pet: PersistentModel {
    var persistentBackingData: any BackingData<Pet>
    init(backingData: any BackingData<Pet>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "owner", keypath: \Pet.owner, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var owner: Person? {
        get { getValue(forKey: \.owner) }
        set { setValue(forKey: \.owner, to: newValue) }
    }
}

// PersistentModel and its transient backing data.
let ann = Person(name: "Ann"), bob = Person(name: "Bob")
check(ann.name == "Ann" && bob.name == "Bob", "a property reads back what was set")
check(ann.nickname == nil && ann.pets.isEmpty, "an unset optional and an unset to-many read as nil and empty")
ann.nickname = "A"
check(ann.nickname == "A" && bob.nickname == nil, "properties of two models do not alias")
check(ann.persistentModelID == ann.persistentModelID && ann.id == ann.persistentModelID, "the temporary identifier is stable")
check(ann.persistentModelID != bob.persistentModelID && ann != bob, "two unsaved models have different identifiers")
check(ann.persistentModelID.storeIdentifier == nil && ann.persistentModelID.entityName == "Person", "an unsaved model has no store and its entity name")
check(Set([ann, bob, ann]).count == 2, "a set of models counts by identifier")

// Schema.Version.
let v1 = Schema.Version(1, 0, 0), v2 = Schema.Version(1, 2, 0), v3 = Schema.Version(2, 0, 0)
check(v1 < v2 && v2 < v3 && !(v3 < v1) && v1 == Schema.Version(1, 0, 0), "versions order by major, minor, patch")
check(v2.description == "1.2.0" && v1.hashValue == Schema.Version(1, 0, 0).hashValue && v1.hashValue != v3.hashValue, "version text and hash")
check((try? JSONDecoder().decode(Schema.Version.self, from: JSONEncoder().encode(v2))) == v2, "a version survives a JSON round trip")

// Schema.Attribute and its options.
let u = Schema.Attribute.Option.unique, t1 = Schema.Attribute.Option.transformable(by: "A"), t2 = Schema.Attribute.Option.transformable(by: "B")
check(u != t1 && t1 != t2 && t1 == Schema.Attribute.Option.transformable(by: "A") && Set([u, t1, t2, .unique]).count == 3, "options differ by kind and transformer")
let attribute = Schema.Attribute(name: "age", options: [.unique, t1], valueType: Int.self, defaultValue: 0)
check(attribute.isAttribute && !attribute.isRelationship && attribute.isUnique && attribute.isTransformable && !attribute.isOptional, "attribute flags")
check(Schema.Attribute(name: "n", valueType: String?.self).isOptional, "an optional value type makes an optional attribute")
let attributeBack = try JSONDecoder().decode(Schema.Attribute.self, from: JSONEncoder().encode(attribute))
check(attributeBack == attribute && attributeBack.valueType == Int.self && attributeBack.options == [.unique, t1], "an attribute survives a JSON round trip")
check(attribute != Schema.Attribute(name: "age", options: [.unique], valueType: Int.self), "attributes with different options differ")
check(attribute != Schema.Attribute(name: "age", options: [.unique, t1], valueType: Double.self), "attributes with different value types differ")
check(Set([attribute, attributeBack]).count == 1, "equal attributes hash alike")
let composite = Schema.CompositeAttribute(name: "point", valueType: CGPoint.self)
check(composite.properties.isEmpty && composite.name == "point", "a composite attribute starts without parts")

// Schema.Relationship.
let toMany = Schema.Relationship(.unique, deleteRule: .cascade, minimumModelCount: 1, maximumModelCount: 5)
toMany.name = "pets"; toMany.valueType = [Pet].self; toMany.destination = "Pet"
let toOne = Schema.Relationship()
toOne.name = "owner"; toOne.valueType = Person?.self; toOne.destination = "Person"
check(!toMany.isToOneRelationship && toOne.isToOneRelationship, "to-one and to-many follow the value type")
check(toMany.isRelationship && toMany.isUnique && !toOne.isUnique && toMany.deleteRule == .cascade && toOne.deleteRule == .nullify, "relationship flags and delete rules")
let relationshipBack = try JSONDecoder().decode(Schema.Relationship.self, from: JSONEncoder().encode(toMany))
check(relationshipBack == toMany && relationshipBack.minimumModelCount == 1 && relationshipBack.maximumModelCount == 5 && relationshipBack.valueType == [Pet].self, "a relationship survives a JSON round trip")
check(toMany != toOne && Set([toMany, toOne, relationshipBack]).count == 2, "relationships differ and hash")
check(["noAction", "nullify", "cascade", "deny"].allSatisfy { Schema.Relationship.DeleteRule(rawValue: $0)?.rawValue == $0 } && Schema.Relationship.DeleteRule(rawValue: "x") == nil, "delete rules have their raw values")

// Schema.Entity and Schema built from model types.
let schema = Schema([Person.self, Pet.self], version: v2)
let person = schema.entitiesByName["Person"]!
check(schema.entities.count == 2 && schema.version == v2 && schema.entity(for: Pet.self)?.name == "Pet", "a schema has an entity per type")
check(person.attributesByName["name"]?.isUnique == true && person.attributesByName["nickname"]?.isOptional == true, "attributes take name, options and optionality from the metadata")
check(person.relationshipsByName["pets"]?.destination == "Pet" && person.relationshipsByName["pets"]?.isToOneRelationship == false, "a to-many relationship finds its destination")
check(schema.entitiesByName["Pet"]!.relationshipsByName["owner"]?.destination == "Person" && schema.entitiesByName["Pet"]!.relationshipsByName["owner"]?.isToOneRelationship == true, "an optional to-one relationship finds its destination")
check(person.relationshipsByName["pets"]?.deleteRule == .cascade, "relationship options are kept")
let constrained = Schema.Entity("Thing", properties: Schema.Attribute(name: "a", valueType: Int.self), Schema.Unique<Person>([\Person.name]), Schema.Index<Person>([\Person.name], [\Person.nickname]))
check(constrained.uniquenessConstraints == [["name"]] && constrained.indices == [["name"], ["nickname"]] && constrained.attributes.count == 1, "unique and index properties become name lists")
let child = Schema.Entity("Child"), parent = Schema.Entity("Parent", subentities: child)
check(child.superentityName == "Parent" && child.superentity === parent && parent.subentities.contains(child), "subentities know their superentity")
let schemaBack = try JSONDecoder().decode(Schema.self, from: JSONEncoder().encode(schema))
check(schemaBack == schema && schemaBack.entitiesByName["Person"]?.relationshipsByName["pets"]?.destination == "Pet", "a schema survives a JSON round trip")
check(schema != Schema([Person.self, Pet.self], version: v3) && schema != Schema([Person.self], version: v2), "schemas with another version or entity set differ")
check(schema.hashValue == schemaBack.hashValue && schema.hashValue != Schema([Person.self], version: v2).hashValue, "equal schemas hash alike")
let file = FileManager.default.temporaryDirectory.appendingPathComponent("swiftdata-test-\(getpid()).schema")
try schema.save(to: file)
check(try Schema.load(from: file) == schema, "a schema survives save and load")
try? FileManager.default.removeItem(at: file)
check(Schema().entities.isEmpty && Schema().version == v1, "an empty schema is version 1.0.0")
enum SchemaV1: VersionedSchema {
    static var models: [any PersistentModel.Type] { [Person.self] }
    static var versionIdentifier: Schema.Version { Schema.Version(3, 1, 4) }
}
check(Schema(versionedSchema: SchemaV1.self).version == Schema.Version(3, 1, 4) && Schema(versionedSchema: SchemaV1.self).entities.count == 1, "a schema from a versioned schema takes its models and version")
Schema.purgeSchemaCaches()

// ModelConfiguration.
let memory = ModelConfiguration(isStoredInMemoryOnly: true)
check(memory.isStoredInMemoryOnly && memory.url.path == "/dev/null" && memory.name == "default", "an in-memory configuration has no file")
let onDisk = ModelConfiguration("shop", schema: schema, isStoredInMemoryOnly: false, allowsSave: false, groupContainer: .identifier("group.x"), cloudKitDatabase: .private("icloud.x"))
check(onDisk.name == "shop" && onDisk.url.lastPathComponent == "shop.store" && !onDisk.allowsSave && onDisk.id == onDisk.url, "a named configuration has its own store file")
check(onDisk.groupAppContainerIdentifier == "group.x" && onDisk.cloudKitContainerIdentifier == "icloud.x", "container identifiers come from the group and database")
check(memory.groupAppContainerIdentifier == nil && memory.cloudKitContainerIdentifier == nil, "no identifiers without a group or private database")
let explicit = ModelConfiguration(url: URL(fileURLWithPath: "/tmp/x.sqlite"))
check(explicit.url.path == "/tmp/x.sqlite" && explicit.name == "x" && !explicit.isStoredInMemoryOnly, "a configuration from a URL keeps it")
let forTypes = ModelConfiguration(for: Person.self, Pet.self, isStoredInMemoryOnly: true)
check(forTypes.schema?.entities.count == 2, "a configuration for model types has their schema")
check(memory == ModelConfiguration(isStoredInMemoryOnly: true) && memory.hashValue == ModelConfiguration(isStoredInMemoryOnly: true).hashValue, "equal configurations compare and hash alike")
check(memory != onDisk && onDisk != ModelConfiguration("shop", schema: schema, isStoredInMemoryOnly: false, allowsSave: true, groupContainer: .identifier("group.x"), cloudKitDatabase: .private("icloud.x")), "configurations differ by name or by allowsSave")
check(onDisk != ModelConfiguration("shop", schema: Schema([Person.self]), isStoredInMemoryOnly: false, allowsSave: false, groupContainer: .identifier("group.x"), cloudKitDatabase: .private("icloud.x")), "configurations differ by schema")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
