// SPDX-License-Identifier: Apache-2.0
// SwiftData: ModelContext's save, transaction and notifications. Store rows are read and seeded through internal request
// initializers, so this uses the -enable-testing build. Marker: SWIFTOVL-SWIFTDATA-S15A
import Darwin
import Foundation
@_spi(SwiftDataPrivate) @testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-S15A"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// A save that never ends must fail the run rather than hang it.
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
         .init(name: "nick", keypath: \Owner.nick, defaultValue: ""),
         .init(name: "pets", keypath: \Owner.pets, defaultValue: [Pet](), metadata: Schema.Relationship(deleteRule: .cascade))]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var nick: String { get { getValue(forKey: \.nick) } set { setValue(forKey: \.nick, to: newValue) } }
    var pets: [Pet] { get { getValue(forKey: \.pets) } set { setValue(forKey: \.pets, to: newValue) } }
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
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var owner: Owner? { get { getValue(forKey: \.owner) } set { setValue(forKey: \.owner, to: newValue) } }
    convenience init(_ name: String) {
        self.init(backingData: Pet.createBackingData())
        self.name = name
    }
}
/// Unique by name, with the posts that carry it.
final class Tag: PersistentModel {
    var persistentBackingData: any BackingData<Tag>
    init(backingData: any BackingData<Tag>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "name", keypath: \Tag.name, defaultValue: "", metadata: Schema.Attribute(.unique)),
         .init(name: "color", keypath: \Tag.color, defaultValue: ""),
         .init(name: "posts", keypath: \Tag.posts, defaultValue: [Post](), metadata: Schema.Relationship())]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var color: String { get { getValue(forKey: \.color) } set { setValue(forKey: \.color, to: newValue) } }
    var posts: [Post] { get { getValue(forKey: \.posts) } set { setValue(forKey: \.posts, to: newValue) } }
    convenience init(_ name: String, _ color: String = "") {
        self.init(backingData: Tag.createBackingData())
        self.name = name
        self.color = color
    }
}
final class Post: PersistentModel {
    var persistentBackingData: any BackingData<Post>
    init(backingData: any BackingData<Post>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "tag", keypath: \Post.tag, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var tag: Tag? { get { getValue(forKey: \.tag) } set { setValue(forKey: \.tag, to: newValue) } }
    convenience init() { self.init(backingData: Post.createBackingData()) }
}
/// Relationships with nothing back.
final class Shelf: PersistentModel {
    var persistentBackingData: any BackingData<Shelf>
    init(backingData: any BackingData<Shelf>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "first", keypath: \Shelf.first, defaultValue: nil, metadata: Schema.Relationship()),
         .init(name: "all", keypath: \Shelf.all, defaultValue: [Volume](), metadata: Schema.Relationship())]
    }
    var first: Volume? { get { getValue(forKey: \.first) } set { setValue(forKey: \.first, to: newValue) } }
    var all: [Volume] { get { getValue(forKey: \.all) } set { setValue(forKey: \.all, to: newValue) } }
    convenience init() { self.init(backingData: Shelf.createBackingData()) }
}
final class Volume: PersistentModel {
    var persistentBackingData: any BackingData<Volume>
    init(backingData: any BackingData<Volume>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [] }
    convenience init() { self.init(backingData: Volume.createBackingData()) }
}
/// One or two members, each of which must have a team.
final class Team: PersistentModel {
    var persistentBackingData: any BackingData<Team>
    init(backingData: any BackingData<Team>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "members", keypath: \Team.members, defaultValue: [Member](), metadata: Schema.Relationship(minimumModelCount: 1))]
    }
    var members: [Member] { get { getValue(forKey: \.members) } set { setValue(forKey: \.members, to: newValue) } }
    convenience init() { self.init(backingData: Team.createBackingData()) }
}
final class Member: PersistentModel {
    var persistentBackingData: any BackingData<Member>
    init(backingData: any BackingData<Member>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "team", keypath: \Member.team, metadata: Schema.Relationship())]
    }
    var team: Team { get { getValue(forKey: \.team) } set { setValue(forKey: \.team, to: newValue) } }
    convenience init() { self.init(backingData: Member.createBackingData()) }
}
/// A cascade with nothing back.
final class Box: PersistentModel {
    var persistentBackingData: any BackingData<Box>
    init(backingData: any BackingData<Box>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "all", keypath: \Box.all, defaultValue: [Volume](), metadata: Schema.Relationship(deleteRule: .cascade))]
    }
    var all: [Volume] { get { getValue(forKey: \.all) } set { setValue(forKey: \.all, to: newValue) } }
    convenience init() { self.init(backingData: Box.createBackingData()) }
}
/// A to-many with nothing back, to models with a unique value.
final class Both: PersistentModel {
    var persistentBackingData: any BackingData<Both>
    init(backingData: any BackingData<Both>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "tags", keypath: \Both.tags, defaultValue: [Tag](), metadata: Schema.Relationship())]
    }
    var tags: [Tag] { get { getValue(forKey: \.tags) } set { setValue(forKey: \.tags, to: newValue) } }
    convenience init() { self.init(backingData: Both.createBackingData()) }
}
/// A value with no default.
final class Blank: PersistentModel {
    var persistentBackingData: any BackingData<Blank>
    init(backingData: any BackingData<Blank>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [.init(name: "text", keypath: \Blank.text)] }
    var text: String { get { getValue(forKey: \.text) } set { setValue(forKey: \.text, to: newValue) } }
    convenience init() { self.init(backingData: Blank.createBackingData()) }
}
/// A required to-one with nothing back.
final class Sticker: PersistentModel {
    var persistentBackingData: any BackingData<Sticker>
    init(backingData: any BackingData<Sticker>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "volume", keypath: \Sticker.volume, metadata: Schema.Relationship())]
    }
    var volume: Volume { get { getValue(forKey: \.volume) } set { setValue(forKey: \.volume, to: newValue) } }
    convenience init() { self.init(backingData: Sticker.createBackingData()) }
}

