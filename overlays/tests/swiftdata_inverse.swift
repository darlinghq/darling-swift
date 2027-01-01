// SPDX-License-Identifier: Apache-2.0
// SwiftData: DefaultStore keeps declared inverses right when it merges rows, as macOS 26 does (PROBES.md, P37). Uses the
// -enable-testing build. Marker: SWIFTOVL-SWIFTDATA-4A9D
import Darwin
import Foundation
@testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-4A9D"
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
        [.init(name: "key", keypath: \Person.key, defaultValue: 0, metadata: Schema.Attribute(.unique)),
         .init(name: "tag", keypath: \Person.tag, defaultValue: nil, metadata: Schema.Attribute(.unique)),
         .init(name: "pass", keypath: \Person.pass, defaultValue: nil, metadata: Schema.Relationship(inverse: \Pass.holder)),
         .init(name: "club", keypath: \Person.club, defaultValue: nil, metadata: Schema.Relationship()),
         .init(name: "liked", keypath: \Person.liked, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var key: Int { get { getValue(forKey: \.key) } set { setValue(forKey: \.key, to: newValue) } }
    var tag: Int? { get { getValue(forKey: \.tag) } set { setValue(forKey: \.tag, to: newValue) } }
    var pass: Pass? { get { getValue(forKey: \.pass) } set { setValue(forKey: \.pass, to: newValue) } }
    var club: Club? { get { getValue(forKey: \.club) } set { setValue(forKey: \.club, to: newValue) } }
    var liked: Club? { get { getValue(forKey: \.liked) } set { setValue(forKey: \.liked, to: newValue) } }
}
final class Pass: PersistentModel {
    var persistentBackingData: any BackingData<Pass>
    init(backingData: any BackingData<Pass>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "holder", keypath: \Pass.holder, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var holder: Person? { get { getValue(forKey: \.holder) } set { setValue(forKey: \.holder, to: newValue) } }
}
/// The to-many side declares the inverse; `liked` has none anywhere.
final class Club: PersistentModel {
    var persistentBackingData: any BackingData<Club>
    init(backingData: any BackingData<Club>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "members", keypath: \Club.members, defaultValue: nil, metadata: Schema.Relationship(inverse: \Person.club))]
    }
    var members: [Person]? { get { getValue(forKey: \.members) } set { setValue(forKey: \.members, to: newValue) } }
}

/// One relationship each way and no inverse declared.
final class Leaf: PersistentModel {
    var persistentBackingData: any BackingData<Leaf>
    init(backingData: any BackingData<Leaf>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "key", keypath: \Leaf.key, defaultValue: 0, metadata: Schema.Attribute(.unique)),
         .init(name: "tree", keypath: \Leaf.tree, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var key: Int { get { getValue(forKey: \.key) } set { setValue(forKey: \.key, to: newValue) } }
    var tree: Tree? { get { getValue(forKey: \.tree) } set { setValue(forKey: \.tree, to: newValue) } }
}
final class Tree: PersistentModel {
    var persistentBackingData: any BackingData<Tree>
    init(backingData: any BackingData<Tree>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "leaves", keypath: \Tree.leaves, defaultValue: [Leaf](), metadata: Schema.Relationship())]
    }
    var leaves: [Leaf] { get { getValue(forKey: \.leaves) } set { setValue(forKey: \.leaves, to: newValue) } }
}

/// Nothing to infer: two candidates back from `Stem`, and `next` stays within one entity.
final class Bud: PersistentModel {
    var persistentBackingData: any BackingData<Bud>
    init(backingData: any BackingData<Bud>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "key", keypath: \Bud.key, defaultValue: 0, metadata: Schema.Attribute(.unique)),
         .init(name: "stem", keypath: \Bud.stem, defaultValue: nil, metadata: Schema.Relationship()),
         .init(name: "next", keypath: \Bud.next, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var key: Int { get { getValue(forKey: \.key) } set { setValue(forKey: \.key, to: newValue) } }
    var stem: Stem? { get { getValue(forKey: \.stem) } set { setValue(forKey: \.stem, to: newValue) } }
    var next: Bud? { get { getValue(forKey: \.next) } set { setValue(forKey: \.next, to: newValue) } }
}
final class Stem: PersistentModel {
    var persistentBackingData: any BackingData<Stem>
    init(backingData: any BackingData<Stem>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "left", keypath: \Stem.left, defaultValue: [Bud](), metadata: Schema.Relationship()),
         .init(name: "right", keypath: \Stem.right, defaultValue: [Bud](), metadata: Schema.Relationship())]
    }
    var left: [Bud] { get { getValue(forKey: \.left) } set { setValue(forKey: \.left, to: newValue) } }
    var right: [Bud] { get { getValue(forKey: \.right) } set { setValue(forKey: \.right, to: newValue) } }
}

