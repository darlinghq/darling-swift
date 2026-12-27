// SPDX-License-Identifier: Apache-2.0
// SwiftData: DefaultStore.fetch, driven through the internal request initializers, so this uses the -enable-testing build.
// Predicates are written through the builders #Predicate expands to (tests/predicate.swift).
// Marker: SWIFTOVL-SWIFTDATA-9A4F
import Darwin
import Foundation
@testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-9A4F"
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
            .init(name: "nick", keypath: \Person.nick, defaultValue: nil),
            .init(name: "age", keypath: \Person.age, defaultValue: nil),
            .init(name: "friend", keypath: \Person.friend, defaultValue: nil, metadata: Schema.Relationship()),
            .init(name: "others", keypath: \Person.others, defaultValue: [Person](), metadata: Schema.Relationship()),
        ]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var nick: String? { get { getValue(forKey: \.nick) } set { setValue(forKey: \.nick, to: newValue) } }
    var age: Int? { get { getValue(forKey: \.age) } set { setValue(forKey: \.age, to: newValue) } }
    var friend: Person? { get { getValue(forKey: \.friend) } set { setValue(forKey: \.friend, to: newValue) } }
    var others: [Person] { get { getValue(forKey: \.others) } set { setValue(forKey: \.others, to: newValue) } }
}

final class Stranger: PersistentModel {
    var persistentBackingData: any BackingData<Stranger>
    init(backingData: any BackingData<Stranger>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [] }
}

let schema = Schema([Person.self])
let store = try DefaultStore(ModelConfiguration("mem", schema: schema, isStoredInMemoryOnly: true))
let state = EditingState()

func person(_ name: String, nick: String? = nil, age: Int? = nil) -> Person {
    let result = Person(backingData: Person.createBackingData())
    result.name = name
    result.nick = nick
    result.age = age
    return result
}
/// Saves the models in one request and returns their permanent identifiers.
@discardableResult
func insert(_ models: [Person]) throws -> [PersistentIdentifier] {
    let temporary = models.map { $0.persistentModelID }
    let snapshots = models.map { model in
        var related: [PersistentIdentifier: any BackingData] = [:]
        return DefaultSnapshot(from: model.persistentBackingData, relatedBackingDatas: &related)
    }
    let result = try store.save(DataStoreSaveChangesRequest(inserted: snapshots, updated: [], deleted: [], editingState: state))
    return temporary.map { result.remappedIdentifiers[$0]! }
}
func fetch(_ descriptor: FetchDescriptor<Person>) throws -> [DefaultSnapshot] {
    try store.fetch(DataStoreFetchRequest(editingState: state, descriptor: descriptor)).fetchedSnapshots
}
func names(_ rows: [DefaultSnapshot]) -> String {
    rows.map { row in if case .string(let name)? = row.values["name"] { return name } else { return "?" } }.joined(separator: ",")
}
func names(_ descriptor: FetchDescriptor<Person>) -> String {
    do { return names(try fetch(descriptor)) } catch { return "threw \(error)" }
}
func matching(_ predicate: Predicate<Person>) -> String { names(FetchDescriptor<Person>(predicate: predicate)) }
func sorted(_ sorts: [SortDescriptor<Person>]) -> String { names(FetchDescriptor<Person>(sortBy: sorts)) }
func expect(_ got: String, _ wanted: String, _ label: String) {
    check(got == wanted, got == wanted ? label : "\(label): got \(got), wanted \(wanted)")
}

typealias E = PredicateExpressions

check(names(FetchDescriptor<Person>()) == "", "an empty store gives nothing")

// Saved one by one, so the base order is the save order.
let amy = person("amy", nick: "ace", age: 30)
let amyID = try insert([amy])[0]
let bob = person("bob", age: 20)
bob.friend = Person(backingData: ModelBackingData<Person>(baseline: [:], modelID: amyID, host: nil))
let bobID = try insert([bob])[0]
let cal = person("cal", nick: "cc")
cal.friend = Person(backingData: ModelBackingData<Person>(baseline: [:], modelID: bobID, host: nil))
cal.others = [amyID, bobID].map { Person(backingData: ModelBackingData<Person>(baseline: [:], modelID: $0, host: nil)) }
try insert([cal])
try insert([person("dot", age: 20)])
expect(names(FetchDescriptor<Person>()), "amy,bob,cal,dot", "without a sort, rows come in save order")
let first = try fetch(FetchDescriptor<Person>())[0]
check(first.persistentIdentifier == amyID && first.values["age"] == .int(30), "a fetch returns the committed snapshots")