struct Failure: Error, Equatable {}
/// What a custom store was asked to save, and whether it fails instead.
final class Script: @unchecked Sendable {
    var requests: [(store: String, inserted: [String], updated: [String], deleted: [String], state: UUID, author: String?)] = []
    var failing: Set<String> = []
    /// Reported by the next ExtraSnapshot as a related backing data.
    var extra: (any BackingData)?
    /// Each ExtraSnapshot reports a new backing data: under this identifier, or under one of its own.
    var again: (() -> any BackingData)?
    var sameIdentifier: PersistentIdentifier?
    var during: (() -> Void)?
    var remaps = true
    /// Every insert becomes one row, as after an upsert.
    var oneRow = false
}
let script = Script()
func names(_ identifiers: [PersistentIdentifier]) -> [String] { identifiers.map { $0.entityName }.sorted() }

/// Keeps nothing to read back, as a store that leaves cachedSnapshots to its default does.
struct CustomConfiguration: DataStoreConfiguration {
    typealias Store = CustomStore
    var name: String
    var schema: Schema?
}
final class CustomStore: DataStore {
    typealias Configuration = CustomConfiguration
    typealias Snapshot = ExtraSnapshot
    let configuration: CustomConfiguration
    var identifier: String { "custom-" + configuration.name }
    var schema: Schema { configuration.schema! }
    var rows: [PersistentIdentifier: ExtraSnapshot] = [:]
    var keys = 0
    required init(_ configuration: CustomConfiguration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws { self.configuration = configuration }
    func fetch<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, ExtraSnapshot> {
        DataStoreFetchResult(descriptor: request.descriptor, fetchedSnapshots: [])
    }
    func save(_ request: DataStoreSaveChangesRequest<ExtraSnapshot>) throws -> DataStoreSaveChangesResult<ExtraSnapshot> {
        script.requests.append((configuration.name, names(request.inserted.map { $0.persistentIdentifier }),
            names(request.updated.map { $0.persistentIdentifier }), names(request.deleted.map { $0.persistentIdentifier }),
            request.editingState.id, request.editingState.author))
        if script.failing.contains(configuration.name) { throw Failure() }
        script.during?()
        var remapped: [PersistentIdentifier: PersistentIdentifier] = [:]
        for snapshot in request.inserted {
            keys = script.oneRow ? 1000 : keys + 1
            remapped[snapshot.persistentIdentifier] = try PersistentIdentifier.identifier(for: identifier,
                entityName: snapshot.persistentIdentifier.entityName, primaryKey: keys)
        }
        return DataStoreSaveChangesResult(for: identifier, remappedIdentifiers: script.remaps ? remapped : [:])
    }
}
struct ExtraSnapshot: DataStoreSnapshot {
    let persistentIdentifier: PersistentIdentifier
    init(from backingData: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData]) {
        persistentIdentifier = backingData.persistentModelID!
        if let extra = script.extra {
            var backing = extra
            let identifier = backing.persistentModelID ?? .temporary(entityName: "Volume")
            backing.persistentModelID = identifier
            relatedBackingDatas[identifier] = backing
        }
        if let again = script.again {
            var backing = again()
            let identifier = script.sameIdentifier ?? .temporary(entityName: "Volume")
            backing.persistentModelID = identifier
            relatedBackingDatas[identifier] = backing
        }
    }
    func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]?) -> ExtraSnapshot { self }
}

/// Sends rows back to reread, and has no cachedSnapshots.
struct RereadConfiguration: DataStoreConfiguration {
    typealias Store = RereadStore
    var name: String
    var schema: Schema?
}
final class RereadStore: DataStore {
    typealias Configuration = RereadConfiguration
    typealias Snapshot = DefaultSnapshot
    let configuration: RereadConfiguration
    let identifier = "reread"
    var schema: Schema { configuration.schema! }
    required init(_ configuration: RereadConfiguration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws { self.configuration = configuration }
    func fetch<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, DefaultSnapshot> {
        DataStoreFetchResult(descriptor: request.descriptor, fetchedSnapshots: [])
    }
    func save(_ request: DataStoreSaveChangesRequest<DefaultSnapshot>) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
        var remapped: [PersistentIdentifier: PersistentIdentifier] = [:]
        var rows: [PersistentIdentifier: DefaultSnapshot] = [:]
        for snapshot in request.inserted {
            let row = try PersistentIdentifier.identifier(for: identifier, entityName: "Owner", primaryKey: 1)
            remapped[snapshot.persistentIdentifier] = row
            rows[row] = DefaultSnapshot(persistentIdentifier: row, values: ["name": .string("stored")])
        }
        return DataStoreSaveChangesResult(for: identifier, remappedIdentifiers: remapped, snapshotsToReregister: rows)
    }
}

