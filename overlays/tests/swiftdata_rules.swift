// SPDX-License-Identifier: Apache-2.0
// SwiftData: ModelContext's inverse maintenance, delete rules and relationship checks. Rows are written through the internal
// request initializers, so this uses the -enable-testing build. Marker: SWIFTOVL-SWIFTDATA-R14A
import Darwin
import Foundation
import Observation
@_spi(SwiftDataPrivate) @testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-R14A"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// A rule that never reaches its end must fail the run rather than hang it.
signal(SIGALRM) { _ in
    puts("FAIL: the test never ended")
    _exit(1)
}
alarm(50)

/// Books of an author: nullify, and an inverse only inferred. Observed as a model the macro makes is.
final class Author: PersistentModel {
    var persistentBackingData: any BackingData<Author>
    init(backingData: any BackingData<Author>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "name", keypath: \Author.name, defaultValue: ""),
         .init(name: "books", keypath: \Author.books, defaultValue: [Book](), metadata: Schema.Relationship())]
    }
    let registrar = ObservationRegistrar()
    var booksSets = 0
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var books: [Book] {
        get { registrar.access(self, keyPath: \.books); return getValue(forKey: \.books) }
        set { booksSets += 1; registrar.withMutation(of: self, keyPath: \.books) { setValue(forKey: \.books, to: newValue) } }
    }
    convenience init() { self.init(backingData: Author.createBackingData()) }
}
final class Book: PersistentModel {
    var persistentBackingData: any BackingData<Book>
    init(backingData: any BackingData<Book>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "author", keypath: \Book.author, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var authorSets = 0
    var author: Author? { get { getValue(forKey: \.author) } set { authorSets += 1; setValue(forKey: \.author, to: newValue) } }
    convenience init() { self.init(backingData: Book.createBackingData()) }
}

/// A tree: cascade to its parts, within one entity, so the inverse is declared.
final class Node: PersistentModel {
    var persistentBackingData: any BackingData<Node>
    init(backingData: any BackingData<Node>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "parts", keypath: \Node.parts, defaultValue: [Node](), metadata: Schema.Relationship(deleteRule: .cascade, inverse: \Node.whole)),
         .init(name: "whole", keypath: \Node.whole, defaultValue: nil, metadata: Schema.Relationship()),
         .init(name: "peers", keypath: \Node.peers, defaultValue: [Node](), metadata: Schema.Relationship(inverse: \Node.peers))]
    }
    var parts: [Node] { get { getValue(forKey: \.parts) } set { setValue(forKey: \.parts, to: newValue) } }
    var whole: Node? { get { getValue(forKey: \.whole) } set { setValue(forKey: \.whole, to: newValue) } }
    var peers: [Node] { get { getValue(forKey: \.peers) } set { setValue(forKey: \.peers, to: newValue) } }
    convenience init() { self.init(backingData: Node.createBackingData()) }
}