// Predicates.
expect(matching(Predicate<Person> { E.build_Equal(lhs: E.build_KeyPath(root: $0, keyPath: \.name), rhs: E.build_Arg("bob")) }), "bob", "equality")
expect(matching(Predicate<Person> { E.build_Equal(lhs: E.build_KeyPath(root: $0, keyPath: \.name), rhs: E.build_Arg("Bob")) }), "", "equality is case sensitive (P44)")
// Unlike macOS (P44), which gives nil no answer and leaves the row out.
expect(matching(Predicate<Person> { E.build_NotEqual(lhs: E.build_KeyPath(root: $0, keyPath: \.nick), rhs: E.build_Arg("ace")) }), "bob,cal,dot", "!= on nil follows Swift")
expect(matching(Predicate<Person> {
    E.build_Comparison(lhs: E.build_NilCoalesce(lhs: E.build_KeyPath(root: $0, keyPath: \.age), rhs: E.build_Arg(0)), rhs: E.build_Arg(25), op: .lessThan)
}), "bob,cal,dot", "comparison with a coalesced optional")
expect(matching(Predicate<Person> { p in
    E.build_Conjunction(
        lhs: E.build_Disjunction(
            lhs: E.build_Equal(lhs: E.build_KeyPath(root: p, keyPath: \.name), rhs: E.build_Arg("amy")),
            rhs: E.build_Equal(lhs: E.build_KeyPath(root: p, keyPath: \.age), rhs: E.build_Arg(20))),
        rhs: E.build_Negation(E.build_Equal(lhs: E.build_KeyPath(root: p, keyPath: \.name), rhs: E.build_Arg("dot"))))
}), "amy,bob", "and, or, not")
expect(matching(Predicate<Person> { E.build_localizedStandardContains(E.build_KeyPath(root: $0, keyPath: \.name), E.build_Arg("O")) }), "bob,dot", "localizedStandardContains ignores case")
expect(matching(Predicate<Person> { E.build_contains(E.build_KeyPath(root: $0, keyPath: \.name), E.build_Arg("a")) }), "amy,cal", "string contains")
// Unlike macOS (P44), where an empty argument matches nothing.
expect(matching(Predicate<Person> { E.build_contains(E.build_KeyPath(root: $0, keyPath: \.name), E.build_Arg("")) }), "amy,bob,cal,dot", "every string contains the empty one")
expect(matching(Predicate<Person> {
    E.build_Equal(lhs: E.build_flatMap(E.build_KeyPath(root: $0, keyPath: \.friend)) { E.build_KeyPath(root: $0, keyPath: \.name) }, rhs: E.build_Arg("amy"))
}), "bob", "through a to-one")
expect(matching(Predicate<Person> {
    E.build_contains(E.build_KeyPath(root: $0, keyPath: \.others)) { E.build_Equal(lhs: E.build_KeyPath(root: $0, keyPath: \.name), rhs: E.build_Arg("bob")) }
}), "cal", "contains(where:) over a to-many")
expect(matching(Predicate<Person> {
    E.build_Equal(lhs: E.build_KeyPath(root: E.build_KeyPath(root: $0, keyPath: \.others), keyPath: \.count), rhs: E.build_Arg(0))
}), "amy,bob,dot", "the count of a to-many")
expect(matching(Predicate<Person> { E.build_Equal(lhs: E.build_KeyPath(root: $0, keyPath: \.persistentModelID), rhs: E.build_Arg(bobID)) }), "bob", "by persistentModelID (P43)")
let unwrapping = Predicate<Person> {
    E.build_Comparison(lhs: E.build_ForcedUnwrap(E.build_KeyPath(root: $0, keyPath: \.age)), rhs: E.build_Arg(25), op: .lessThan)
}
do { _ = try fetch(FetchDescriptor<Person>(predicate: unwrapping)); check(false, "a predicate that throws fails the fetch") }
catch { check(true, "a predicate that throws fails the fetch") }