/// The notifications of one context, in order.
final class Heard: @unchecked Sendable {
    var all: [(name: Notification.Name, info: [AnyHashable: Any]?)] = []
    var tokens: [any NSObjectProtocol] = []
    init(_ context: ModelContext) {
        for name in [ModelContext.willSave, ModelContext.didSave] {
            tokens.append(NotificationCenter.default.addObserver(forName: name, object: context, queue: nil) { [unowned self] note in
                all.append((note.name, note.userInfo))
            })
        }
    }
    deinit { tokens.forEach { NotificationCenter.default.removeObserver($0) } }
    var order: [Notification.Name] { all.map { $0.name } }
    func identifiers(_ key: ModelContext.NotificationKey) -> Set<PersistentIdentifier>? {
        (all.last?.info?[key.rawValue] as? [PersistentIdentifier]).map { Set($0) }
    }
    func forget() { all = [] }
}
/// Runs `body` once, when `context` posts `name`.
func once(_ name: Notification.Name, of context: ModelContext, _ body: @escaping () -> Void) -> any NSObjectProtocol {
    nonisolated(unsafe) var pending: (() -> Void)? = body
    return NotificationCenter.default.addObserver(forName: name, object: context, queue: nil) { _ in
        let run = pending
        pending = nil
        run?()
    }
}
let both = [ModelContext.willSave, ModelContext.didSave]