let state = EditingState()
let store = try DefaultStore(ModelConfiguration(schema: Schema([Person.self, Pass.self, Club.self, Leaf.self, Tree.self, Bud.self, Stem.self]), isStoredInMemoryOnly: true))
@discardableResult
func save(_ inserted: [DefaultSnapshot] = [], updated: [DefaultSnapshot] = []) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
    try store.save(DataStoreSaveChangesRequest(inserted: inserted, updated: updated, deleted: [], editingState: state))
}
func row(_ id: PersistentIdentifier) -> DefaultSnapshot { try! store.cachedSnapshots(for: [id], editingState: state)[id]! }
func edited(_ id: PersistentIdentifier, _ values: [String: StoredValue]) -> DefaultSnapshot {
    DefaultSnapshot(persistentIdentifier: id, values: row(id).values.merging(values) { $1 })
}
func new(_ entity: String, _ values: [String: StoredValue]) -> DefaultSnapshot {
    DefaultSnapshot(persistentIdentifier: .temporary(entityName: entity), values: values)
}
func person(_ key: Int, pass: PersistentIdentifier? = nil, club: PersistentIdentifier? = nil, liked: PersistentIdentifier? = nil) -> DefaultSnapshot {
    new("Person", ["key": .int(Int64(key)), "pass": .ref(pass), "club": .ref(club), "liked": .ref(liked)])
}
func pass() -> DefaultSnapshot { new("Pass", ["holder": .ref(nil)]) }
func club() -> DefaultSnapshot { new("Club", ["members": .ref(nil)]) }
/// Saves rows and returns their permanent identifiers, in order.
func add(_ rows: [DefaultSnapshot]) throws -> [PersistentIdentifier] {
    let result = try save(rows)
    return rows.map { result.remappedIdentifiers[$0.persistentIdentifier]! }
}
/// A person and a pass pointing at each other, as a context would send them.
func holding(_ key: Int) throws -> (person: PersistentIdentifier, pass: PersistentIdentifier) {
    let card = pass()
    let owner = person(key, pass: card.persistentIdentifier)
    let ids = try add([owner, DefaultSnapshot(persistentIdentifier: card.persistentIdentifier, values: ["holder": .ref(owner.persistentIdentifier)])])
    return (ids[0], ids[1])
}

// One to one: an upsert replaces a to-one.
let first = try holding(1)
let card = try add([pass()])[0]
let result = try save([person(1, pass: card)])
check(row(first.person).values["pass"] == .ref(card) && row(card).values["holder"] == .ref(first.person), "the new target points at the row")
check(row(first.pass).values["holder"] == .ref(nil), "the old target no longer does")
check(Set(result.snapshotsToReregister.keys) == [first.person, first.pass, card], "the row and both targets are to be reregistered")
// The new target already has a partner.
let second = try holding(2)
let taken = try save([person(1, pass: second.pass)])
check(row(second.person).values["pass"] == .ref(nil) && row(second.pass).values["holder"] == .ref(first.person), "a taken target leaves its former partner")
check(row(card).values["holder"] == .ref(nil) && taken.snapshotsToReregister[second.person] != nil, "and the former partner is to be reregistered")
// An updated duplicate hands its to-one over, or clears the holder's.
let third = try holding(3)
try save(updated: [edited(third.person, ["key": .int(1)])])
check(row(first.person).values["pass"] == .ref(third.pass) && row(third.pass).values["holder"] == .ref(first.person), "a merge moves the to-one and its inverse")
check(row(second.pass).values["holder"] == .ref(nil), "a merge clears the replaced target's inverse")