/// One to one.
final class Desk: PersistentModel {
    var persistentBackingData: any BackingData<Desk>
    init(backingData: any BackingData<Desk>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "user", keypath: \Desk.user, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var user: User? { get { getValue(forKey: \.user) } set { setValue(forKey: \.user, to: newValue) } }
    convenience init() { self.init(backingData: Desk.createBackingData()) }
}
final class User: PersistentModel {
    var persistentBackingData: any BackingData<User>
    init(backingData: any BackingData<User>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "desk", keypath: \User.desk, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var desk: Desk? { get { getValue(forKey: \.desk) } set { setValue(forKey: \.desk, to: newValue) } }
    convenience init() { self.init(backingData: User.createBackingData()) }
}

/// A warden may not go while a prisoner stays; a prison takes its prisoners with it; a log leaves them alone.
final class Warden: PersistentModel {
    var persistentBackingData: any BackingData<Warden>
    init(backingData: any BackingData<Warden>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "prisoners", keypath: \Warden.prisoners, defaultValue: [Prisoner](), metadata: Schema.Relationship(deleteRule: .deny))]
    }
    var prisoners: [Prisoner] { get { getValue(forKey: \.prisoners) } set { setValue(forKey: \.prisoners, to: newValue) } }
    convenience init() { self.init(backingData: Warden.createBackingData()) }
}
final class Prison: PersistentModel {
    var persistentBackingData: any BackingData<Prison>
    init(backingData: any BackingData<Prison>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "inmates", keypath: \Prison.inmates, defaultValue: [Prisoner](), metadata: Schema.Relationship(deleteRule: .cascade))]
    }
    var inmates: [Prisoner] { get { getValue(forKey: \.inmates) } set { setValue(forKey: \.inmates, to: newValue) } }
    convenience init() { self.init(backingData: Prison.createBackingData()) }
}
final class Log: PersistentModel {
    var persistentBackingData: any BackingData<Log>
    init(backingData: any BackingData<Log>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "entries", keypath: \Log.entries, defaultValue: [Prisoner](), metadata: Schema.Relationship(deleteRule: .noAction))]
    }
    var entries: [Prisoner] { get { getValue(forKey: \.entries) } set { setValue(forKey: \.entries, to: newValue) } }
    convenience init() { self.init(backingData: Log.createBackingData()) }
}
final class Prisoner: PersistentModel {
    var persistentBackingData: any BackingData<Prisoner>
    init(backingData: any BackingData<Prisoner>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "warden", keypath: \Prisoner.warden, defaultValue: nil, metadata: Schema.Relationship()),
         .init(name: "prison", keypath: \Prisoner.prison, defaultValue: nil, metadata: Schema.Relationship()),
         .init(name: "log", keypath: \Prisoner.log, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var warden: Warden? { get { getValue(forKey: \.warden) } set { setValue(forKey: \.warden, to: newValue) } }
    var prison: Prison? { get { getValue(forKey: \.prison) } set { setValue(forKey: \.prison, to: newValue) } }
    var log: Log? { get { getValue(forKey: \.log) } set { setValue(forKey: \.log, to: newValue) } }
    convenience init() { self.init(backingData: Prisoner.createBackingData()) }
}

/// One or two members, each of which must have a team.
final class Team: PersistentModel {
    var persistentBackingData: any BackingData<Team>
    init(backingData: any BackingData<Team>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "name", keypath: \Team.name, defaultValue: ""),
         .init(name: "members", keypath: \Team.members, defaultValue: [Member](),
               metadata: Schema.Relationship(minimumModelCount: 1, maximumModelCount: 2))]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var members: [Member] { get { getValue(forKey: \.members) } set { setValue(forKey: \.members, to: newValue) } }
    convenience init() { self.init(backingData: Team.createBackingData()) }
}
final class Member: PersistentModel {
    var persistentBackingData: any BackingData<Member>
    init(backingData: any BackingData<Member>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "number", keypath: \Member.number, defaultValue: 0),
         .init(name: "team", keypath: \Member.team, metadata: Schema.Relationship())]
    }
    var number: Int { get { getValue(forKey: \.number) } set { setValue(forKey: \.number, to: newValue) } }
    var team: Team { get { getValue(forKey: \.team) } set { setValue(forKey: \.team, to: newValue) } }
    convenience init(_ team: Team) {
        self.init(backingData: Member.createBackingData())
        self.team = team
    }
}

/// Relationships with nothing back.
final class Shelf: PersistentModel {
    var persistentBackingData: any BackingData<Shelf>
    init(backingData: any BackingData<Shelf>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "volumes", keypath: \Shelf.volumes, defaultValue: [Volume](), metadata: Schema.Relationship()),
         .init(name: "first", keypath: \Shelf.first, defaultValue: nil, metadata: Schema.Relationship()),
         .init(name: "kept", keypath: \Shelf.kept, defaultValue: [Volume](), metadata: Schema.Relationship(deleteRule: .deny))]
    }
    var volumes: [Volume] { get { getValue(forKey: \.volumes) } set { setValue(forKey: \.volumes, to: newValue) } }
    var kept: [Volume] { get { getValue(forKey: \.kept) } set { setValue(forKey: \.kept, to: newValue) } }
    var first: Volume? { get { getValue(forKey: \.first) } set { setValue(forKey: \.first, to: newValue) } }
    convenience init() { self.init(backingData: Shelf.createBackingData()) }
}
final class Volume: PersistentModel {
    var persistentBackingData: any BackingData<Volume>
    init(backingData: any BackingData<Volume>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [] }
    convenience init() { self.init(backingData: Volume.createBackingData()) }
}
final class Label: PersistentModel {
    var persistentBackingData: any BackingData<Label>
    init(backingData: any BackingData<Label>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "volume", keypath: \Label.volume, metadata: Schema.Relationship())]
    }
    var volume: Volume { get { getValue(forKey: \.volume) } set { setValue(forKey: \.volume, to: newValue) } }
    convenience init(_ volume: Volume) {
        self.init(backingData: Label.createBackingData())
        self.volume = volume
    }
}