func memory(_ types: [any PersistentModel.Type] = [Owner.self, Tag.self, Shelf.self, Sticker.self, Both.self]) throws -> ModelContainer {
    try ModelContainer(for: Schema(types), configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
}
/// What the DefaultStore of `container` holds for a model.
func row(_ container: ModelContainer, _ model: some PersistentModel) throws -> [String: StoredValue]? {
    let identifier = model.persistentModelID
    let store = container.datastoresByIdentifier[identifier.storeIdentifier ?? ""] as? DefaultStore
    return try store?.cachedSnapshots(for: [identifier], editingState: EditingState())[identifier]?.values
}
func count(_ container: ModelContainer, _ entity: String) throws -> Int {
    try (container.datastoresByIdentifier.values.first as! DefaultStore).current().unorderedRows(of: entity).count
}
func quiet(_ context: ModelContext) -> Bool {
    context.insertedModelsArray.isEmpty && context.changedModelsArray.isEmpty && context.deletedModelsArray.isEmpty && !context.hasChanges
}
func id(_ model: some PersistentModel) -> PersistentIdentifier { model.persistentModelID }
func host(_ model: some PersistentModel) -> AnyObject? { (model.persistentBackingData as? any HostedBackingData)?.host }
func same(_ models: [any PersistentModel], _ expected: [any PersistentModel]) -> Bool {
    Set(models.map { ObjectIdentifier($0) }) == Set(expected.map { ObjectIdentifier($0) }) && models.count == expected.count
}
func saved(_ context: ModelContext) -> Error? {
    do { try context.save() } catch { return error }
    return nil
}
func unregistered<T: PersistentModel>(_ context: ModelContext, _ type: T.Type, _ identifier: PersistentIdentifier) -> Bool {
    let found: T? = context.registeredModel(for: identifier)
    if case .none = found { return true }
    return false
}
func refused(_ context: ModelContext) -> Bool { saved(context) as? SwiftDataError == .modelValidationFailure }

func inserting() throws {
    let container = try memory()
    let context = ModelContext(container)
    let heard = Heard(context)
    try context.save()
    let dropped = Owner("x")
    context.insert(dropped)
    context.delete(dropped)
    try context.save()
    check(heard.all.isEmpty, "a save with nothing pending posts nothing")

    let ada = Owner("Ada"), rex = Pet("Rex")
    ada.pets = [rex]
    context.insert(ada)
    let temporary = id(ada)
    try context.save()
    check(quiet(context), "a saved insert is no longer pending")
    check(id(ada) != temporary && id(ada).storeIdentifier != nil && id(rex).storeIdentifier != nil, "identifiers become permanent")
    check((context.registeredModel(for: id(ada)) as Owner?) === ada && unregistered(context, Owner.self, temporary), "registered under it alone")
    check(try row(container, ada)?["pets"] == .refs([id(rex)]) && row(container, rex)?["owner"] == .ref(id(ada)), "the store holds both sides")
    check(ada.pets.first === rex && rex.owner === ada && ada.name == "Ada", "and the models read as before")
    check(heard.order == both && heard.all.first?.info == nil, "willSave, then didSave")
    check(heard.identifiers(.insertedIdentifiers) == [id(ada), id(rex)], "the inserted identifiers are the permanent ones")
    check(heard.identifiers(.updatedIdentifiers) == [] && heard.identifiers(.deletedIdentifiers) == [], "and nothing else")

    heard.forget()
    try context.save()
    check(heard.all.isEmpty, "a second save has nothing to do")

    ada.name = "Grace"
    try context.save()
    check(try row(container, ada)?["name"] == .string("Grace") && quiet(context) && ada.name == "Grace", "an edit is stored")
    check(heard.identifiers(.updatedIdentifiers) == [id(ada)] && heard.identifiers(.insertedIdentifiers) == [], "and reported as updated")
    check((ada.persistentBackingData as! ModelBackingData<Owner>).changed.isEmpty, "nothing stays marked changed")
    context.rollback()
    check(ada.name == "Grace", "rollback keeps what was saved")
}

/// After a save the context holds no model strongly.
func releasing() throws {
    let container = try memory()
    let context = ModelContext(container)
    let ada = Owner("Ada")
    weak var released: Pet?
    var rex: Pet? = Pet("Rex")
    released = rex
    ada.pets = [rex!]
    context.insert(ada)
    rex = nil
    try context.save()
    check(released == nil, "a saved model is not kept by its relationship")
    check(ada.pets.map { $0.name } == ["Rex"], "which reads it from the store again")
}

func deleting() throws {
    let container = try memory()
    let context = ModelContext(container)
    let heard = Heard(context)
    let ada = Owner("Ada"), rex = Pet("Rex")
    ada.pets = [rex]
    context.insert(ada)
    try context.save()
    let gone = [id(ada), id(rex)]
    context.delete(ada)
    try context.save()
    check(try count(container, "Owner") == 0 && (try count(container, "Pet")) == 0, "a cascade reaches the store")
    check(heard.identifiers(.deletedIdentifiers) == Set(gone), "both are reported deleted")
    check(quiet(context) && unregistered(context, Owner.self, gone[0]), "and forgotten")
    check(host(ada) == nil && ada.name == "Ada" && rex.name == "Rex", "their values stay readable")

    let shelf = Shelf(), volume = Volume(), other = Volume()
    shelf.first = volume
    shelf.all = [volume, other]
    context.insert(shelf)
    try context.save()
    context.delete(volume)
    try context.save()
    check(shelf.first == nil && shelf.all.count == 1 && shelf.all.first === other, "a clean model lets go of a deleted row, as the store did")

    let next = Volume()
    shelf.first = next
    try context.save()
    context.delete(next)
    shelf.all = [next, other]
    try context.save()
    check(shelf.first == nil && shelf.all.count == 1, "so does one saved with the delete")
}

func refusing() throws {
    let container = try memory([Owner.self, Team.self, Sticker.self])
    let context = ModelContext(container)
    let heard = Heard(context)
    let member = Member()
    context.insert(member)
    check(refused(context), "a required to-one that was never given")
    check(same(context.insertedModelsArray, [member]) && id(member).storeIdentifier == nil, "which leaves it pending")
    check(heard.order == [ModelContext.willSave], "a failed save posts no didSave")
    context.rollback()

    let sticker = Sticker()
    context.insert(sticker)
    let ada = Owner("Ada")
    context.insert(ada)
    check(refused(context), "also one without an inverse")
    check(try count(container, "Owner") == 0, "and nothing reaches the store")
    sticker.volume = Volume()
    check(saved(context) == nil, "once it is given the save goes through")

    let team = Team()
    context.insert(team)
    check(refused(context), "what processPendingChanges lists is refused")
    let joining = Member()
    joining.team = team
    team.members = [joining]
    check(saved(context) == nil, "until it is mended")

    // A stored reference into another store.
    let store = container.datastoresByIdentifier.values.first as! DefaultStore
    let foreign = try PersistentIdentifier.identifier(for: "elsewhere", entityName: "Pet", primaryKey: 1)
    let temporary = PersistentIdentifier.temporary(entityName: "Owner")
    let seeded = try store.save(DataStoreSaveChangesRequest(inserted: [DefaultSnapshot(persistentIdentifier: temporary,
        values: ["name": .string("b"), "nick": .string(""), "pets": .refs([foreign])])], updated: [], deleted: [], editingState: EditingState()))
    let other = ModelContext(container)
    let stray = other.model(for: seeded.remappedIdentifiers[temporary]!) as! Owner
    stray.name = "c"
    check(refused(other) && same(other.changedModelsArray, [stray]), "a reference into another store is refused")
}

/// Two entities with a relationship, routed to two stores: an entity goes to the configuration with most entities.
func crossing() throws {
    let schema = Schema([Sticker.self, Shelf.self, Owner.self])
    let container = try ModelContainer(for: schema, configurations: [
        ModelConfiguration("near", schema: Schema([Sticker.self]), isStoredInMemoryOnly: true),
        ModelConfiguration("far", schema: Schema([Shelf.self, Owner.self]), isStoredInMemoryOnly: true)])
    let context = ModelContext(container)
    let sticker = Sticker()
    sticker.volume = Volume()
    context.insert(sticker)
    check(refused(context) && context.insertedModelsArray.count == 2, "so is one between two unsaved models of two stores")
}

func merging() throws {
    let container = try memory()
    let context = ModelContext(container)
    let first = Tag("swift", "red"), post = Post()
    post.tag = first
    context.insert(post)
    try context.save()
    let identifier = id(first)

    let second = Tag("swift", "blue")
    context.insert(second)
    let heard = Heard(context)
    try context.save()
    check(id(second) == identifier && (context.registeredModel(for: identifier) as Tag?) === first, "an upsert leaves the registered object on the row")
    check(first.color == "blue" && second.color == "blue" && quiet(context), "and both read it")
    check(try count(container, "Tag") == 1 && row(container, second)?["color"] == .string("blue"), "the row has the new values")
    check(post.tag === first && second.posts.count == 1 && second.posts.first === post, "it keeps what the row had")
    check(heard.identifiers(.insertedIdentifiers) == [identifier], "the row is reported")
    second.color = "green"
    check(context.hasChanges, "an edit of the new object is a change")
    try context.save()
    check(try row(container, second)?["color"] == .string("green") && first.color == "green", "and is saved")
    first.color = "teal"
    try context.save()
    check(try row(container, first)?["color"] == .string("teal") && second.color == "teal", "as is one of the registered object")
    let more = Post()
    more.tag = second
    context.insert(more)
    check(saved(context) == nil, "the new object can be related")
    check(try row(container, more)?["tag"] == .ref(identifier), "and stands for the row")
    let third = Post()
    context.insert(third)
    second.posts = second.posts + [third]
    check(second.posts.count == 3, "relating through it keeps what the other had")

    // In the order of the inserts: the later values stay.
    let same = (0..<8).map { Tag("x", String($0)) }
    same.forEach { context.insert($0) }
    try context.save()
    check(try row(container, same[0])?["color"] == .string("7"), "of inserts with one unique value the last one's values stay")
    check((context.registeredModel(for: id(same[0])) as Tag?) === same[0] && same.allSatisfy { $0.color == "7" && id($0) == id(same[0]) },
          "and every object reads them")

    let kept = Tag("kept"), moved = Tag("moved"), a = Post(), b = Post()
    a.tag = kept
    b.tag = moved
    context.insert(a)
    context.insert(b)
    try context.save()
    let survivor = id(kept), merged = id(moved)
    moved.name = "kept"
    try context.save()
    check(id(moved) == survivor && (context.registeredModel(for: survivor) as Tag?) === kept && unregistered(context, Tag.self, merged),
          "an update onto a unique value moves the object to the row that had it")
    check(a.tag === kept && b.tag === kept, "references follow")
    check(Set(moved.posts.map { id($0) }) == [id(a), id(b)], "and the row the store sent back has both")
    moved.color = "z"
    check(saved(context) == nil && kept.color == "z", "the next save has one row for both")

    // A to-many of a model that is not saved, holding two rows which become one.
    let left = Tag("left"), right = Tag("right")
    context.insert(left)
    context.insert(right)
    let both = Both()
    context.insert(both)
    both.tags = [left, right]
    try context.save()
    let watching = ModelContext(container)
    let held = watching.model(for: id(both)) as! Both
    check(held.tags.count == 2, "two rows are held")
    let renamed = watching.model(for: id(right)) as! Tag
    renamed.name = "left"
    try watching.save()
    check(held.tags.count == 1 && held.tags.first.map { id($0) } == id(renamed), "and once they are one, it is held once")
}

/// Two contexts that each change a to-many of one row.
func appending() throws {
    let container = try memory()
    let one = ModelContext(container)
    let ada = Owner("Ada"), old = Pet("old")
    ada.pets = [old]
    one.insert(ada)
    try one.save()
    let two = ModelContext(container)
    let again = two.model(for: id(ada)) as! Owner
    check(again.pets.count == 1, "the second context has read the list")
    let bo = Pet("Bo")
    bo.owner = ada
    one.insert(bo)
    try one.save()
    let al = Pet("Al")
    al.owner = again
    two.insert(al)
    try two.save()
    check(try row(container, ada)?["pets"] == .refs([id(old), id(bo), id(al)]), "a member each added stays")

    // A list the app sets counts by what it adds and removes.
    let three = ModelContext(container)
    let third = three.model(for: id(ada)) as! Owner
    let held = third.pets
    let cy = Pet("Cy")
    cy.owner = ada
    one.insert(cy)
    try one.save()
    let di = Pet("Di")
    third.pets = [held[2], held[1], di]
    try three.save()
    check(try row(container, ada)?["pets"] == .refs([id(bo), id(al), id(cy), id(di)]), "removals apply to the row's list")

    third.pets = [di, al, cy, bo].map { three.model(for: id($0)) as! Pet }
    try three.save()
    check(try row(container, ada)?["pets"] == .refs([id(di), id(al), id(cy), id(bo)]), "an order nobody else touched stands")
}

/// A row another context deleted.
func vanishing() throws {
    let container = try memory()
    let one = ModelContext(container)
    let ada = Owner("Ada")
    one.insert(ada)
    try one.save()
    let two = ModelContext(container)
    let again = two.model(for: id(ada)) as! Owner
    _ = again.name
    one.delete(ada)
    try one.save()
    let al = Pet("Al")
    al.owner = again
    two.insert(al)
    try two.save()
    check(al.owner == nil, "a reference the store dropped reads as none")
}

/// Deleted, saved and inserted again.
func returning() throws {
    let container = try memory()
    let context = ModelContext(container)
    let ada = Owner("Ada")
    ada.pets = [Pet("Rex")]
    context.insert(ada)
    try context.save()
    let former = id(ada)
    context.delete(ada)
    try context.save()
    context.insert(ada)
    check(id(ada) != former && id(ada).storeIdentifier == nil, "a deleted model inserted again is a new one")
    try context.save()
    check(try count(container, "Owner") == 1 && row(container, ada)?["name"] == .string("Ada") && ada.pets.isEmpty,
          "and is saved, without what went with it")
}

/// A dropped insert whose cascade reaches a saved model.
func dropping() throws {
    let container = try memory([Box.self])
    let context = ModelContext(container)
    let volume = Volume()
    context.insert(volume)
    try context.save()
    let box = Box()
    box.all = [volume]
    context.insert(box)
    context.delete(box)
    try context.save()
    check(try count(container, "Volume") == 0, "a save applies the rules of a dropped insert")

    // With nothing back, only the save knows that what a deleted model held is gone.
    let kept = Box()
    kept.all = [Volume()]
    context.insert(kept)
    try context.save()
    context.delete(kept)
    try context.save()
    context.insert(kept)
    check(kept.all.isEmpty, "inserted again it no longer refers to what went with it")
}

func failing() throws {
    let container = try memory()
    let one = ModelContext(container)
    let ada = Owner("Ada")
    one.insert(ada)
    try one.save()
    let two = ModelContext(container)
    let again = two.model(for: id(ada)) as! Owner
    _ = again.nick
    ada.nick = "countess"
    try one.save()
    again.name = "Grace"
    two.insert(Sticker())
    check(refused(two) && again.nick == "", "a failed save takes nothing from the row")
    two.rollback()
    check(again.nick == "" && again.name == "Ada", "so rollback gives what was read")

    let heard = Heard(one)
    let token = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: one, queue: nil) { [unowned one] _ in one.reset() }
    one.insert(Owner("b"))
    try one.save()
    check(heard.all.count == 3, "a didSave observer may reset")
    NotificationCenter.default.removeObserver(token)
}