// Sorts.
expect(sorted([SortDescriptor(\Person.age)]), "cal,bob,dot,amy", "nil sorts first, ties keep save order (P45)")
expect(sorted([SortDescriptor(\Person.age, order: .reverse)]), "amy,bob,dot,cal", "reversed, nil is last and ties keep save order (P45)")
expect(sorted([SortDescriptor(\Person.age), SortDescriptor(\Person.name, order: .reverse)]), "cal,dot,bob,amy", "the second descriptor breaks ties of the first")
expect(sorted([SortDescriptor(\Person.friend?.name)]), "amy,dot,bob,cal", "by a to-one's property")
expect(sorted([SortDescriptor(\Person.friend?.name, order: .reverse)]), "cal,bob,amy,dot", "reversed, a nil to-one is last")
expect(names(FetchDescriptor<Person>(predicate: Predicate<Person> { E.build_NotEqual(lhs: E.build_KeyPath(root: $0, keyPath: \.name), rhs: E.build_Arg("cal")) },
    sortBy: [SortDescriptor(\Person.name, order: .reverse)])), "dot,bob,amy", "predicate and sort together")

// Offset, then limit.
func window(_ limit: Int?, _ offset: Int?) -> String {
    var descriptor = FetchDescriptor<Person>(sortBy: [SortDescriptor(\Person.name)])
    descriptor.fetchLimit = limit
    descriptor.fetchOffset = offset
    return names(descriptor)
}
expect(window(2, 1), "bob,cal", "the offset is applied before the limit")
expect(window(2, nil), "amy,bob", "a limit")
expect(window(nil, 3), "dot", "an offset without a limit")
expect(window(2, 9), "", "an offset beyond the end")
expect(window(0, 2), "cal,dot", "a limit of zero is no limit (P68)")
expect(window(-1, nil), "amy,bob,cal,dot", "a negative limit is no limit (P68)")
do {
    var descriptor = FetchDescriptor<Person>()
    descriptor.fetchOffset = -1
    _ = try fetch(descriptor)
    check(false, "a negative offset fails")
} catch { check(error as? DataStoreError == .unsupportedFeature, "a negative offset fails") }
// Registered, so only the store's schema rules it out.
_ = Schema([Stranger.self])
do {
    _ = try store.fetch(DataStoreFetchRequest(editingState: state, descriptor: FetchDescriptor<Stranger>()))
    check(false, "a type the schema lacks fails")
} catch { check(error as? SwiftDataError == .unknownSchema, "a type the schema lacks fails") }

enum Impostor {
    final class Person: PersistentModel {
        var persistentBackingData: any BackingData<Person>
        init(backingData: any BackingData<Person>) { persistentBackingData = backingData }
        static var schemaMetadata: [Schema.PropertyMetadata] { [] }
    }
}
do {
    _ = try store.fetch(DataStoreFetchRequest(editingState: state, descriptor: FetchDescriptor<Impostor.Person>()))
    check(false, "another type with an entity's name fails")
} catch { check(error as? SwiftDataError == .unknownSchema, "another type with an entity's name fails") }

// A model's own code may use the store while a fetch evaluates it: that must not deadlock.
extension Person {
    var rowCount: Int { (try? store.fetchCount(DataStoreFetchRequest(editingState: state, descriptor: FetchDescriptor<Person>()))) ?? -1 }
}
signal(SIGALRM) { _ in
    puts("FAIL: a fetch from inside a predicate deadlocked")
    _exit(1)
}
alarm(10)
expect(matching(Predicate<Person> { E.build_Comparison(lhs: E.build_KeyPath(root: $0, keyPath: \.rowCount), rhs: E.build_Arg(0), op: .greaterThan) }),
    "amy,bob,cal,dot", "a predicate may fetch from the store")
alarm(0)

// Base order is by number, not by the key's text, also after deletes.
let many = (5...14).map { person("p\($0)") }
try insert(many)
expect(matching(Predicate<Person> { E.build_contains(E.build_KeyPath(root: $0, keyPath: \.name), E.build_Arg("p")) }),
    (5...14).map { "p\($0)" }.joined(separator: ","), "rows with keys past nine keep save order")
_ = try store.save(DataStoreSaveChangesRequest(inserted: [], updated: [], deleted: try fetch(FetchDescriptor<Person>()).filter { $0.persistentIdentifier == bobID }, editingState: state))
try insert([person("eve")])
check(names(FetchDescriptor<Person>()).hasPrefix("amy,cal,dot,p5,") && names(FetchDescriptor<Person>()).hasSuffix(",p14,eve"), "a new row comes after the old ones")