/// A cascade with nothing back.
final class Bin: PersistentModel {
    var persistentBackingData: any BackingData<Bin>
    init(backingData: any BackingData<Bin>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "scraps", keypath: \Bin.scraps, defaultValue: [Volume](), metadata: Schema.Relationship(deleteRule: .cascade))]
    }
    var scraps: [Volume] { get { getValue(forKey: \.scraps) } set { setValue(forKey: \.scraps, to: newValue) } }
    convenience init() { self.init(backingData: Bin.createBackingData()) }
}
/// A required to-one that denies.
final class Seal: PersistentModel {
    var persistentBackingData: any BackingData<Seal>
    init(backingData: any BackingData<Seal>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "volume", keypath: \Seal.volume, metadata: Schema.Relationship(deleteRule: .deny))]
    }
    var volume: Volume { get { getValue(forKey: \.volume) } set { setValue(forKey: \.volume, to: newValue) } }
}
/// An Optional to-many that may not be empty.
final class Crate: PersistentModel {
    var persistentBackingData: any BackingData<Crate>
    init(backingData: any BackingData<Crate>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "items", keypath: \Crate.items, defaultValue: nil, metadata: Schema.Relationship(minimumModelCount: 1))]
    }
    var items: [Item]? { get { getValue(forKey: \.items) } set { setValue(forKey: \.items, to: newValue) } }
    convenience init() { self.init(backingData: Crate.createBackingData()) }
}
final class Item: PersistentModel {
    var persistentBackingData: any BackingData<Item>
    init(backingData: any BackingData<Item>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "crate", keypath: \Item.crate, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var crate: Crate? { get { getValue(forKey: \.crate) } set { setValue(forKey: \.crate, to: newValue) } }
    convenience init() { self.init(backingData: Item.createBackingData()) }
}

func memory() throws -> ModelContainer {
    try ModelContainer(for: Schema([Author.self, Node.self, Desk.self, Warden.self, Prison.self, Log.self, Team.self, Shelf.self, Label.self,
                                   Bin.self, Seal.self, Crate.self]),
                       configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
}
/// Saves rows that name each other by the given temporary identifiers, and gives the identifiers the store chose.
func save(_ container: ModelContainer, _ rows: [(PersistentIdentifier, [String: StoredValue])]) throws -> [PersistentIdentifier] {
    let store = container.datastoresByIdentifier.values.first as! DefaultStore
    let inserted = rows.map { DefaultSnapshot(persistentIdentifier: $0.0, values: $0.1) }
    let saved = try store.save(DataStoreSaveChangesRequest(inserted: inserted, updated: [], deleted: [], editingState: EditingState()))
    return rows.map { saved.remappedIdentifiers[$0.0]! }
}
func temporary(_ entity: String) -> PersistentIdentifier { .temporary(entityName: entity) }

func same(_ models: [any PersistentModel], _ expected: [any PersistentModel]) -> Bool {
    Set(models.map { ObjectIdentifier($0) }) == Set(expected.map { ObjectIdentifier($0) }) && models.count == expected.count
}
func host(_ model: some PersistentModel) -> AnyObject? { (model.persistentBackingData as? any HostedBackingData)?.host }
final class Flag: @unchecked Sendable { var fired = false }

func inverses() throws {
    let context = ModelContext(try memory())
    let ada = Author(), bob = Author(), book = Book()
    context.insert(ada)
    context.insert(bob)
    context.insert(book)
    let flag = Flag()
    withObservationTracking { _ = ada.books } onChange: { flag.fired = true }
    book.author = ada
    check(same(ada.books, [book]), "setting a to-one fills the to-many back")
    check(flag.fired && ada.booksSets == 1, "through the model, so observation fires on that side")
    book.author = ada
    check(same(ada.books, [book]) && ada.booksSets == 1, "setting it again changes nothing there")
    bob.books = [book]
    check(book.author === bob && ada.books.isEmpty, "adding to another to-many moves the model")
    bob.books = []
    check(book.author == nil, "removing from a to-many empties the to-one back")
    book.author = ada
    book.author = nil
    check(ada.books.isEmpty, "emptying a to-one removes from the to-many back")

    let left = Desk(), right = Desk(), one = User(), two = User()
    context.insert(left)
    context.insert(right)
    context.insert(one)
    context.insert(two)
    left.user = one
    check(one.desk === left, "one to one sets the other side")
    right.user = one
    check(one.desk === right && left.user == nil, "and the former partner lets go")
    two.desk = right
    check(right.user === two && one.desk == nil, "from either side")

    let first = Node(), second = Node()
    context.insert(first)
    context.insert(second)
    first.peers = [second]
    check(same(second.peers, [first]), "a many to many relationship has both sides")
    first.peers.append(first)
    check(same(first.peers, [second, first]), "a model can relate to itself")
    first.peers = []
    check(second.peers.isEmpty && first.peers.isEmpty, "and lets go of both sides")

    let graph = ModelContext(try memory())
    let author = Author(), rival = Author(), shared = Book()
    author.books = [shared]
    rival.books = [shared]
    check(shared.author == nil, "models no context holds keep the one side they were given")
    graph.insert(author)
    graph.insert(rival)
    let owner = shared.author
    check(owner != nil && same(owner!.books, [shared]) && author.books.count + rival.books.count == 1,
          "inserting links them, and of two claims one stays on both sides")
    let late = Book()
    late.author = author
    graph.insert(late)
    check(author.books.contains(late), "an inserted model is added to the other side")
}

func stored() throws {
    let container = try memory()
    let ids = [temporary("Author"), temporary("Book"), temporary("Book"), temporary("Author")]
    let saved = try save(container, [(ids[0], ["name": .string("Ada"), "books": .refs([ids[1], ids[2]])]),
                                     (ids[1], ["author": .ref(ids[0])]), (ids[2], ["author": .ref(ids[0])]),
                                     (ids[3], ["name": .string("Bob"), "books": .refs([])])])
    let context = ModelContext(container)
    let ada = context.model(for: saved[0]) as! Author
    ada.books = []
    let first = context.model(for: saved[1]) as! Book, second = context.model(for: saved[2]) as! Book
    check(first.author == nil && second.author == nil, "models not yet read lose their side too")
    check(same(context.changedModelsArray, [ada, first, second]), "and are changed")
    context.rollback()
    check(same(ada.books, [first, second]) && first.author === ada && second.author === ada, "rollback restores both sides")

    let bob = context.model(for: saved[3]) as! Author
    first.author = bob
    check(same(ada.books, [second]) && same(bob.books, [first]), "moving a stored model updates both owners")
    check(same(context.changedModelsArray, [ada, bob, first]), "which are changed")
    context.rollback()

    context.delete(ada)
    check(first.author === ada && same(ada.books, [first, second]), "delete alone leaves the relationships")
    let emptied = ada.booksSets
    context.processPendingChanges()
    check(first.author == nil && second.author == nil && ada.books.isEmpty, "nullify empties both sides")
    check(ada.booksSets == emptied + 1, "writing the owner's side once")
    check(same(context.changedModelsArray, [first, second]) && same(context.deletedModelsArray, [ada]), "nothing else is deleted")
    check(context.state.violations.isEmpty, "and nothing is refused")
    let sets = (first.authorSets, ada.booksSets)
    context.processPendingChanges()
    check(first.authorSets == sets.0 && ada.booksSets == sets.1, "a second call changes nothing")
    context.rollback()
    check(first.author === ada && same(ada.books, [first, second]) && !context.hasChanges, "rollback restores what the rules emptied")

    context.delete(ada)
    context.insert(ada)
    context.processPendingChanges()
    check(first.author === ada && !context.hasChanges, "a delete taken back applies no rule")
}

func cascading() throws {
    let container = try memory()
    let ids = [temporary("Node"), temporary("Node"), temporary("Node")]
    func row(_ parts: [PersistentIdentifier], _ whole: PersistentIdentifier?) -> [String: StoredValue] {
        ["parts": .refs(parts), "whole": .ref(whole), "peers": .refs([])]
    }
    let saved = try save(container, [(ids[0], row([ids[1]], nil)), (ids[1], row([ids[2]], ids[0])), (ids[2], row([], ids[1]))])
    let context = ModelContext(container)
    let root = context.model(for: saved[0]) as! Node
    context.delete(root)
    check(context.deletedModelsArray.count == 1, "delete takes one model")
    context.processPendingChanges()
    let all = saved.map { context.model(for: $0) as! Node }
    check(same(context.deletedModelsArray, all), "cascade goes on through models it has to read")
    context.rollback()
    check(!context.hasChanges && same(all[0].parts, [all[1]]) && all[2].whole === all[1], "rollback restores the tree")

    let added = Node()
    all[2].parts = [added]
    context.delete(all[0])
    context.processPendingChanges()
    check(same(context.deletedModelsArray, all), "cascade takes the saved parts")
    check(context.insertedModelsArray.isEmpty && host(added) == nil, "and drops an unsaved one")
    check(all[2].parts.isEmpty, "which no relationship names any more")
    context.rollback()

    let a = Node(), b = Node(), alone = Node()
    context.insert(a)
    context.insert(alone)
    a.parts = [b]
    b.parts = [a]
    alone.parts = [alone]
    context.delete(a)
    context.delete(alone)
    context.processPendingChanges()
    check(context.insertedModelsArray.isEmpty && host(b) == nil, "a cascade through a cycle, or onto itself, ends")
    context.rollback()

    let dropped = Node()
    context.insert(dropped)
    dropped.parts = [all[2]]
    context.delete(dropped)
    context.processPendingChanges()
    check(same(context.deletedModelsArray, [all[2]]), "a dropped insert's cascade reaches a saved model")
    context.rollback()

    let old = Node(), new = Node()
    context.insert(old)
    context.insert(new)
    all[2].whole = old
    context.delete(old)
    all[2].whole = new
    context.processPendingChanges()
    check(context.deletedModelsArray.isEmpty && all[2].whole === new, "but not one that has moved away since")
}

func moving() throws {
    let container = try memory()
    let first = ModelContext(container), second = ModelContext(container)
    let moved = Node(), part = Node()
    first.insert(moved)
    first.delete(moved)
    second.insert(moved)
    moved.parts = [part]
    first.processPendingChanges()
    check(host(part) === second && same(moved.parts, [part]) && second.deletedModelsArray.isEmpty,
          "no rule of a dropped insert reaches the context that has it now")

    let bin = Bin(), scrap = Volume()
    bin.scraps = [scrap]
    first.insert(bin)
    first.delete(scrap)
    second.insert(scrap)
    first.delete(bin)
    first.processPendingChanges()
    check(host(scrap) === second && second.insertedModelsArray.count == 3, "nor does a cascade follow a model that went to another context")
}

func returning() throws {
    let container = try memory()
    let first = ModelContext(container), second = ModelContext(container)
    let bin = Bin(), scrap = Volume()
    first.insert(bin)
    first.delete(bin)
    second.insert(bin)
    bin.scraps = [scrap]
    second.delete(scrap)
    first.insert(scrap)
    first.processPendingChanges()
    check(first.insertedModelsArray.contains { $0 === scrap }, "a dropped insert that is elsewhere now applies no rule here")
}

func denying() throws {
    let container = try memory()
    let ids = [temporary("Warden"), temporary("Prison"), temporary("Log"), temporary("Prisoner")]
    let saved = try save(container, [(ids[0], ["prisoners": .refs([ids[3]])]), (ids[1], ["inmates": .refs([ids[3]])]),
                                     (ids[2], ["entries": .refs([ids[3]])]),
                                     (ids[3], ["warden": .ref(ids[0]), "prison": .ref(ids[1]), "log": .ref(ids[2])])])
    let context = ModelContext(container)
    let warden = context.model(for: saved[0]) as! Warden
    let prisoner = context.model(for: saved[3]) as! Prisoner
    context.delete(warden)
    context.processPendingChanges()
    check(context.state.violations == ["Warden.prisoners denies the delete"], "deny is noted for the save")
    check(same(warden.prisoners, [prisoner]) && prisoner.warden === warden && context.deletedModelsArray.count == 1, "and changes nothing")
    context.delete(context.model(for: saved[1]) as! Prison)
    context.processPendingChanges()
    check(context.state.violations.isEmpty && context.deletedModelsArray.count == 3, "a cascade that takes the prisoner lifts it")
    context.rollback()
    context.delete(warden)
    context.processPendingChanges()
    context.rollback()
    check(context.state.violations.isEmpty, "rollback forgets it")

    let log = context.model(for: saved[2]) as! Log
    context.delete(log)
    context.processPendingChanges()
    check(prisoner.log === log && same(log.entries, [prisoner]) && context.deletedModelsArray.count == 1
          && context.changedModelsArray.isEmpty && context.state.violations.isEmpty, "no action leaves both sides")
    context.rollback()

    let new = Warden(), kept = Prisoner()
    context.insert(new)
    new.prisoners = [kept]
    context.delete(new)
    context.processPendingChanges()
    check(context.state.violations.isEmpty && kept.warden == nil, "a dropped insert denies nothing and is let go")
    context.rollback()

    // With nothing back, a deleted destination stays in the list and no longer counts.
    let volume = temporary("Volume")
    let shelved = try save(container, [(temporary("Shelf"), ["volumes": .refs([]), "first": .ref(nil), "kept": .refs([volume])]), (volume, [:])])
    context.delete(context.model(for: shelved[0]) as! Shelf)
    context.processPendingChanges()
    check(context.state.violations == ["Shelf.kept denies the delete"], "deny needs no relationship back")
    context.delete(context.model(for: shelved[1]) as! Volume)
    context.processPendingChanges()
    check(context.state.violations.isEmpty, "and is lifted when the destination goes too")
    context.rollback()

    context.delete(warden)
    context.processPendingChanges()
    context.reset()
    check(context.state.violations.isEmpty && !context.hasChanges, "reset after processing forgets everything")

    let sealed = temporary("Volume")
    let seals = try save(container, [(temporary("Seal"), ["volume": .ref(sealed)]), (sealed, [:])])
    let sealing = ModelContext(container)
    let seal = sealing.model(for: seals[0]) as! Seal, unsaved = Volume()
    seal.volume = unsaved
    sealing.delete(unsaved)
    sealing.delete(seal)
    sealing.processPendingChanges()
    check(sealing.state.violations.isEmpty, "a dropped insert is nothing to deny for")
}

func counting() throws {
    let context = ModelContext(try memory())
    let team = Team()
    context.insert(team)
    context.processPendingChanges()
    check(context.state.violations == ["Team.members holds fewer than 1"], "a new model must hold the least count")
    let members = [Member(team), Member(team), Member(team)]
    context.insert(members[0])
    context.insert(members[1])
    context.processPendingChanges()
    check(context.state.violations.isEmpty, "two members are allowed")
    context.insert(members[2])
    context.processPendingChanges()
    check(context.state.violations == ["Team.members holds more than 2"], "three are not")

    let container = try memory()
    let empty = try save(container, [(temporary("Team"), ["name": .string("old"), "members": .refs([])])])
    let reading = ModelContext(container)
    (reading.model(for: empty[0]) as! Team).name = "new"
    reading.processPendingChanges()
    check(reading.state.violations.isEmpty, "a to-many nobody changed is not counted")

    let packing = ModelContext(try memory())
    let crate = Crate(), item = Item()
    packing.insert(crate)
    packing.processPendingChanges()
    check(packing.state.violations == ["Crate.items holds fewer than 1"], "a nil collection counts as empty")
    packing.insert(item)
    item.crate = crate
    packing.processPendingChanges()
    check(crate.items?.count == 1 && packing.state.violations.isEmpty, "the other side fills a nil collection")
}

func requiring() throws {
    let container = try memory()
    let ids = [temporary("Team"), temporary("Member"), temporary("Team")]
    let saved = try save(container, [(ids[0], ["name": .string("a"), "members": .refs([ids[1]])]), (ids[1], ["number": .int(0), "team": .ref(ids[0])]),
                                     (ids[2], ["name": .string("b"), "members": .refs([])])])
    let context = ModelContext(container)
    let team = context.model(for: saved[0]) as! Team, other = context.model(for: saved[2]) as! Team
    let member = context.model(for: saved[1]) as! Member
    team.members = []
    check(member.team === team && context.changedModelsArray.contains { $0 === member }, "a required to-one keeps its value, and is noted")
    context.processPendingChanges()
    check(context.state.violations.contains("Member.team is required"), "as emptied")
    member.team = other
    context.processPendingChanges()
    check(!context.state.violations.contains("Member.team is required") && same(other.members, [member]), "until it is given another")
    context.rollback()

    context.delete(team)
    context.processPendingChanges()
    check(context.state.violations == ["Member.team is required"] && member.team === team && same(team.members, [member]),
          "deleting the target of one is refused too")
    context.delete(member)
    context.processPendingChanges()
    check(context.state.violations.isEmpty, "not when its holder goes as well")
    context.rollback()

    team.members = []
    context.delete(member)
    context.insert(member)
    context.processPendingChanges()
    check(context.state.violations.contains("Member.team is required"), "deleting and inserting its holder does not forget it")
    context.rollback()

    // Nobody holds these teams, so one may be made where another was.
    var rows: [(PersistentIdentifier, [String: StoredValue])] = []
    for _ in 0 ..< 60 {
        let team = temporary("Team"), member = temporary("Member")
        rows += [(team, ["name": .string("t"), "members": .refs([member])]), (member, ["number": .int(0), "team": .ref(team)])]
    }
    let many = ModelContext(container)
    let members = try save(container, rows).map { many.model(for: $0) }.compactMap { $0 as? Member }
    for member in members { member.number = 1 }
    many.processPendingChanges()
    check(members.count == 60 && many.changedModelsArray.count == 60 && many.state.violations.isEmpty, "members of teams nobody holds")

    let unset = ModelContext(container)
    unset.insert(Member(backingData: Member.createBackingData()))
    unset.processPendingChanges()
    check(unset.state.violations == ["Member.team is required"], "one that was never set is refused")

    let volume = Volume(), label = Label(volume)
    context.insert(label)
    context.delete(volume)
    context.processPendingChanges()
    check(context.state.violations == ["Label.volume is required"] && context.insertedModelsArray.count == 1,
          "nor can one name a dropped insert")
}

func dropping() throws {
    let context = ModelContext(try memory())
    let shelf = Shelf(), volume = Volume(), other = Volume()
    shelf.volumes = [volume, other]
    shelf.first = volume
    context.insert(shelf)
    context.delete(volume)
    check(shelf.volumes.count == 2, "delete alone leaves a dropped insert where it was")
    context.processPendingChanges()
    check(same(shelf.volumes, [other]) && shelf.first == nil, "then it is taken out of every relationship that names it")
    check(same(context.insertedModelsArray, [shelf, other]) && context.state.violations.isEmpty, "and stays dropped")

    context.delete(other)
    context.insert(other)
    context.processPendingChanges()
    check(same(shelf.volumes, [other]), "one inserted again in time stays")
}

func observing() throws {
    let container = try memory()
    let ids = [temporary("Author"), temporary("Book")]
    let saved = try save(container, [(ids[0], ["name": .string("Ada"), "books": .refs([ids[1]])]), (ids[1], ["author": .ref(ids[0])])])
    let context = ModelContext(container)
    let author = context.model(for: saved[0]) as! Author, root = Node(), part = Node()
    context.insert(root)
    root.parts = [part]
    context.delete(author)
    nonisolated(unsafe) let watching = context
    nonisolated(unsafe) let doomed = root
    withObservationTracking { _ = author.books } onChange: { watching.delete(doomed) }
    context.processPendingChanges()
    check(context.insertedModelsArray.isEmpty && host(part) == nil, "a model an observer deletes meanwhile gets its rules too")

    let kept = Author(), book = Book(), again = ModelContext(container)
    kept.books = [book]
    again.insert(kept)
    again.delete(kept)
    again.processPendingChanges()
    check(same(kept.books, [book]) && book.author == nil, "a dropped insert keeps its own values")

    try meanwhile("rollback") { context, _ in context.rollback() }
    try meanwhile("insert") { context, other in context.insert(other) }

    // An observer of the other side sets another property while that side is being written.
    let writing = ModelContext(container)
    let ada = writing.model(for: saved[0]) as! Author
    let loose = Book()
    writing.insert(loose)
    nonisolated(unsafe) let renamed = ada
    withObservationTracking { _ = ada.books } onChange: { renamed.name = "Grace" }
    loose.author = ada
    check(ada.name == "Grace" && (ada.persistentBackingData as! ModelBackingData<Author>).changed.contains("name"),
          "what an observer sets meanwhile is a change")
    writing.rollback()
    check(ada.name == "Ada", "which rollback takes back")
}

/// Two deleted authors, where the rules of the first run an observer that takes the other's delete back.
func meanwhile(_ label: String, _ takeBack: @escaping @Sendable (ModelContext, Author) -> Void) throws {
    let container = try memory()
    let ids = [temporary("Author"), temporary("Book"), temporary("Author"), temporary("Book")]
    let saved = try save(container, [(ids[0], ["name": .string("a"), "books": .refs([ids[1]])]), (ids[1], ["author": .ref(ids[0])]),
                                     (ids[2], ["name": .string("b"), "books": .refs([ids[3]])]), (ids[3], ["author": .ref(ids[2])])])
    let context = ModelContext(container)
    let authors = [context.model(for: saved[0]) as! Author, context.model(for: saved[2]) as! Author]
    let books = authors.map { $0.books }
    let first = Flag()
    for (index, author) in authors.enumerated() {
        context.delete(author)
        nonisolated(unsafe) let watching = context
        nonisolated(unsafe) let other = authors[1 - index]
        withObservationTracking { _ = author.books } onChange: {
            if !first.fired {
                first.fired = true
                takeBack(watching, other)
            }
        }
    }
    context.processPendingChanges()
    check(authors.filter { !$0.books.isEmpty }.count == 1, "a delete taken back by \(label) applies no rule")
    withExtendedLifetime(books) {}
}

/// As above, but the deletion of a third author then has the other deleted again.
func deletedAgain() throws {
    let container = try memory()
    let ids = (0 ..< 3).map { _ in (temporary("Author"), temporary("Book")) }
    let saved = try save(container, ids.flatMap { [($0.0, ["name": .string("a"), "books": .refs([$0.1])]), ($0.1, ["author": .ref($0.0)])] })
    let context = ModelContext(container)
    let authors = [0, 2, 4].map { context.model(for: saved[$0]) as! Author }
    let books = authors.map { $0.books }
    let first = Flag()
    nonisolated(unsafe) let watching = context
    nonisolated(unsafe) let third = authors[2]
    nonisolated(unsafe) var takenBack: Author?
    for (index, author) in authors[..<2].enumerated() {
        context.delete(author)
        nonisolated(unsafe) let other = authors[1 - index]
        withObservationTracking { _ = author.books } onChange: {
            if first.fired { return }
            first.fired = true
            takenBack = other
            watching.insert(other)
            watching.delete(third)
        }
    }
    withObservationTracking { _ = third.books } onChange: { watching.delete(takenBack!) }
    context.processPendingChanges()
    check(context.deletedModelsArray.count == 3 && authors.allSatisfy { $0.books.isEmpty }, "one deleted again after that gets its rules")
    withExtendedLifetime(books) {}
}

do {
    try inverses()
    try stored()
    try cascading()
    try moving()
    try returning()
    try denying()
    try counting()
    try requiring()
    try dropping()
    try observing()
    try deletedAgain()
} catch {
    check(false, "unexpected error: \(error)")
}
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