/// What one context did not change must not replace what another saved.
func staying() throws {
    let container = try memory()
    let one = ModelContext(container)
    let ada = Owner("Ada"), rex = Pet("Rex")
    ada.pets = [rex]
    one.insert(ada)
    try one.save()
    let two = ModelContext(container)
    let again = two.model(for: id(ada)) as! Owner
    check(again.nick == "", "the second context has read the row")
    ada.nick = "countess"
    let tom = Pet("Tom")
    ada.pets = [rex, tom]
    try one.save()
    again.name = "Grace"
    try two.save()
    let stored = try row(container, ada)
    check(stored?["name"] == .string("Grace") && stored?["nick"] == .string("countess"), "each keeps the other's property")
    check(stored?["pets"] == .refs([id(rex), id(tom)]), "also a relationship")
    check(again.nick == "countess" && again.pets.count == 2, "and the saved object holds the row")

    // A row deleted meanwhile is skipped.
    let three = ModelContext(container)
    let late = three.model(for: id(rex)) as! Pet
    _ = late.name
    one.delete(rex)
    try one.save()
    late.name = "Max"
    check(saved(three) == nil && quiet(three), "an update of a deleted row is no error")
    check(try count(container, "Pet") == 1, "and does not bring it back")
}

func observing() throws {
    let container = try memory()
    let context = ModelContext(container)
    let heard = Heard(context)
    let late = Owner("late")
    var token = once(ModelContext.willSave, of: context) { context.insert(late) }
    context.insert(Owner("a"))
    try context.save()
    check(id(late).storeIdentifier != nil && quiet(context), "what a willSave observer inserts is saved")
    NotificationCenter.default.removeObserver(token)

    heard.forget()
    var nested: Error?
    token = once(ModelContext.willSave, of: context) { nested = saved(context) }
    context.insert(Owner("b"))
    try context.save()
    check(nested == nil && heard.order == both, "a save asked for by a willSave observer is part of the running one")
    NotificationCenter.default.removeObserver(token)

    let after = Owner("after")
    token = once(ModelContext.didSave, of: context) { context.insert(after) }
    context.insert(Owner("c"))
    try context.save()
    check(same(context.insertedModelsArray, [after]), "what a didSave observer inserts stays pending")
    NotificationCenter.default.removeObserver(token)

    heard.forget()
    token = once(ModelContext.didSave, of: context) { context.insert(Owner("d")); nested = saved(context) }
    try context.save()
    check(nested == nil && quiet(context) && heard.order.filter { $0 == ModelContext.didSave }.count == 2, "and may be saved from there")
    NotificationCenter.default.removeObserver(token)

    heard.forget()
    token = once(ModelContext.willSave, of: context) { context.rollback() }
    context.insert(Owner("e"))
    try context.save()
    check(heard.order == [ModelContext.willSave], "nothing left to save after willSave posts no didSave")
    NotificationCenter.default.removeObserver(token)

    heard.forget()
    context.insert(Owner("f"))
    context.rollback()
    check(heard.all.isEmpty, "rollback posts nothing")
    context.reset()
    check(heard.order == [ModelContext.didSave] && heard.identifiers(.invalidatedAllIdentifiers)?.contains(id(late)) == true,
          "reset posts the identifiers it invalidated")
}