// Counts and identifiers follow the same predicate, sort, offset and limit.
func identifiers(_ descriptor: FetchDescriptor<Person>) throws -> [PersistentIdentifier] {
    try store.fetchIdentifiers(DataStoreFetchRequest(editingState: state, descriptor: descriptor))
}
func count(_ descriptor: FetchDescriptor<Person>) throws -> Int {
    try store.fetchCount(DataStoreFetchRequest(editingState: state, descriptor: descriptor))
}
var page = FetchDescriptor<Person>(predicate: Predicate<Person> { E.build_contains(E.build_KeyPath(root: $0, keyPath: \.name), E.build_Arg("p")) },
    sortBy: [SortDescriptor(\Person.name, order: .reverse)])
check(try count(page) == 10 && identifiers(page) == fetch(page).map { $0.persistentIdentifier }, "count and identifiers agree with fetch")
page.fetchOffset = 8
page.fetchLimit = 5
check(try count(page) == 2 && identifiers(page) == fetch(page).map { $0.persistentIdentifier }, "count and identifiers apply the offset and limit")
page.fetchLimit = nil
check(try count(page) == 2, "a count with an offset and no limit")

// Prefetching.
func related(_ paths: [PartialKeyPath<Person>]) throws -> [PersistentIdentifier: DefaultSnapshot] {
    var descriptor = FetchDescriptor<Person>(predicate: Predicate<Person> { E.build_Equal(lhs: E.build_KeyPath(root: $0, keyPath: \.name), rhs: E.build_Arg("cal")) })
    descriptor.relationshipKeyPathsForPrefetching = paths
    return try store.fetch(DataStoreFetchRequest(editingState: state, descriptor: descriptor)).relatedSnapshots
}
let fay = person("fay")
fay.friend = Person(backingData: ModelBackingData<Person>(baseline: [:], modelID: amyID, host: nil))
try insert([fay])
let cals = try fetch(FetchDescriptor<Person>()).filter { $0.values["name"] == .string("cal") }
let dotID = try fetch(FetchDescriptor<Person>()).first { $0.values["name"] == .string("dot") }!.persistentIdentifier
var linked = cals[0].values
linked["friend"] = .ref(dotID)
_ = try store.save(DataStoreSaveChangesRequest(inserted: [], updated: [DefaultSnapshot(persistentIdentifier: cals[0].persistentIdentifier, values: linked)], deleted: [], editingState: state))
check(try related([]).isEmpty, "nothing is related unless prefetched")
check(try Set(related([\Person.friend]).keys) == [dotID], "a prefetched to-one")
check(try Set(related([\Person.others]).keys) == [amyID], "a prefetched to-many")
check(try Set(related([\Person.others, \Person.friend]).keys) == [amyID, dotID], "both prefetched")
check(try related([\Person.friend])[dotID]?.values["name"] == .string("dot"), "related snapshots are the rows")
do { _ = try related([\Person.name]); check(false, "an attribute cannot be prefetched") }
catch { check(error as? SwiftDataError == .unsupportedKeyPath, "an attribute cannot be prefetched") }

// A row can be its own prefetch target.
let calID = cals[0].persistentIdentifier
linked["friend"] = .ref(calID)
_ = try store.save(DataStoreSaveChangesRequest(inserted: [], updated: [DefaultSnapshot(persistentIdentifier: calID, values: linked)], deleted: [], editingState: state))
check(try Set(related([\Person.friend]).keys) == [calID], "a fetched row is its own prefetch target")

// A negative offset fails a count and an identifier fetch too.
var negative = FetchDescriptor<Person>()
negative.fetchOffset = -1
do { _ = try count(negative); check(false, "a negative offset fails a count") }
catch { check(error as? DataStoreError == .unsupportedFeature, "a negative offset fails a count") }
do { _ = try identifiers(negative); check(false, "a negative offset fails an identifier fetch") }
catch { check(error as? DataStoreError == .unsupportedFeature, "a negative offset fails an identifier fetch") }

// A count evaluates outside the lock too.
alarm(10)
check(try count(FetchDescriptor<Person>(predicate: Predicate<Person> { E.build_Comparison(lhs: E.build_KeyPath(root: $0, keyPath: \.rowCount), rhs: E.build_Arg(0), op: .greaterThan) })) > 0, "a predicate may fetch during a count")
alarm(0)

