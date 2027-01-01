// SPDX-License-Identifier: Apache-2.0
// SwiftData: ModelContext's identity map, insert, delete, lookup, pending changes, rollback, reset and editing state. Rows
// are written through the internal request initializers, so this uses the -enable-testing build. Marker: SWIFTOVL-SWIFTDATA-C13A
import Darwin
import Foundation
@_spi(SwiftDataPrivate) @testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-C13A"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// A wait that never ends must fail the run rather than hang it.
signal(SIGALRM) { _ in
    puts("FAIL: the test never ended")
    _exit(1)
}
alarm(50)

final class Owner: PersistentModel {
    var persistentBackingData: any BackingData<Owner>
    init(backingData: any BackingData<Owner>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "name", keypath: \Owner.name, defaultValue: ""),
         .init(name: "nick", keypath: \Owner.nick, defaultValue: nil),
         .init(name: "pets", keypath: \Owner.pets, defaultValue: [Pet](), metadata: Schema.Relationship())]
    }
    var nameSets = 0, nickSets = 0, petsSets = 0
    var name: String { get { getValue(forKey: \.name) } set { nameSets += 1; setValue(forKey: \.name, to: newValue) } }
    var nick: String? { get { getValue(forKey: \.nick) } set { nickSets += 1; setValue(forKey: \.nick, to: newValue) } }
    var pets: [Pet] { get { getValue(forKey: \.pets) } set { petsSets += 1; setValue(forKey: \.pets, to: newValue) } }
    convenience init(_ name: String) {
        self.init(backingData: Owner.createBackingData())
        self.name = name
    }
}
final class Pet: PersistentModel {
    var persistentBackingData: any BackingData<Pet>
    init(backingData: any BackingData<Pet>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "name", keypath: \Pet.name, defaultValue: ""),
         .init(name: "owner", keypath: \Pet.owner, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var ownerSets = 0
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var owner: Owner? { get { getValue(forKey: \.owner) } set { ownerSets += 1; setValue(forKey: \.owner, to: newValue) } }
    convenience init(_ name: String) {
        self.init(backingData: Pet.createBackingData())
        self.name = name
    }
}
final class Stranger: PersistentModel {
    var persistentBackingData: any BackingData<Stranger>
    init(backingData: any BackingData<Stranger>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [.init(name: "name", keypath: \Stranger.name, defaultValue: "")] }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
}

/// What the custom stores were asked, with the store and the editing state of each call.
var calls: [(what: String, store: String, state: UUID, author: String?)] = []
struct CustomConfiguration: DataStoreConfiguration {
    typealias Store = CustomStore
    var name: String
    var schema: Schema?
    var identifier = "custom-store"
    var failing = false
}
final class CustomStore: DataStore {
    typealias Configuration = CustomConfiguration
    typealias Snapshot = DefaultSnapshot
    let configuration: CustomConfiguration
    var identifier: String { configuration.identifier }
    var schema: Schema { configuration.schema! }
    var rows: [PersistentIdentifier: DefaultSnapshot] = [:]
    required init(_ configuration: CustomConfiguration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws { self.configuration = configuration }
    func fetch<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, DefaultSnapshot> {
        DataStoreFetchResult(descriptor: request.descriptor, fetchedSnapshots: [])
    }
    func save(_ request: DataStoreSaveChangesRequest<DefaultSnapshot>) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
        DataStoreSaveChangesResult(for: identifier)
    }
    func initializeState(for state: EditingState) { calls.append(("initialize", identifier, state.id, state.author)) }
    func invalidateState(for state: EditingState) { calls.append(("invalidate", identifier, state.id, state.author)) }
    func cachedSnapshots(for identifiers: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier: DefaultSnapshot] {
        calls.append(("cached", identifier, editingState.id, editingState.author))
        if configuration.failing { throw CocoaError(.fileReadUnknown) }
        var found: [PersistentIdentifier: DefaultSnapshot] = [:]
        for identifier in identifiers { found[identifier] = rows[identifier] }
        return found
    }
}
/// A store with a snapshot type of its own, which a context cannot read.
struct OtherSnapshot: DataStoreSnapshot {
    let persistentIdentifier: PersistentIdentifier
    init(_ identifier: PersistentIdentifier) { persistentIdentifier = identifier }
    init(from backingData: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData]) {
        persistentIdentifier = backingData.persistentModelID!
    }
    func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]?) -> OtherSnapshot { self }
}
struct OtherConfiguration: DataStoreConfiguration {
    typealias Store = OtherStore
    var name: String
    var schema: Schema?
}
final class OtherStore: DataStore {
    typealias Configuration = OtherConfiguration
    typealias Snapshot = OtherSnapshot
    let configuration: OtherConfiguration
    let identifier = "other-store"
    var schema: Schema { configuration.schema! }
    required init(_ configuration: OtherConfiguration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws { self.configuration = configuration }
    func fetch<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, OtherSnapshot> {
        DataStoreFetchResult(descriptor: request.descriptor, fetchedSnapshots: [])
    }
    func save(_ request: DataStoreSaveChangesRequest<OtherSnapshot>) throws -> DataStoreSaveChangesResult<OtherSnapshot> {
        DataStoreSaveChangesResult(for: identifier)
    }
    func cachedSnapshots(for identifiers: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier: OtherSnapshot] {
        Dictionary(uniqueKeysWithValues: identifiers.map { ($0, OtherSnapshot($0)) })
    }
}
func key(_ store: String, _ entity: String) throws -> PersistentIdentifier {
    try PersistentIdentifier.identifier(for: store, entityName: entity, primaryKey: Int64(1))
}

func memory() throws -> ModelContainer {
    try ModelContainer(for: Owner.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
}
/// A container whose store holds one owner and its pet.
func seeded(nick: String? = "A") throws -> (container: ModelContainer, owner: PersistentIdentifier, pet: PersistentIdentifier) {
    let container = try memory()
    let store = container.datastoresByIdentifier.values.first as! DefaultStore
    let owner = PersistentIdentifier.temporary(entityName: "Owner"), pet = PersistentIdentifier.temporary(entityName: "Pet")
    let rows = [DefaultSnapshot(persistentIdentifier: owner, values: ["name": .string("Ada"), "nick": nick.map { StoredValue.string($0) } ?? .null, "pets": .refs([pet])]),
                DefaultSnapshot(persistentIdentifier: pet, values: ["name": .string("Rex"), "owner": .ref(owner)])]
    let saved = try store.save(DataStoreSaveChangesRequest(inserted: rows, updated: [], deleted: [], editingState: EditingState()))
    return (container, saved.remappedIdentifiers[owner]!, saved.remappedIdentifiers[pet]!)
}

func same(_ models: [any PersistentModel], _ expected: [any PersistentModel]) -> Bool {
    Set(models.map { ObjectIdentifier($0) }) == Set(expected.map { ObjectIdentifier($0) }) && models.count == expected.count
}
func pending(_ context: ModelContext, inserted: [any PersistentModel] = [], changed: [any PersistentModel] = [], deleted: [any PersistentModel] = []) -> Bool {
    same(context.insertedModelsArray, inserted) && same(context.changedModelsArray, changed) && same(context.deletedModelsArray, deleted)
        && context.hasChanges == !(inserted.isEmpty && changed.isEmpty && deleted.isEmpty)
}
func host(_ model: some PersistentModel) -> AnyObject? { (model.persistentBackingData as? any HostedBackingData)?.host }

// Cases that must trap, each run in a process of its own.
let traps = [
    "foreign-insert": "of another context cannot be inserted",
    "foreign-relationship": "of another context cannot be inserted",
    "foreign-delete": "of another context cannot be deleted",
    "outside-schema": "is not in the schema",
    "saved-again": "cannot be inserted: it was read",
    "missing-read": "has the identifier this model was made for",
    "missing-insert": "cannot be inserted: it was read",
    "foreign-undelete": "of another context cannot be inserted",
    "throwing-store": "the store failed to give",
    "other-snapshot": "a context cannot read a",
    "unknown-entity": "no model type is known",
    "stored-unknown-entity": "no model type is known for a stored",
]
func trap(_ name: String) throws {
    let container = try memory()
    let context = ModelContext(container), other = ModelContext(container)
    let owner = Owner("Ada")
    switch name {
    case "foreign-insert":
        context.insert(owner)
        other.insert(owner)
    case "foreign-relationship":
        context.insert(owner)
        let pet = Pet("Rex")
        other.insert(pet)
        pet.owner = owner
    case "foreign-delete":
        context.insert(owner)
        other.delete(owner)
    case "outside-schema":
        context.insert(Stranger(backingData: Stranger.createBackingData()))
    case "saved-again":
        let rows = try seeded()
        let reading = ModelContext(rows.container)
        let saved = reading.model(for: rows.owner) as! Owner
        reading.reset()
        reading.insert(saved)
    case "missing-read":
        print((context.model(for: owner.persistentModelID) as! Owner).name)
    case "missing-insert":
        context.insert(context.model(for: owner.persistentModelID) as! Owner)
    case "foreign-undelete":
        let rows = try seeded()
        let first = ModelContext(rows.container), second = ModelContext(rows.container)
        first.delete(first.model(for: rows.owner) as! Owner)
        first.insert(second.model(for: rows.owner) as! Owner)
    case "throwing-store", "stored-unknown-entity":
        let custom = try ModelContainer(for: Schema([Owner.self]), configurations: [CustomConfiguration(name: "c", failing: name == "throwing-store")])
        let identifier = try key("custom-store", "Nothing")
        (custom.datastoresByIdentifier["custom-store"] as! CustomStore).rows[identifier] = DefaultSnapshot(persistentIdentifier: identifier, values: [:])
        _ = ModelContext(custom).model(for: identifier)
    case "other-snapshot":
        let custom = try ModelContainer(for: Schema([Owner.self]), configurations: [OtherConfiguration(name: "o")])
        _ = ModelContext(custom).model(for: try key("other-store", "Owner"))
    case "unknown-entity":
        _ = context.model(for: try key("elsewhere", "Nothing"))
    default:
        break
    }
}
if CommandLine.arguments.count == 2 {
    try trap(CommandLine.arguments[1])
    exit(0)
}

func trapping() throws {
    for (name, message) in traps.sorted(by: { $0.key < $1.key }) {
        let child = Process(), errors = Pipe()
        child.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
        child.arguments = [name]
        child.standardError = errors
        try child.run()
        let said = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        child.waitUntilExit()
        check(child.terminationReason == .uncaughtSignal && said.contains(message), "\(name) traps")
    }
}

func editing() throws {
    let container = try memory()
    let context = ModelContext(container), other = ModelContext(container)
    check(pending(context), "a new context has no changes")
    let identifier = context.editingState.id
    check(context.editingState.id == identifier && other.editingState.id != identifier, "each context keeps its own editing state")
    check(context.author == nil && context.editingState.author == nil, "with no author")
    context.author = "ada"
    check(context.editingState.author == "ada" && context.author == "ada" && context.editingState.id == identifier, "the author is in the editing state")
    let given = EditingState(author: "bob")
    context.editingState = given
    check(context.editingState.id == given.id && context.author == "bob", "an editing state can be set")
}

func inserting() throws {
    let context = ModelContext(try memory())
    let owner = Owner("Ada")
    let identifier = owner.persistentModelID
    context.insert(owner)
    check(pending(context, inserted: [owner]) && host(owner) === context, "an inserted model is pending and held")
    check(owner.persistentModelID == identifier && identifier.storeIdentifier == nil, "it keeps its temporary identifier")
    let registered: Owner? = context.registeredModel(for: identifier)
    check(registered === owner && context.model(for: identifier) as? Owner === owner, "and is found by it, as the same instance")
    check((context.registeredModel(for: identifier) as Pet?) == nil, "but not as another type")
    context.insert(owner)
    check(pending(context, inserted: [owner]), "inserting it twice changes nothing")
    owner.name = "Grace"
    check(pending(context, inserted: [owner]), "an edit of an inserted model is not a change of a saved one")

    let pet = Pet("Rex")
    owner.pets = [pet]
    check(pending(context, inserted: [owner, pet]), "a model assigned to a to-many of a held one is inserted")
    let second = Owner("Bob")
    pet.owner = second
    check(pending(context, inserted: [owner, pet, second]), "and one assigned to a to-one")

    let graph = ModelContext(try memory())
    let root = Owner("root"), child = Pet("child"), far = Owner("far"), last = Pet("last")
    root.pets = [child]
    child.owner = far
    far.pets = [last]
    last.owner = root
    let weakly = Owner("unrelated")
    graph.insert(root)
    check(pending(graph, inserted: [root, child, far, last]) && host(weakly) == nil, "insert takes the whole graph, cycles included")

    weak var held: Owner?
    autoreleasepool {
        let owner = Owner("kept")
        held = owner
        context.insert(owner)
    }
    check(held != nil, "a pending insert is kept")
}

func deletingInserted() throws {
    let container = try memory()
    let context = ModelContext(container)
    let owner = Owner("Ada"), pet = Pet("Rex")
    owner.pets = [pet]
    context.insert(owner)
    context.delete(pet)
    check(pending(context, inserted: [owner]) && host(pet) == nil, "deleting an unsaved insert drops it")
    check((context.registeredModel(for: pet.persistentModelID) as Pet?) == nil, "and it is no longer registered")
    owner.name = "Grace"
    check(pending(context, inserted: [owner]), "a later edit of another property does not insert it again")
    let other = Pet("Tom")
    owner.pets.append(other)
    check(pending(context, inserted: [owner, other]) && host(pet) == nil, "appending to the list it is still in does not either")
    owner.pets = [other]
    owner.pets = [other, pet]
    check(pending(context, inserted: [owner, other, pet]), "taking it out and assigning it again inserts it")
    context.delete(pet)
    context.delete(other)
    owner.pets = []
    let second = Owner("Bob")
    let toy = Pet("toy")
    toy.owner = second
    context.insert(toy)
    context.delete(second)
    toy.owner = second
    check(pending(context, inserted: [owner, toy]), "nor does assigning it to a to-one that still holds it")
    context.delete(toy)
    context.delete(pet)
    check(pending(context, inserted: [owner]), "deleting a model no context holds does nothing")
    context.insert(pet)
    check(pending(context, inserted: [owner, pet]), "it can be inserted again")
    context.delete(owner)
    check(pending(context, inserted: [pet]), "the models inserted with another stay when it is dropped")

    let orphan = Owner("orphan")
    autoreleasepool { ModelContext(container).insert(orphan) }
    check(host(orphan) == nil, "a released context holds nothing")
    context.insert(orphan)
    check(pending(context, inserted: [pet, orphan]), "its unsaved model can be inserted elsewhere")
}

func looking() throws {
    let rows = try seeded()
    let context = ModelContext(rows.container)
    check((context.registeredModel(for: rows.owner) as Owner?) == nil, "nothing is registered before it is asked for")
    let owner = context.model(for: rows.owner) as! Owner
    check(owner.name == "Ada" && owner.nick == "A" && owner.persistentModelID == rows.owner, "model(for:) reads the stored row")
    check(context.model(for: rows.owner) as? Owner === owner && (context.registeredModel(for: rows.owner) as Owner?) === owner, "and gives one instance")
    let pet = owner.pets[0]
    check(pet.name == "Rex" && context.model(for: rows.pet) as? Pet === pet && pet.owner === owner, "relationships lead to the same instances")
    context.insert(owner)
    check(pending(context), "reading changes nothing, nor does inserting a saved model")
    check(ModelContext(rows.container).model(for: rows.owner) as? Owner !== owner, "another context has its own instance")

    let unknown = try PersistentIdentifier.identifier(for: rows.owner.storeIdentifier!, entityName: "Owner", primaryKey: Int64(999))
    check(context.model(for: unknown).persistentModelID == unknown, "an unknown identifier still gives a model")
    check((context.registeredModel(for: unknown) as Owner?) == nil, "which is not registered")

    weak var released: Owner?
    let fresh = ModelContext(rows.container)
    autoreleasepool {
        let owner = fresh.model(for: rows.owner) as! Owner
        released = owner
        check(owner.pets.count == 1 && owner.pets[0].owner != nil, "a clean model reads its relationships")
    }
    check(released == nil, "a clean model is released")
    check((fresh.registeredModel(for: rows.owner) as Owner?) == nil && (fresh.model(for: rows.owner) as! Owner).name == "Ada", "and read again when asked for")
}

func changing() throws {
    let rows = try seeded()
    let context = ModelContext(rows.container)
    weak var held: Owner?
    autoreleasepool {
        let owner = context.model(for: rows.owner) as! Owner
        held = owner
        owner.name = "Grace"
        check(pending(context, changed: [owner]), "an edit of a saved model is a change")
    }
    check(held != nil, "a changed model is kept")

    let pet = context.model(for: rows.pet) as! Pet
    let owner = held!
    context.delete(owner)
    context.delete(owner)
    check(pending(context, deleted: [owner]), "a deleted model is no longer a changed one")
    check((context.registeredModel(for: rows.owner) as Owner?) === owner, "it stays registered until the save")
    owner.nick = "B"
    check(pending(context, deleted: [owner]), "editing it does not make it changed")
    context.insert(owner)
    check(pending(context, changed: [owner]) && owner.nick == "B", "inserting it undoes the delete and keeps the edits")
    context.delete(pet)
    context.insert(pet)
    check(pending(context, changed: [owner]), "a model without edits comes back clean")

    context.delete(pet)
    let keeper = Owner("keeper")
    context.insert(keeper)
    keeper.pets = [pet]
    check(pending(context, inserted: [keeper], changed: [owner], deleted: [pet]), "assigning a deleted model does not undo the delete")
}

/// Relationships to pets, which have none back, so changing one touches no other model.
final class Sitter: PersistentModel {
    var persistentBackingData: any BackingData<Sitter>
    init(backingData: any BackingData<Sitter>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "name", keypath: \Sitter.name, defaultValue: ""),
         .init(name: "charges", keypath: \Sitter.charges, defaultValue: [Pet](), metadata: Schema.Relationship()),
         .init(name: "favorite", keypath: \Sitter.favorite, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var nameSets = 0, chargesSets = 0, favoriteSets = 0
    var name: String { get { getValue(forKey: \.name) } set { nameSets += 1; setValue(forKey: \.name, to: newValue) } }
    var charges: [Pet] { get { getValue(forKey: \.charges) } set { chargesSets += 1; setValue(forKey: \.charges, to: newValue) } }
    var favorite: Pet? { get { getValue(forKey: \.favorite) } set { favoriteSets += 1; setValue(forKey: \.favorite, to: newValue) } }
}

/// A container whose store holds one sitter and its pet.
func sat() throws -> (container: ModelContainer, sitter: PersistentIdentifier) {
    let container = try ModelContainer(for: Sitter.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let store = container.datastoresByIdentifier.values.first as! DefaultStore
    let sitter = PersistentIdentifier.temporary(entityName: "Sitter"), pet = PersistentIdentifier.temporary(entityName: "Pet")
    let rows = [DefaultSnapshot(persistentIdentifier: sitter, values: ["name": .string("Ada"), "charges": .refs([pet]), "favorite": .ref(pet)]),
                DefaultSnapshot(persistentIdentifier: pet, values: ["name": .string("Rex"), "owner": .ref(nil)])]
    let saved = try store.save(DataStoreSaveChangesRequest(inserted: rows, updated: [], deleted: [], editingState: EditingState()))
    return (container, saved.remappedIdentifiers[sitter]!)
}

func erasing() throws {
    let rows = try sat()
    let context = ModelContext(rows.container)
    let sitter = context.model(for: rows.sitter) as! Sitter
    sitter.name = "Grace"
    sitter.charges = []
    let sets = (sitter.nameSets, sitter.chargesSets)
    rows.container.deleteAllData()
    context.rollback()
    check(pending(context) && sitter.name == "Ada", "rollback after an erase reverts")
    check(sitter.nameSets == sets.0 + 1 && sitter.chargesSets == sets.1, "without applying a to-many whose models are gone")

    let again = try sat()
    let resetting = ModelContext(again.container)
    let other = resetting.model(for: again.sitter) as! Sitter
    other.favorite = nil
    let favoriteSets = other.favoriteSets
    again.container.deleteAllData()
    resetting.reset()
    check(pending(resetting) && other.favoriteSets == favoriteSets && host(other) == nil, "nor does reset apply a to-one whose model is gone")

    // With an inverse the other side is loaded and held, so both are there to be applied.
    let paired = try seeded()
    let pairing = ModelContext(paired.container)
    let owner = pairing.model(for: paired.owner) as! Owner
    owner.pets = []
    let pairedSets = owner.petsSets
    paired.container.deleteAllData()
    pairing.rollback()
    check(pending(pairing) && owner.petsSets == pairedSets + 1, "with an inverse both sides are reverted after an erase")
}

func rollingBack() throws {
    let rows = try seeded()
    let container = rows.container
    let context = ModelContext(container)
    let owner = context.model(for: rows.owner) as! Owner
    let pet = context.model(for: rows.pet) as! Pet
    owner.name = "Grace"
    owner.nick = nil
    owner.pets = []
    pet.owner = nil
    let added = Owner("new")
    context.insert(added)
    check(pending(context, inserted: [added], changed: [owner, pet]), "edits and an insert are pending")
    let sets = (owner.nameSets, owner.nickSets, owner.petsSets, pet.ownerSets)
    context.rollback()
    check(pending(context), "rollback leaves no change")
    check(owner.name == "Ada" && owner.nick == "A", "attributes have their stored values")
    check(owner.pets.count == 1 && owner.pets.first === pet && pet.owner === owner, "and relationships")
    check(owner.nameSets == sets.0 + 1 && owner.nickSets == sets.1 + 1 && owner.petsSets == sets.2 + 1 && pet.ownerSets == sets.3 + 1,
        "each reverted property is set once through the model")
    check(host(added) == nil && added.name == "new" && (context.registeredModel(for: added.persistentModelID) as Owner?) == nil, "a rolled back insert is forgotten")
    let other = ModelContext(container)
    other.insert(added)
    check(pending(other, inserted: [added]), "and can be inserted elsewhere")
    owner.name = "Edith"
    check(pending(context, changed: [owner]), "an edit after rollback is a change again")

    context.delete(owner)
    context.delete(pet)
    context.rollback()
    check(pending(context) && owner.name == "Ada", "rollback takes back deletes and the edits made before them")
    check((context.registeredModel(for: rows.owner) as Owner?) === owner, "the model is the same instance")

    let empty = try seeded(nick: nil)
    let reading = ModelContext(empty.container)
    let unnamed = reading.model(for: empty.owner) as! Owner
    unnamed.nick = "set"
    let lone = reading.model(for: empty.pet) as! Pet
    lone.owner = nil
    reading.rollback()
    check(unnamed.nick == nil && lone.owner === unnamed, "a stored nil comes back")

    weak var first: Owner?
    weak var second: Pet?
    let cycle = ModelContext(container)
    autoreleasepool {
        let owner = cycle.model(for: rows.owner) as! Owner
        let pet = cycle.model(for: rows.pet) as! Pet
        first = owner
        second = pet
        owner.pets = [pet]
        pet.owner = owner
    }
    check(first != nil && second != nil, "changed models are kept")
    cycle.rollback()
    check(first == nil && second == nil, "and released after rollback, though they refer to each other")
}

func resetting() throws {
    let rows = try seeded()
    let context = ModelContext(rows.container)
    let owner = context.model(for: rows.owner) as! Owner
    let pet = context.model(for: rows.pet) as! Pet
    owner.name = "Grace"
    context.delete(pet)
    let added = Owner("new")
    context.insert(added)
    let sets = owner.nameSets
    context.reset()
    check(pending(context) && owner.name == "Ada" && owner.nameSets == sets + 1, "reset rolls back")
    check((context.registeredModel(for: rows.owner) as Owner?) == nil && (context.registeredModel(for: rows.pet) as Pet?) == nil, "and forgets every model")
    check(host(owner) == nil && host(pet) == nil && host(added) == nil, "which the context no longer holds")
    owner.name = "Edith"
    check(pending(context), "an edit of one is no change")
    check(context.model(for: rows.owner) as? Owner !== owner, "the next lookup gives a new instance")
}

func routing() throws {
    calls = []
    let schema = Schema([Owner.self, Stranger.self])
    let container = try ModelContainer(for: schema, configurations: [
        CustomConfiguration(name: "a", schema: Schema([Owner.self]), identifier: "first"),
        CustomConfiguration(name: "b", schema: Schema([Stranger.self]), identifier: "second")])
    let owner = try key("first", "Owner"), stranger = try key("second", "Stranger")
    (container.datastoresByIdentifier["first"] as! CustomStore).rows[owner] =
        DefaultSnapshot(persistentIdentifier: owner, values: ["name": .string("Ada"), "nick": .null, "pets": .refs([])])
    (container.datastoresByIdentifier["second"] as! CustomStore).rows[stranger] =
        DefaultSnapshot(persistentIdentifier: stranger, values: ["name": .string("Who")])
    func heard(_ what: String) -> [String] { calls.filter { $0.what == what }.map { $0.store }.sorted() }
    autoreleasepool {
        let context = ModelContext(container)
        check(heard("initialize") == ["first", "second"], "every store hears of a new context")
        check((context.model(for: owner) as? Owner)?.name == "Ada" && (context.model(for: stranger) as? Stranger)?.name == "Who",
            "each identifier is read from its own store")
        calls.removeAll { $0.what == "cached" }
        let foreign = try! key("elsewhere", "Owner")
        check(context.model(for: foreign).persistentModelID == foreign && (context.registeredModel(for: foreign) as Owner?) == nil
            && heard("cached") == [], "an identifier of a foreign store asks no store")
    }
    check(heard("invalidate") == ["first", "second"], "and every store hears of its release")
}

@MainActor func releasing() throws {
    for holding in [false, true] {
        calls = []
        var main: ModelContext?
        // Held, so that a second call would still reach it.
        var store: (any DataStore)?
        weak var released: ModelContainer?
        do {
            let container = try ModelContainer(for: Schema([Owner.self]), configurations: [CustomConfiguration(name: "c")])
            released = container
            store = container.datastoresByIdentifier.values.first
            let context = container.mainContext
            if holding { main = context }
        }
        check(released == nil && calls.map { $0.what } == ["initialize", "invalidate"],
            holding ? "a released container ends a main context still held" : "a released container ends its main context")
        main = nil
        withExtendedLifetime(store) { check(main == nil && calls.count == 2, "once") }
    }
}

func custom() throws {
    calls = []
    let schema = Schema([Owner.self])
    let container = try ModelContainer(for: schema, configurations: [CustomConfiguration(name: "c")])
    weak var store = container.datastoresByIdentifier["custom-store"] as? CustomStore
    let identifier = try PersistentIdentifier.identifier(for: "custom-store", entityName: "Owner", primaryKey: 1)
    store!.rows[identifier] = DefaultSnapshot(persistentIdentifier: identifier, values: ["name": .string("Kept"), "nick": .null, "pets": .refs([])])
    var state = UUID()
    try autoreleasepool {
        let context = ModelContext(container)
        state = context.editingState.id
        check(calls.map { $0.what } == ["initialize"] && calls[0].state == state, "a new context announces its editing state to the store")
        context.author = "ada"
        check((context.model(for: identifier) as! Owner).name == "Kept", "a custom store's cached snapshot makes a model")
        check(calls.last?.what == "cached" && calls.last?.state == state && calls.last?.author == "ada", "asked with the context's editing state")
    }
    check(calls.last?.what == "invalidate" && calls.last?.state == state, "a released context invalidates it")

    let context = ModelContext(container)
    container.invalidate()
    check(store == nil, "a context does not keep an invalidated container's stores")
    check(context.container === container, "and still has its container")
}

do {
    try editing()
    try inserting()
    try deletingInserted()
    try looking()
    try changing()
    try rollingBack()
    try resetting()
    try erasing()
    try routing()
    try MainActor.assumeIsolated { try releasing() }
    try custom()
    try trapping()
} catch {
    check(false, "unexpected error: \(error)")
}
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