func transacting() throws {
    let container = try memory()
    let context = ModelContext(container)
    let heard = Heard(context)
    var during = true
    try context.transaction {
        during = context.autosaveEnabled
        context.insert(Owner("a"))
    }
    check(try count(container, "Owner") == 1 && quiet(context) && heard.order == both, "a transaction saves")
    check(!during && context.autosaveEnabled, "with autosave off meanwhile")

    heard.forget()
    context.insert(Owner("before"))
    var thrown: Error?
    do {
        try context.transaction {
            context.insert(Owner("inside"))
            throw Failure()
        }
    } catch { thrown = error }
    check(thrown is Failure && quiet(context) && heard.all.isEmpty, "a throwing block is rolled back and its error rethrown")
    check(try context.autosaveEnabled && count(container, "Owner") == 1, "and nothing is saved")

    do {
        try context.transaction { context.insert(Sticker()) }
        check(false, "the save's error is thrown")
    } catch {
        check(error as? SwiftDataError == .modelValidationFailure && context.insertedModelsArray.count == 1,
              "a save that fails leaves the changes pending")
    }
}

func custom(_ configurations: [(String, [any PersistentModel.Type])], _ types: [any PersistentModel.Type]) throws -> ModelContainer {
    try ModelContainer(for: Schema(types), configurations: configurations.map { CustomConfiguration(name: $0.0, schema: Schema($0.1)) })
}

func customStores() throws {
    script.requests = []
    let container = try custom([("a", [Owner.self])], [Owner.self])
    let context = ModelContext(container)
    context.author = "me"
    let heard = Heard(context)
    let ada = Owner("Ada")
    weak var kept: Pet?
    do {
        let rex = Pet("Rex")
        kept = rex
        ada.pets = [rex]
    }
    context.insert(ada)
    let temporary = id(ada)
    script.failing = ["a"]
    check(saved(context) is Failure, "a store's error is thrown")
    check(context.insertedModelsArray.count == 2 && id(ada) == temporary && heard.order == [ModelContext.willSave],
          "and leaves everything pending")
    script.failing = []
    try context.save()
    check(quiet(context) && id(ada).storeIdentifier == "custom-a", "the next save succeeds")
    check(script.requests.last?.inserted == ["Owner", "Pet"] && script.requests.last?.state == context.editingState.id
          && script.requests.last?.author == "me", "the request names the editing state")
    check(kept != nil && ada.pets.first === kept && kept?.owner === ada, "a store that gives no row back keeps the related objects")
    ada.name = "Grace"
    try context.save()
    context.delete(ada)
    try context.save()
    check(script.requests.suffix(2).map { $0.updated } == [["Owner"], []], "an update")
    check(script.requests.last?.deleted == ["Owner", "Pet"], "and a delete with its cascade")

    // A snapshot that reports a model no context holds.
    let volume = Volume()
    let loose = try custom([("a", [Shelf.self])], [Shelf.self])
    let other = ModelContext(loose)
    let shelf = Shelf()
    other.insert(shelf)
    script.extra = volume.persistentBackingData
    try other.save()
    script.extra = nil
    check(script.requests.last?.inserted == ["Shelf", "Volume"] && id(volume).storeIdentifier == "custom-a" && quiet(other),
          "a reported related backing data is saved with the rest")
}

