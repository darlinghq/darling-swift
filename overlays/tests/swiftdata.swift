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
if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s9SwiftData0aB5ErrorVMa"), dladdr(symbol, &image) != 0 {
    print("LOADED: \(marker): \(String(cString: image.dli_fname))")
} else {
    check(false, "the library that defines SwiftDataError is found")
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
let generic = Schema.Attribute(name: "scores", valueType: [String: Int]?.self)
check((try? JSONDecoder().decode(Schema.Attribute.self, from: JSONEncoder().encode(generic)))?.valueType == [String: Int]?.self, "an attribute of a generic type survives a JSON round trip")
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
check(constrained.uniquenessConstraints == [["name"]] && constrained.indices == [["binary", "name"], ["binary", "nickname"]] && constrained.attributes.count == 1, "unique and index properties become name lists")
let child = Schema.Entity("Child"), parent = Schema.Entity("Parent", subentities: child)
check(child.superentityName == "Parent" && child.superentity === parent && parent.subentities.contains(child), "subentities know their superentity")
let schemaBack = try JSONDecoder().decode(Schema.self, from: JSONEncoder().encode(schema))
check(schemaBack == schema && schemaBack.entitiesByName["Person"]?.relationshipsByName["pets"]?.destination == "Pet", "a schema survives a JSON round trip")
let noTypes: [any PersistentModel.Type] = []
check(schema != Schema([Person.self, Pet.self], version: v3) && schema != Schema(noTypes, version: v2), "schemas with another version or entity set differ")
check(Schema([Person.self], version: v2) == schema, "a type reached through a relationship is part of the schema")
check(schema.hashValue == schemaBack.hashValue && schema.hashValue != Schema(noTypes, version: v2).hashValue, "equal schemas hash alike")
let file = FileManager.default.temporaryDirectory.appendingPathComponent("swiftdata-test-\(getpid()).schema")
try schema.save(to: file)
check(try Schema.load(from: file) == schema, "a schema survives save and load")
try? FileManager.default.removeItem(at: file)
check(Schema().entities.isEmpty && Schema().version == v1, "an empty schema is version 1.0.0")
enum SchemaV1: VersionedSchema {
    static var models: [any PersistentModel.Type] { [Person.self] }
    static var versionIdentifier: Schema.Version { Schema.Version(3, 1, 4) }
}
check(Schema(versionedSchema: SchemaV1.self).version == Schema.Version(3, 1, 4) && Schema(versionedSchema: SchemaV1.self).entities.count == 2, "a schema from a versioned schema takes its models and version")
Schema.purgeSchemaCaches()

// ModelConfiguration.
let memory = ModelConfiguration(isStoredInMemoryOnly: true)
check(memory.isStoredInMemoryOnly && memory.url.path == "/dev/null" && memory.name == "default", "an in-memory configuration has no file")
let onDisk = ModelConfiguration("shop", schema: schema, isStoredInMemoryOnly: false, allowsSave: false, groupContainer: .identifier("group.x"), cloudKitDatabase: .private("icloud.x"))
check(onDisk.name == "shop" && onDisk.url.lastPathComponent == "shop.store" && !onDisk.allowsSave && onDisk.id == onDisk.url, "a named configuration has its own store file")
check(onDisk.groupAppContainerIdentifier == "group.x" && onDisk.cloudKitContainerIdentifier == "icloud.x", "container identifiers come from the group and database")
check(memory.groupAppContainerIdentifier == nil && memory.cloudKitContainerIdentifier == nil, "no identifiers without a group or private database")
let explicit = ModelConfiguration(url: URL(fileURLWithPath: "/tmp/x.sqlite"))
check(explicit.url.path == "/tmp/x.sqlite" && explicit.name == "default" && !explicit.isStoredInMemoryOnly, "a configuration from a URL keeps it")
let forTypes = ModelConfiguration(for: Person.self, Pet.self, isStoredInMemoryOnly: true)
check(forTypes.schema?.entities.count == 2, "a configuration for model types has their schema")
check(memory == ModelConfiguration(isStoredInMemoryOnly: true) && memory.hashValue == ModelConfiguration(isStoredInMemoryOnly: true).hashValue, "equal configurations compare and hash alike")
check(memory != onDisk && onDisk != ModelConfiguration("shop", schema: schema, isStoredInMemoryOnly: false, allowsSave: true, groupContainer: .identifier("group.x"), cloudKitDatabase: .private("icloud.x")), "configurations differ by name or by allowsSave")
check(onDisk != ModelConfiguration("shop", schema: Schema([Person.self]), isStoredInMemoryOnly: false, allowsSave: false, groupContainer: .identifier("group.x"), cloudKitDatabase: .private("icloud.x")), "configurations differ by schema")

// Models with unannotated relationships, constraints in the metadata and a shared metadata object.
final class Item: PersistentModel {
    var persistentBackingData: any BackingData<Item>
    init(backingData: any BackingData<Item>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [] }
}

final class Shop: PersistentModel {
    var persistentBackingData: any BackingData<Shop>
    init(backingData: any BackingData<Shop>) { persistentBackingData = backingData }
    static let titleAttribute = Schema.Attribute(.unique, originalName: "oldTitle")
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "title", keypath: \Shop.title, defaultValue: "untitled", metadata: titleAttribute),
            .init(name: "items", keypath: \Shop.items),
            .init(name: "owner", keypath: \Shop.owner),
            .init(name: "maybeItems", keypath: \Shop.maybeItems),
            .init(name: "size", keypath: \Shop.size, defaultValue: 3),
            .init(name: "uniqueTitle", keypath: \Shop.title, metadata: Schema.Unique<Shop>([\Shop.title], [\Shop.size])),
            .init(name: "titleIndex", keypath: \Shop.title, metadata: Schema.Index<Shop>([\Shop.title])),
        ]
    }
    var title: String { get { getValue(forKey: \.title) } set { setValue(forKey: \.title, to: newValue) } }
    var items: [Item] { get { getValue(forKey: \.items) } set { setValue(forKey: \.items, to: newValue) } }
    var owner: Person? { get { getValue(forKey: \.owner) } set { setValue(forKey: \.owner, to: newValue) } }
    var maybeItems: [Item]? { get { getValue(forKey: \.maybeItems) } set { setValue(forKey: \.maybeItems, to: newValue) } }
    var size: Int { get { getValue(forKey: \.size) } set { setValue(forKey: \.size, to: newValue) } }
}

