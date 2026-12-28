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

do {
    try editing()
    try inserting()
    try deletingInserted()
    try looking()
    try changing()
} catch {
    check(false, "unexpected error: \(error)")
}
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