func oddStores() throws {
    let container = try custom([("a", [Owner.self])], [Owner.self])
    let context = ModelContext(container)
    let ada = Owner("one")
    context.insert(ada)
    script.during = { ada.name = "two" }
    try context.save()
    script.during = nil
    check(ada.name == "two" && same(context.changedModelsArray, [ada]), "what is set while the store saves stays pending")
    script.requests = []
    try context.save()
    check(script.requests.map { $0.updated } == [["Owner"]] && quiet(context), "and the next save has it")
    script.during = { ada.nick = "n" }
    ada.name = "three"
    try context.save()
    script.during = nil
    check((ada.persistentBackingData as! ModelBackingData<Owner>).changed == ["nick"], "only that")

    let silent = ModelContext(container)
    let bo = Owner("Bo")
    silent.insert(bo)
    script.remaps = false
    check(saved(silent) as? SwiftDataError == .modelValidationFailure && same(silent.insertedModelsArray, [bo]),
          "a store that gives an insert no identifier fails the save")
    script.remaps = true

    let upserting = ModelContext(container)
    let old = Owner("old"), new = Owner("new")
    script.oneRow = true
    upserting.insert(old)
    try upserting.save()
    upserting.insert(new)
    try upserting.save()
    script.oneRow = false
    check(old.name == "new" && new.name == "new", "the registered object reads what an upsert wrote, also with no row given back")

    let shelves = try custom([("a", [Shelf.self])], [Shelf.self])
    let endless = ModelContext(shelves)
    endless.insert(Shelf())
    script.again = { Volume().persistentBackingData }
    check(saved(endless) as? DataStoreError == .unsupportedFeature, "a snapshot that always reports another one ends the save")
    let once = ModelContext(shelves)
    once.insert(Shelf())
    script.sameIdentifier = .temporary(entityName: "Volume")
    check(saved(once) == nil, "one identifier is attached once")
    script.again = nil
    script.sameIdentifier = nil

    let reread = ModelContext(try ModelContainer(for: Schema([Owner.self]),
        configurations: [RereadConfiguration(name: "r", schema: Schema([Owner.self]))]))
    let cy = Owner("Cy")
    reread.insert(cy)
    try reread.save()
    check(cy.name == "stored", "a row the store sends back is read")
}

func twoStores() throws {
    script.requests = []
    script.failing = ["b"]
    // Given in the other order: they save in the order of their names.
    let container = try custom([("b", [Shelf.self]), ("a", [Owner.self])], [Owner.self, Shelf.self])
    let context = ModelContext(container)
    let heard = Heard(context)
    let ada = Owner("Ada"), shelf = Shelf()
    context.insert(shelf)
    context.insert(ada)
    check(saved(context) is Failure, "the later store's error is thrown")
    check(script.requests.map { $0.store } == ["a", "b"], "stores save in the order of their names")
    check(script.requests.map { $0.inserted } == [["Owner"], ["Shelf"]], "each its own models")
    check(same(context.insertedModelsArray, [shelf]) && id(ada).storeIdentifier == "custom-a", "what the first saved stays saved")
    check(heard.order == both && heard.identifiers(.insertedIdentifiers) == [id(ada)], "and is reported")
    script.failing = []
    try context.save()
    check(quiet(context) && script.requests.count == 3 && script.requests.last?.store == "b", "the rest saves later")

    // Everything is checked before the first store is called.
    script.requests = []
    let partial = ModelContext(try custom([("a", [Owner.self]), ("b", [Blank.self])], [Owner.self, Blank.self]))
    let blank = Blank()
    partial.insert(Owner("x"))
    partial.insert(blank)
    check(saved(partial) is StoredValueError && script.requests.isEmpty, "a value that was never given fails the whole save")
    blank.text = "t"
    check(saved(partial) == nil && script.requests.count == 2, "until it is given")
}

func files() throws {
    var template = Array((NSTemporaryDirectory() + "swiftdata-save.XXXXXX").utf8CString)
    let directory = template.withUnsafeMutableBufferPointer { String(cString: mkdtemp($0.baseAddress!)) }
    let url = URL(fileURLWithPath: directory).appendingPathComponent("x.store")
    let schema = Schema([Owner.self])
    var written: [PersistentIdentifier] = []
    do {
        let context = ModelContext(try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)]))
        let ada = Owner("Ada"), rex = Pet("Rex")
        ada.pets = [rex]
        context.insert(ada)
        try context.save()
        written = [id(ada), id(rex)]
    }
    let context = ModelContext(try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)]))
    let ada = context.model(for: written[0]) as! Owner
    check(ada.name == "Ada" && ada.pets.map { $0.name } == ["Rex"] && id(ada.pets[0]) == written[1], "a reopened file has what was saved")

    let readOnly = ModelContext(try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url, allowsSave: false)]))
    readOnly.insert(Owner("no"))
    check((saved(readOnly) as? CocoaError)?.code == .fileWriteNoPermission && readOnly.insertedModelsArray.count == 1, "a read-only store refuses")

    let container = try memory()
    let dead = ModelContext(container)
    dead.insert(Owner("x"))
    container.invalidate()
    check(saved(dead) as? SwiftDataError == .loadIssueModelContainer && dead.hasChanges, "so does an invalidated container")
    try FileManager.default.removeItem(at: url)
    rmdir(directory)
}