let shop = Shop(backingData: Shop.createBackingData())
check(shop.title == "untitled" && shop.size == 3 && shop.items.isEmpty && shop.owner == nil, "an unset property reads as the metadata default")
shop.size = 9
check(shop.size == 9 && Shop(backingData: Shop.createBackingData()).size == 3, "a set value is kept per model")

let shopSchema = Schema([Shop.self, Item.self, Person.self])
let shopEntity = shopSchema.entitiesByName["Shop"]!
check(shopEntity.relationshipsByName["items"]?.destination == "Item" && shopEntity.relationshipsByName["items"]?.isToOneRelationship == false, "an unannotated [Item] is a to-many relationship")
check(shopEntity.relationshipsByName["owner"]?.destination == "Person" && shopEntity.relationshipsByName["owner"]?.isToOneRelationship == true, "an unannotated Person? is a to-one relationship")
check(shopEntity.relationshipsByName["maybeItems"]?.destination == "Item" && shopEntity.relationshipsByName["maybeItems"]?.isToOneRelationship == false, "an unannotated [Item]? is a to-many relationship")
check(shopEntity.attributesByName["size"]?.defaultValue as? Int == 3 && shopEntity.attributesByName["size"]?.isOptional == false, "an unannotated Int is an attribute with its default")
check(shopEntity.attributesByName["title"]?.originalName == "oldTitle" && shopEntity.attributesByName["title"]?.defaultValue as? String == "untitled", "originalName and defaultValue come from the metadata")
check(shopEntity.uniquenessConstraints == [["title"], ["size"]] && shopEntity.indices == [["binary", "title"]], "constraints in the metadata become name lists")
check(shopEntity.storedProperties.count == 5, "constraints are not stored properties")
check(Shop.titleAttribute.name == "" && Shop.titleAttribute.valueType == Any.self && Shop.titleAttribute.defaultValue == nil, "building a schema leaves the model's metadata alone")

// A schema's entities are its own: editing one does not reach another schema built from the same type.
let first = Schema([Person.self]), second = Schema([Person.self])
first.entitiesByName["Person"]!.attributesByName["name"]!.hashModifier = "edited"
check(second.entitiesByName["Person"]!.attributesByName["name"]!.hashModifier == nil, "schemas built from one type do not share attributes")
Schema.purgeSchemaCaches()
check(Schema([Person.self]) == second && Schema([Person.self]).entitiesByName["Person"]!.attributesByName["name"]!.hashModifier == nil, "a schema built after purgeSchemaCaches equals the cached one")