// One to many, declared on the to-many side.
let clubs = try add([club(), club(), club()])
let member = try add([person(10, club: clubs[0])])[0]
try save(updated: [edited(clubs[0], ["members": .refs([member])])])
try save([person(10, club: clubs[1])])
check(row(clubs[0]).values["members"] == .refs([]), "an overwritten to-one leaves the old list")
check(row(clubs[1]).values["members"] == .refs([member]), "and joins the new one, also a nil list")
try save([person(10, club: clubs[1])])
check(row(clubs[1]).values["members"] == .refs([member]), "once")
let joiner = try add([person(12)])[0]
try save([person(12, club: clubs[1])])
check(row(clubs[1]).values["members"] == .refs([member, joiner]), "a list with members gains the new one at its end")
try save([person(12, club: clubs[0])])
check(row(clubs[1]).values["members"] == .refs([member]), "and only that one leaves again")
try save([person(12, club: clubs[2])])
try save([person(12)])
// The updated row's to-one wins over the holder's, so the moving row must not stay listed where it was.
let mover = try add([person(11, club: clubs[2])])[0]
try save(updated: [edited(clubs[2], ["members": .refs([mover])])])
try save(updated: [edited(mover, ["key": .int(10)])])
check(row(member).values["club"] == .ref(clubs[2]) && row(clubs[2]).values["members"] == .refs([member]), "a merged row is listed once, as the holder")
check(row(clubs[1]).values["members"] == .refs([]), "the holder left its old list")

// A row that moves onto the value of an already merged row hands its members on, but not its to-ones, so it leaves their lists.
let kept = try add([person(20)])[0]
let gone = try add([person(21)])[0]
let late = try add([person(22, club: clubs[0])])[0]
try save(updated: [edited(clubs[0], ["members": .refs([late])]), edited(gone, ["tag": .int(5)])])
try save(updated: [edited(gone, ["key": .int(20)]), edited(late, ["tag": .int(5)])])
check(row(kept).values["club"] == .ref(nil) && row(clubs[0]).values["members"] == .refs([]), "a row merged without handing over leaves its list")

// No inverse declared: only the to-one changes.
try save([person(10, liked: clubs[0])])
check(row(member).values["liked"] == .ref(clubs[0]) && row(clubs[0]).values["members"] == .refs([]), "without a declared inverse nothing else changes")

// Rows merged in one save land in an inverse list in key order, every time.
let hall = try add([club()])[0]
let guests = try add((30..<38).map { person($0) })
try save((30..<38).reversed().map { person($0, club: hall) })
check(row(hall).values["members"] == .refs(guests), "in key order")

// The one relationship each way is maintained although nobody declared it.
func leaf(_ tree: PersistentIdentifier?) -> DefaultSnapshot { new("Leaf", ["key": .int(1), "tree": .ref(tree)]) }
let tree = try add([new("Tree", ["leaves": .refs([])])])[0]
let green = try add([leaf(tree)])[0]
try save(updated: [edited(tree, ["leaves": .refs([green])])])
try save([leaf(nil)])
check(row(tree).values["leaves"] == .refs([]), "an inferred inverse follows an upsert")
try save([leaf(tree)])
check(row(tree).values["leaves"] == .refs([green]), "both ways")

let stem = try add([new("Stem", ["left": .refs([]), "right": .refs([])])])[0]
let other = try add([new("Bud", ["key": .int(2), "stem": .ref(nil), "next": .ref(nil)])])[0]
let bud = try add([new("Bud", ["key": .int(1), "stem": .ref(nil), "next": .ref(nil)])])[0]
try save([new("Bud", ["key": .int(1), "stem": .ref(stem), "next": .ref(other)])])
check(row(bud).values["stem"] == .ref(stem) && row(stem).values["left"] == .refs([]) && row(stem).values["right"] == .refs([]), "two candidates: nothing inferred")
check(row(other).values["next"] == .ref(nil), "nothing inferred within one entity")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
