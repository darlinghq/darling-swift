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

do {
    try inverses()
    try stored()
} catch {
    check(false, "unexpected error: \(error)")
}
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