// Subentities hash after the parent link is set.
let kids = (0..<5).map { Schema.Entity("Kid\($0)") }
let family = Schema.Entity("Family", subentities: kids[0], kids[1], kids[2], kids[3], kids[4])
check(kids.allSatisfy { family.subentities.contains($0) && $0.superentityName == "Family" }, "every subentity is found in its parent's set")

// Index, Unique and CompositeAttribute round trips.
let index = Schema.Index<Shop>(.binary([\Shop.title, \Shop.size]), .rtree([\Shop.size]))
let indexBack = try JSONDecoder().decode(Schema.Index<Shop>.self, from: JSONEncoder().encode(index))
check(indexBack == index && indexBack.indices.count == 2, "an index survives a JSON round trip")
check(index != Schema.Index<Shop>(.binary([\Shop.title, \Shop.size]), .binary([\Shop.size])), "an rtree index differs from a binary one")
let unique = Schema.Unique<Shop>([\Shop.title], [\Shop.size, \Shop.title])
let uniqueBack = try JSONDecoder().decode(Schema.Unique<Shop>.self, from: JSONEncoder().encode(unique))
check(uniqueBack == unique && uniqueBack.constraints.count == 2 && uniqueBack.constraints[1].count == 2, "a uniqueness constraint survives a JSON round trip")
check(unique != Schema.Unique<Shop>([\Shop.title]), "uniqueness constraints with other key paths differ")
// probe: P67
index.name = "changed"; index.originalName = "changed"; index.valueType = Int.self
unique.name = "changed"; unique.originalName = "changed"; unique.valueType = Int.self
check(index.name == "Schema.Index" && index.originalName == "Schema.Index" && index.valueType == [Schema.Index<Shop>.Types<Shop>].self, "the names and value type of an index are fixed")
check(unique.name == "Schema.Unique" && unique.originalName == "Schema.Unique" && unique.valueType == [[PartialKeyPath<Shop>]].self, "the names and value type of a uniqueness constraint are fixed")
let titleIndex = Schema.Index<Shop>([\Shop.title]).debugDescription
check(titleIndex.hasPrefix("Index([SwiftData.Schema.Index<") && titleIndex.hasSuffix(".binary([\\Shop.title])])"), "an index describes its kind and key paths: \(titleIndex)")
check(Schema.Unique<Shop>([\Shop.title]).debugDescription == "Unique([[\\Shop.title]])", "a uniqueness constraint describes its key paths")
let part1 = Schema.Attribute(name: "x", valueType: Double.self), part2 = Schema.Attribute(name: "y", valueType: Double.self)
let point = Schema.CompositeAttribute(name: "point", valueType: CGPoint.self)
point.properties = [part1, part2]
let pointBack = try JSONDecoder().decode(Schema.CompositeAttribute.self, from: JSONEncoder().encode(point))
check(pointBack.properties == [part1, part2] && pointBack.name == "point", "a composite attribute keeps its parts through a JSON round trip")
let bare = Schema.CompositeAttribute(name: "point", valueType: CGPoint.self)
check(pointBack != bare && !(pointBack == bare), "composite attributes with other parts differ")
check(Set([point, pointBack, bare]).count == 2 && [point: 1][bare] == nil && [point: 1][pointBack] == 1, "a set and a dictionary tell composite parts apart")
check(bare != Schema.Attribute(name: "point", valueType: CGPoint.self), "a composite attribute differs from a plain one")

let outer = Schema.CompositeAttribute(name: "outer", valueType: CGPoint.self)
outer.properties = [point]
let composed = Schema(Schema.Entity("Shape", properties: outer))
let composedBack = try JSONDecoder().decode(Schema.self, from: JSONEncoder().encode(composed))
check(composedBack == composed, "a schema with nested composite attributes survives a JSON round trip")
let composedFile = FileManager.default.temporaryDirectory.appendingPathComponent("swiftdata-test-\(getpid()).composite")
try composed.save(to: composedFile)
check(try Schema.load(from: composedFile) == composed, "a schema with composite attributes survives save and load")
try? FileManager.default.removeItem(at: composedFile)
let outerBack = try JSONDecoder().decode(Schema.CompositeAttribute.self, from: JSONEncoder().encode(outer))
check(outerBack == outer && outerBack.properties.first is Schema.CompositeAttribute, "a nested composite attribute stays composite")