func regressions() throws {
    // 1. Upserted alias remains editable and saves even after the original registered instance deinits.
    let container = try memory()
    let context = ModelContext(container)
    var surviving: Tag?
    do {
        var first: Tag? = Tag("same-alias", "red")
        context.insert(first!)
        try context.save()
        let second = Tag("same-alias", "blue")
        context.insert(second)
        try context.save()
        first = nil
        surviving = second
    }
    let kept = surviving!
    kept.color = "green"
    check(context.hasChanges, "an aliased model stays tracked after the first instance deinits")
    try context.save()
    let checkCtx = ModelContext(container)
    let fetched = checkCtx.model(for: id(kept)) as! Tag
    check(fetched.color == "green", "edits through a surviving alias reach the store")

    // 2. Inverse maintenance works through an aliased instance.
    let ctxInv = ModelContext(try memory())
    let t1 = Tag("inv-alias", "red")
    ctxInv.insert(t1)
    try ctxInv.save()
    let t2 = Tag("inv-alias", "blue")
    ctxInv.insert(t2)
    try ctxInv.save()
    let post = Post()
    post.tag = t2
    ctxInv.insert(post)
    t2.posts = []
    check(post.tag == nil, "clearing a relationship on an alias updates the inverse")

    // 3. Deleting a model with dirty relationships and re-inserting it does not resurrect cascade-deleted targets.
    let ctxDel = ModelContext(try memory([Box.self]))
    let box = Box()
    let v1 = Volume(), v2 = Volume()
    box.all = [v1]
    ctxDel.insert(box)
    try ctxDel.save()
    box.all = [v1, v2]
    ctxDel.delete(box)
    try ctxDel.save()
    ctxDel.insert(box)
    try ctxDel.save()
    let verifyDel = ModelContext(ctxDel.container)
    let reinserted = verifyDel.model(for: id(box)) as! Box
    check(reinserted.all.isEmpty, "re-inserting a deleted model with dirty relationships does not resurrect targets")

    // 4. Required to-one without inverse pointing to a model deleted in the same save is refused.
    let ctxReq = ModelContext(try memory([Sticker.self]))
    let vol = Volume()
    let sticker = Sticker()
    sticker.volume = vol
    ctxReq.insert(vol)
    ctxReq.insert(sticker)
    try ctxReq.save()
    ctxReq.delete(vol)
    sticker.volume = vol
    check(saved(ctxReq) as? SwiftDataError == .modelValidationFailure,
          "a required to-one without inverse pointing to a deleted model is refused")

    // 5. Mid-save edit on an upserted alias stays pending on the shared backing data.
    let customC = try custom([("a", [Owner.self])], [Owner.self])
    let ctxMid = ModelContext(customC)
    let orig = Owner("orig"), dup = Owner("dup")
    script.oneRow = true
    ctxMid.insert(orig)
    try ctxMid.save()
    ctxMid.insert(dup)
    script.during = { dup.nick = "mid" }
    try ctxMid.save()
    script.during = nil
    script.oneRow = false
    check(orig.nick == "mid" && dup.nick == "mid" && ctxMid.hasChanges,
          "mid-save edits on an upserted alias are preserved and stay pending")

    // 6. follow() updates a surviving alias's baseline after the primary registered instance deinits.
    let ctxFollow = ModelContext(try memory())
    let linkedPost = Post()
    var survivingTag: Tag?
    do {
        var primary: Tag? = Tag("follow-alias", "red")
        primary!.posts = [linkedPost]
        ctxFollow.insert(primary!)
        try ctxFollow.save()
        let alias = Tag("follow-alias", "blue")
        alias.posts = [linkedPost]
        ctxFollow.insert(alias)
        try ctxFollow.save()
        primary = nil
        survivingTag = alias
    }
    ctxFollow.delete(linkedPost)
    try ctxFollow.save()
    check(survivingTag!.posts.isEmpty, "follow() drops deleted references from a surviving alias after primary deinit")

    // 7. Chained merge of an aliased row migrates prior aliases to the new row without leaving dead IDs.
    let ctxChain = ModelContext(try memory())
    let m1 = Tag("chain-m", "one"), m2 = Tag("chain-m", "two"), k = Tag("chain-k", "k")
    ctxChain.insert(m1)
    try ctxChain.save()
    let oldID = id(m1)
    ctxChain.insert(m2)
    try ctxChain.save()
    ctxChain.insert(k)
    try ctxChain.save()
    m1.name = "chain-k"
    try ctxChain.save()
    check(id(m2) == id(k) && id(m1) == id(k), "chained merge moves prior aliases onto the merged row")
    check(ctxChain.registeredModel(for: oldID) as Tag? == nil, "chained merge leaves no stale alias on the old identifier")
}

do {
    try inserting()
    try releasing()
    try deleting()
    try refusing()
    try crossing()
    try merging()
    try appending()
    try vanishing()
    try returning()
    try dropping()
    try failing()
    try staying()
    try observing()
    try transacting()
    try customStores()
    try oddStores()
    try twoStores()
    try files()
    try regressions()
} catch {
    check(false, "unexpected error: \(error)")
}
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