// An unsaved edit of a model is not seen, with or without pending changes.
let draft = person("committed")
try insert([draft])
draft.name = "edited"
func matches(_ name: String, pending: Bool) throws -> Int {
    var descriptor = FetchDescriptor<Person>(predicate: Predicate<Person> { E.build_Equal(lhs: E.build_KeyPath(root: $0, keyPath: \.name), rhs: E.build_Arg(name)) })
    descriptor.includePendingChanges = pending
    return try fetch(descriptor).count
}
for pending in [true, false] {
    check(try matches("committed", pending: pending) == 1 && matches("edited", pending: pending) == 0, "only the committed value is fetched, includePendingChanges \(pending)")
}

// A descriptor without a key path.
final class Legacy: NSObject, PersistentModel {
    var persistentBackingData: any BackingData<Legacy> = Legacy.createBackingData()
    override init() { super.init() }
    required init(backingData: any BackingData<Legacy>) { super.init(); persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [] }
    @objc var name = ""
}
let legacyStore = try DefaultStore(ModelConfiguration("legacy", schema: Schema([Legacy.self]), isStoredInMemoryOnly: true))
let selector = NSSortDescriptor(key: "name", ascending: true)
do {
    _ = try legacyStore.fetchCount(DataStoreFetchRequest(editingState: state,
        descriptor: FetchDescriptor<Legacy>(sortBy: [SortDescriptor(selector, comparing: Legacy.self)!])))
    check(false, "a sort descriptor without a key path fails")
} catch { check(error as? SwiftDataError == .unsupportedSortDescriptor, "a sort descriptor without a key path fails") }

// A store can be opened before any model of a type was made, as with a schema read from a file.
final class Fresh: PersistentModel {
    var persistentBackingData: any BackingData<Fresh>
    init(backingData: any BackingData<Fresh>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [] }
}
let freshStore = try DefaultStore(ModelConfiguration("fresh", schema: Schema(Schema.Entity("Fresh")), isStoredInMemoryOnly: true))
check((try? freshStore.fetch(DataStoreFetchRequest(editingState: state, descriptor: FetchDescriptor<Fresh>())))?.fetchedSnapshots.isEmpty == true, "a type not seen before may be fetched")