// An identifier without a store encodes and decodes.
let loose = ann.persistentModelID
let looseBack = try JSONDecoder().decode(Wrapper.self, from: JSONEncoder().encode(Wrapper(id: loose)))
check(looseBack.id == loose && looseBack.id.storeIdentifier == nil, "an identifier with no store survives a JSON round trip")
let withStore = try PersistentIdentifier.identifier(for: "s", entityName: "Person", primaryKey: "k")
check(withStore != loose && loose < withStore && !(withStore < loose), "an identifier with no store orders before one with a store")

// The default store path.
let defaultConfig = ModelConfiguration("shop2")
check(defaultConfig.url.path.hasSuffix("/shop2.store") && defaultConfig.url.deletingLastPathComponent().lastPathComponent == "Application Support", "the default store is Application Support/<name>.store")
let grouped = ModelConfiguration("shop3", groupContainer: .identifier("group.test"))
check(grouped.url.path.hasSuffix("/Group Containers/group.test/Library/Application Support/shop3.store"), "a group container store lives in the group's container")
check(ModelConfiguration(isStoredInMemoryOnly: false).url.lastPathComponent == "default.store", "the default configuration is default.store")

// A parent and its subentities are freed together.
weak var weakParent: Schema.Entity?
weak var weakChild: Schema.Entity?
do {
    let child = Schema.Entity("FreedChild")
    let parent = Schema.Entity("FreedParent", subentities: child)
    weakParent = parent
    weakChild = child
    check(child.superentity === parent, "the superentity is alive while its parent is")
}
check(weakParent == nil && weakChild == nil, "an entity and its subentity are freed with no cycle")

// Value types that are not models stay attributes.
struct Payload: Codable, Hashable { var x = 0 }
final class NotAModel { var x = 0 }
final class Misc: PersistentModel {
    var persistentBackingData: any BackingData<Misc>
    init(backingData: any BackingData<Misc>) { persistentBackingData = backingData }
    var payload = Payload()
    var payloads: [Payload] = []
    var things: [NotAModel] = []
    var optionalThings: [NotAModel]? = nil
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "payload", keypath: \Misc.payload),
            .init(name: "payloads", keypath: \Misc.payloads),
            .init(name: "things", keypath: \Misc.things),
            .init(name: "optionalThings", keypath: \Misc.optionalThings),
        ]
    }
}
let misc = Schema([Misc.self]).entitiesByName["Misc"]!
check(misc.relationships.isEmpty && misc.attributes.count == 4, "a Codable struct, [Struct] and [NonModel] stay attributes")
check(misc.attributesByName["optionalThings"]?.isOptional == true && misc.attributesByName["payloads"]?.valueType == [Payload].self, "their value types and optionality are kept")

// FetchDescriptor.
let plain = FetchDescriptor<Person>()
check(plain.predicate == nil && plain.sortBy.isEmpty && plain.fetchLimit == nil && plain.fetchOffset == nil, "a default descriptor fetches everything")
check(plain.includePendingChanges && plain.propertiesToFetch.isEmpty && plain.relationshipKeyPathsForPrefetching.isEmpty, "the other defaults")
check(!plain.returnModelsAsFutures && plain.triggerObservationChanges, "the SPI defaults")
// What #Predicate expands to, written out: its expansion names FoundationEssentials, which Darling's Foundation does not provide.
func nameIs(_ text: String) -> Predicate<Person> {
    Predicate<Person> { person in
        PredicateExpressions.build_Equal(lhs: PredicateExpressions.build_KeyPath(root: person, keyPath: \.name), rhs: PredicateExpressions.build_Arg(text))
    }
}
let named = nameIs("Ann")
var described = FetchDescriptor<Person>(predicate: named, sortBy: [SortDescriptor(\.name, order: .reverse)])
check(described.predicate != nil && ((try? described.predicate!.evaluate(ann)) == true) && ((try? described.predicate!.evaluate(bob)) == false), "the predicate is kept and evaluates")
check(described.sortBy.count == 1 && described.sortBy[0].order == .reverse, "the sort descriptors are kept")
described.fetchLimit = 5; described.fetchOffset = 2; described.includePendingChanges = false
described.propertiesToFetch = [\Person.name]; described.relationshipKeyPathsForPrefetching = [\Person.pets]
check(described.fetchLimit == 5 && described.fetchOffset == 2 && !described.includePendingChanges, "the window and flag are mutable")
check(described.propertiesToFetch == [\Person.name] && described.relationshipKeyPathsForPrefetching == [\Person.pets], "the key path lists are mutable")
check(FetchDescriptor<Person>() == FetchDescriptor<Person>() && FetchDescriptor<Person>(predicate: named) == FetchDescriptor<Person>(predicate: named), "equal descriptors compare equal")
var other = described
check(other == described, "a copy equals its original")
other.fetchLimit = 6
check(other != described, "a different limit differs")
other = described; other.sortBy = []
check(other != described, "different sort descriptors differ")
other = described; other.predicate = nameIs("Bob")
check(other != described, "a different predicate differs")
other = described; other.includePendingChanges = true
check(other != described, "a different pending flag differs")
other = described; other.propertiesToFetch = []
check(other != described, "different properties to fetch differ")

// SchemaMigrationPlan and MigrationStage: the closures take a ModelContext.
enum SchemaV2: VersionedSchema {
    static var models: [any PersistentModel.Type] { [Person.self, Pet.self] }
    static var versionIdentifier: Schema.Version { Schema.Version(4, 0, 0) }
}
enum Plan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self),
            .custom(fromVersion: SchemaV2.self, toVersion: SchemaV1.self,
                    willMigrate: { (context: ModelContext) in _ = context == context },
                    didMigrate: nil),
        ]
    }
}
check(Plan.schemas.count == 2 && Plan.stages.count == 2, "a migration plan lists schemas and stages")
if case .lightweight(let from, let to) = Plan.stages[0] {
    check(from == SchemaV1.self && to == SchemaV2.self && to.versionIdentifier > from.versionIdentifier, "a lightweight stage keeps its versions")
} else {
    check(false, "the first stage is lightweight")
}
if case .custom(let from, let to, let will, let did) = Plan.stages[1] {
    check(from == SchemaV2.self && to == SchemaV1.self && will != nil && did == nil, "a custom stage keeps its versions and closures")
} else {
    check(false, "the second stage is custom")
}

// Options as macOS codes them, with descriptions of our own. // probe: P11, P12
func sortedJSON<T: Encodable>(_ value: T) -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    return (try? encoder.encode(value)).map { String(decoding: $0, as: UTF8.self) } ?? ""
}
let measured: [(Schema.Attribute.Option, String?, String)] = [
    (.unique, "_isUnique", "unique"), (.externalStorage, "_storeExternally", "externalStorage"),
    (.allowsCloudEncryption, "_allowsCloudEncryption", "allowsCloudEncryption"),
    (.preserveValueOnDeletion, "_tombstone", "preserveValueOnDeletion"), (.spotlight, "_spotlight", "spotlight"),
    (.ephemeral, nil, "ephemeral"), (.transformable(by: "ProbeUpper"), "_isTransformable", "transformable(by: ProbeUpper)"),
]
for (option, key, text) in measured {
    let flags = ["_allowsCloudEncryption", "_isTransformable", "_isUnique", "_spotlight", "_storeExternally", "_tombstone"].map { "\"\($0)\":\($0 == key)" }
    let name = key == "_isTransformable" ? "\"ProbeUpper\"" : "null"
    let json = "{" + flags.joined(separator: ",") + ",\"_tranformableName\":" + name + "}"
    let back = try? JSONDecoder().decode(Schema.Attribute.Option.self, from: Data(json.utf8))
    check(sortedJSON(option) == json && option.debugDescription == text, "option \(text) is coded as on macOS and describes itself: \(sortedJSON(option))")
    check(back == option && back?.hashValue == option.hashValue && back.map { sortedJSON($0) } == json, "option \(text) survives a JSON round trip")
}
let relationshipJSON = "{\"_isUnique\":true}"
let relationshipOption = try? JSONDecoder().decode(Schema.Relationship.Option.self, from: Data(relationshipJSON.utf8))
check(sortedJSON(Schema.Relationship.Option.unique) == relationshipJSON && relationshipOption == .unique && Schema.Relationship.Option.unique.debugDescription == "unique", "the relationship option is coded as on macOS and describes itself")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