// A required to-one whose target was deleted: a fetch that would read it fails, others are unaffected.
final class Mate: PersistentModel {
    var persistentBackingData: any BackingData<Mate>
    init(backingData: any BackingData<Mate>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [.init(name: "name", keypath: \Mate.name, defaultValue: "")] }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
}
final class Holder: PersistentModel {
    var persistentBackingData: any BackingData<Holder>
    init(backingData: any BackingData<Holder>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "name", keypath: \Holder.name, defaultValue: ""),
            .init(name: "mate", keypath: \Holder.mate, defaultValue: nil, metadata: Schema.Relationship()),
        ]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var mate: Mate { get { getValue(forKey: \.mate) } set { setValue(forKey: \.mate, to: newValue) } }
}
let holders = try DefaultStore(ModelConfiguration("holders", schema: Schema([Holder.self, Mate.self]), isStoredInMemoryOnly: true))
func stored<M: PersistentModel>(_ model: M) -> DefaultSnapshot {
    var related: [PersistentIdentifier: any BackingData] = [:]
    return DefaultSnapshot(from: model.persistentBackingData, relatedBackingDatas: &related)
}
func addHolder(_ name: String, mate mateName: String) throws {
    let mate = Mate(backingData: Mate.createBackingData())
    mate.name = mateName
    let holder = Holder(backingData: Holder.createBackingData())
    holder.name = name
    holder.mate = mate
    _ = try holders.save(DataStoreSaveChangesRequest(inserted: [stored(holder), stored(mate)], updated: [], deleted: [], editingState: state))
}
func held(_ predicate: Predicate<Holder>? = nil, _ sorts: [SortDescriptor<Holder>] = []) -> String {
    do {
        let rows = try holders.fetch(DataStoreFetchRequest(editingState: state, descriptor: FetchDescriptor<Holder>(predicate: predicate, sortBy: sorts))).fetchedSnapshots
        return names(rows)
    } catch { return error as? SwiftDataError == .modelValidationFailure ? "refused" : "threw \(error)" }
}
let byMate = Predicate<Holder> { E.build_Equal(lhs: E.build_KeyPath(root: E.build_KeyPath(root: $0, keyPath: \.mate), keyPath: \.name), rhs: E.build_Arg("m")) }
let byName = Predicate<Holder> { E.build_Equal(lhs: E.build_KeyPath(root: $0, keyPath: \.name), rhs: E.build_Arg("orphan")) }
try addHolder("orphan", mate: "gone")
try addHolder("whole", mate: "m")
expect(held(byMate), "whole", "a predicate through a required to-one")
expect(held(nil, [SortDescriptor(\Holder.mate.name)]), "orphan,whole", "a sort through a required to-one")
let gone = try holders.fetch(DataStoreFetchRequest(editingState: state, descriptor: FetchDescriptor<Mate>())).fetchedSnapshots.filter { $0.values["name"] == .string("gone") }
_ = try holders.save(DataStoreSaveChangesRequest(inserted: [], updated: [], deleted: gone, editingState: state))
expect(held(byMate), "refused", "a predicate across an emptied required to-one fails the fetch")
expect(held(nil, [SortDescriptor(\Holder.mate.name)]), "refused", "a sort across an emptied required to-one fails the fetch")
expect(held(byName), "orphan", "a predicate that does not reach it still finds the row")
expect(held(nil, [SortDescriptor(\Holder.name, order: .reverse)]), "whole,orphan", "a sort by a stored property still works")
expect(held(), "orphan,whole", "a fetch of the rows still works")
expect(held(nil, [SortDescriptor(\Holder.persistentModelID)]), "orphan,whole", "an identifier sort crosses no relationship")
func mates(_ sort: SortDescriptor<Mate>) -> String {
    do { return names(try holders.fetch(DataStoreFetchRequest(editingState: state, descriptor: FetchDescriptor<Mate>(sortBy: [sort]))).fetchedSnapshots) } catch { return "threw \(error)" }
}
expect(mates(SortDescriptor(\Mate.persistentModelID)), "m", "an identifier sort of another type works")
expect(mates(SortDescriptor(\Mate.name.count)), "m", "a longer sort of a type that cannot reach the empty relationship works")

extension Mate: Comparable {
    static func < (lhs: Mate, rhs: Mate) -> Bool { lhs.name < rhs.name }
}
expect(held(nil, [SortDescriptor(\Holder.mate)]), "refused", "a sort by the emptied relationship itself fails the fetch")

// The empty relationship may be more than one step away.
final class Keeper: PersistentModel {
    var persistentBackingData: any BackingData<Keeper>
    init(backingData: any BackingData<Keeper>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "name", keypath: \Keeper.name, defaultValue: ""),
            .init(name: "holder", keypath: \Keeper.holder, defaultValue: nil, metadata: Schema.Relationship()),
        ]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var holder: Holder? { get { getValue(forKey: \.holder) } set { setValue(forKey: \.holder, to: newValue) } }
}
let keepers = try DefaultStore(ModelConfiguration("keepers", schema: Schema([Keeper.self, Holder.self, Mate.self]), isStoredInMemoryOnly: true))
let far = Mate(backingData: Mate.createBackingData())
let middle = Holder(backingData: Holder.createBackingData())
middle.mate = far
let keeper = Keeper(backingData: Keeper.createBackingData())
keeper.name = "keeper"
keeper.holder = middle
_ = try keepers.save(DataStoreSaveChangesRequest(inserted: [stored(keeper), stored(middle), stored(far)], updated: [], deleted: [], editingState: state))
func kept() -> String {
    do {
        return names(try keepers.fetch(DataStoreFetchRequest(editingState: state,
            descriptor: FetchDescriptor<Keeper>(sortBy: [SortDescriptor(\Keeper.holder?.mate.name)]))).fetchedSnapshots)
    } catch { return error as? SwiftDataError == .modelValidationFailure ? "refused" : "threw \(error)" }
}
expect(kept(), "keeper", "a sort through two relationships")
_ = try keepers.save(DataStoreSaveChangesRequest(inserted: [], updated: [],
    deleted: try keepers.fetch(DataStoreFetchRequest(editingState: state, descriptor: FetchDescriptor<Mate>())).fetchedSnapshots, editingState: state))
expect(kept(), "refused", "a sort through another entity to an emptied relationship fails the fetch")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
