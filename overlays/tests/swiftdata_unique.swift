// SPDX-License-Identifier: Apache-2.0
// SwiftData: uniqueness in DefaultStore as measured on macOS 26 (PROBES.md, P37). Uses the -enable-testing build.
// Marker: SWIFTOVL-SWIFTDATA-8C15
import Darwin
import Foundation
@testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-8C15"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

final class Item: PersistentModel {
    var persistentBackingData: any BackingData<Item>
    init(backingData: any BackingData<Item>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "key", keypath: \Item.key, defaultValue: nil, metadata: Schema.Attribute(.unique)),
            .init(name: "shelf", keypath: \Item.shelf, defaultValue: nil),
            .init(name: "slot", keypath: \Item.slot, defaultValue: nil),
            .init(name: "note", keypath: \Item.note, defaultValue: nil),
            .init(name: "to", keypath: \Item.to, defaultValue: nil, metadata: Schema.Relationship()),
            .init(name: "tags", keypath: \Item.tags, defaultValue: [Item](), metadata: Schema.Relationship()),
            .init(name: "maybe", keypath: \Item.maybe, defaultValue: nil, metadata: Schema.Relationship()),
            .init(name: "place", keypath: \Item.note, metadata: Schema.Unique<Item>([\Item.shelf, \Item.slot])),
        ]
    }
    var key: String? { get { getValue(forKey: \.key) } set { setValue(forKey: \.key, to: newValue) } }
    var shelf: Int? { get { getValue(forKey: \.shelf) } set { setValue(forKey: \.shelf, to: newValue) } }
    var slot: Int? { get { getValue(forKey: \.slot) } set { setValue(forKey: \.slot, to: newValue) } }
    var note: Int? { get { getValue(forKey: \.note) } set { setValue(forKey: \.note, to: newValue) } }
    var to: Item? { get { getValue(forKey: \.to) } set { setValue(forKey: \.to, to: newValue) } }
    var maybe: [Item]? { get { getValue(forKey: \.maybe) } set { setValue(forKey: \.maybe, to: newValue) } }
    var tags: [Item] { get { getValue(forKey: \.tags) } set { setValue(forKey: \.tags, to: newValue) } }
}

/// Two single-value constraints, `p` declared before `k`.
final class Two: PersistentModel {
    var persistentBackingData: any BackingData<Two>
    init(backingData: any BackingData<Two>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "p", keypath: \Two.p, defaultValue: 0, metadata: Schema.Attribute(.unique)),
         .init(name: "k", keypath: \Two.k, defaultValue: 0, metadata: Schema.Attribute(.unique)),
         .init(name: "one", keypath: \Two.one, defaultValue: nil, metadata: Schema.Relationship()),
         .init(name: "many", keypath: \Two.many, defaultValue: [Two](), metadata: Schema.Relationship()),
         .init(name: "v", keypath: \Two.v, defaultValue: 0)]
    }
    var k: Int { get { getValue(forKey: \.k) } set { setValue(forKey: \.k, to: newValue) } }
    var p: Int { get { getValue(forKey: \.p) } set { setValue(forKey: \.p, to: newValue) } }
    var one: Two? { get { getValue(forKey: \.one) } set { setValue(forKey: \.one, to: newValue) } }
    var many: [Two] { get { getValue(forKey: \.many) } set { setValue(forKey: \.many, to: newValue) } }
    var v: Int { get { getValue(forKey: \.v) } set { setValue(forKey: \.v, to: newValue) } }
}

func item(_ key: String?, note: Int? = nil, shelf: Int? = nil, slot: Int? = nil, to: Item? = nil, tags: [Item] = []) -> Item {
    let result = Item(backingData: Item.createBackingData())
    result.key = key
    result.note = note
    result.shelf = shelf
    result.slot = slot
    result.to = to
    result.tags = tags
    return result
}
let state = EditingState()
let store = try DefaultStore(ModelConfiguration(schema: Schema([Item.self]), isStoredInMemoryOnly: true))
func snapshot(_ model: Item) -> DefaultSnapshot {
    var related: [PersistentIdentifier: any BackingData] = [:]
    return DefaultSnapshot(from: model.persistentBackingData, relatedBackingDatas: &related)
}
func save(_ inserted: [Item] = [], updated: [DefaultSnapshot] = [], deleted: [DefaultSnapshot] = []) throws
    -> (ids: [PersistentIdentifier], result: DataStoreSaveChangesResult<DefaultSnapshot>) {
    let temporary = inserted.map { $0.persistentModelID }
    let result = try store.save(DataStoreSaveChangesRequest(inserted: inserted.map(snapshot), updated: updated, deleted: deleted, editingState: state))
    return (temporary.map { result.remappedIdentifiers[$0]! }, result)
}
func row(_ id: PersistentIdentifier) -> DefaultSnapshot? { try! store.cachedSnapshots(for: [id], editingState: state)[id] }
func edited(_ id: PersistentIdentifier, _ values: [String: StoredValue]) -> DefaultSnapshot {
    DefaultSnapshot(persistentIdentifier: id, values: row(id)!.values.merging(values) { $1 })
}
func key(_ value: String) -> StoredValue { .string(value) }

// 1: an insert that matches a stored row.
let first = item("target"), second = item("other target")
let tagA = item("a"), tagB = item("b"), tagC = item("c")
let seed = try save([first, second, tagA, tagB, tagC])
let (firstID, secondID, a, b, c) = (seed.ids[0], seed.ids[1], seed.ids[2], seed.ids[3], seed.ids[4])
func stored(_ id: PersistentIdentifier) -> Item { Item(backingData: ModelBackingData<Item>(baseline: [:], modelID: id, host: nil)) }
let owner = try save([item("k", note: 5, to: stored(firstID), tags: [stored(a), stored(b)])]).ids[0]
let upsert = try save([item("k", note: nil, tags: [stored(b), stored(c)])])
check(upsert.ids == [owner] && row(owner) != nil, "the stored row and its identifier stay")
check(row(owner)?.values["note"] == .null && row(owner)?.values["to"] == .ref(nil), "plain values and to-ones are overwritten, nil included")
check(row(owner)?.values["tags"] == .refs([a, b, c]), "to-many values merge, each once")
check(upsert.result.snapshotsToReregister[owner]?.values["tags"] == .refs([a, b, c]), "the merged row is to be reregistered")
_ = try save([item("k", note: 8, to: stored(secondID))])
check(row(owner)?.values["to"] == .ref(secondID) && row(owner)?.values["note"] == .int(8) && row(owner)?.values["tags"] == .refs([a, b, c]), "a second upsert overwrites a to-one and keeps the to-many")

_ = try save([item("u", tags: [stored(a)])])
let kept = try save([item("u")])
check(row(kept.ids[0])?.values["maybe"] == .ref(nil) && row(kept.ids[0])?.values["tags"] == .refs([a]), "an upsert with no members keeps them")
let filled = item("u")
filled.maybe = [stored(b)]
_ = try save([filled])
_ = try save([item("u")])
check(row(kept.ids[0])?.values["maybe"] == .refs([b]), "an optional to-many fills, and nil leaves it")

// 2: two inserts with one value in one save.
let x = item("x"), y = item("y")
let early = item("dup", note: 1, tags: [x]), late = item("dup", note: 2, tags: [y, x])
let twice = try save([x, y, early, late])
check(twice.ids[2] == twice.ids[3] && row(twice.ids[2])?.values["note"] == .int(2), "one row, with the later insert's values")
check(row(twice.ids[2])?.values["tags"] == .refs([twice.ids[0], twice.ids[1]]), "their to-many values merge")
let same = try save([item("m"), item("m")])
check(same.ids[0] == same.ids[1], "no error for two equal inserts")
let m1 = item("n"), m2 = item("n")
let both = try save([m1, m2, item("list", tags: [m1, m2])])
check(row(both.ids[2])?.values["tags"] == .refs([both.ids[0]]), "a to-many naming two inserts that became one row holds it once")

// 3: an update that makes a duplicate merges into the row that keeps the value.
let keeper = try save([item("kept", note: 1, shelf: 90, slot: 0, to: stored(a), tags: [stored(a)])]).ids[0]
let mover = try save([item("moving", note: 2, shelf: 91, slot: 0, to: stored(b), tags: [stored(b), stored(a)])]).ids[0]
let watcher = try save([item("watcher", to: stored(mover), tags: [stored(mover), stored(keeper)])]).ids[0]
let merge = try save(updated: [edited(mover, ["key": key("kept")])])
check(row(mover) == nil && row(keeper)?.values["key"] == key("kept"), "the moving row is gone, the holder stays")
check(merge.result.remappedIdentifiers == [mover: keeper] && merge.result.snapshotsToReregister[keeper] != nil, "the result names the merge")
check(row(keeper)?.values["note"] == .int(1) && row(keeper)?.values["shelf"] == .int(90), "a value the update left alone is not taken")
check(row(keeper)?.values["to"] == .ref(b), "the to-one is taken although the update left it alone")
check(row(keeper)?.values["tags"] == .refs([a, b]), "to-many values are united, each once")
check(row(watcher)?.values["to"] == .ref(keeper) && row(watcher)?.values["tags"] == .refs([keeper]), "references move to the holder")
let changer = try save([item("changer")]).ids[0]
_ = try save(updated: [edited(changer, ["key": key("kept"), "note": .int(7)])])
check(row(keeper)?.values["note"] == .int(7) && row(keeper)?.values["to"] == .ref(nil), "a changed value and a nil to-one overwrite")
check(row(keeper)?.values["shelf"] == .null, "a nil overwrites although the update left it alone")
check(row(keeper)?.values["tags"] == .refs([a, b]), "a row with no members takes none away")
// An optional to-many: nil adds nothing, and takes what the other row has.
let optional = try save([item("optional")]).ids[0]
let listed = item("o1")
listed.maybe = [stored(a)]
_ = try save(updated: [edited(try save([listed]).ids[0], ["key": key("optional")])])
check(row(optional)?.values["maybe"] == .refs([a]), "a nil to-many takes the merged row's members")
_ = try save(updated: [edited(try save([item("o2")]).ids[0], ["key": key("optional")])])
check(row(optional)?.values["maybe"] == .refs([a]), "a merged row's nil to-many takes nothing away")
let low = try save([item("low", note: 1)]).ids[0], high = try save([item("high")]).ids[0]
_ = try save(updated: [edited(low, ["key": key("high")]), edited(high, ["note": .int(3)])])
check(row(low) == nil && row(high)?.values["note"] == .int(3), "the row that had the value stays, though its key is larger and it was updated too")
// Enough rows that the first and last keys differ in length, so text order and number order disagree.
let batch = try save((0..<100).map { item("p\($0)", note: $0) }).ids
let small = batch.first!, large = batch.last!
check(String(large.integerKey!) < String(small.integerKey!), "these two keys sort differently as text")
_ = try save(updated: [edited(large, ["key": key("new"), "note": .int(500)]), edited(small, ["key": key("new")])])
check(row(large) == nil && row(small)?.values["note"] == .int(500), "of two rows moving to one new value the smaller primary key stays and takes the changes")
let composite = try save([item("c1", shelf: 1, slot: 1), item("c2", shelf: 1, slot: 2)]).ids
_ = try save(updated: [edited(composite[1], ["slot": .int(1)])])
check(row(composite[0]) != nil && row(composite[1]) == nil, "a composite constraint behaves the same")

// Several constraints. macOS gave these rows, except where a line says guess.
func twoStore() throws -> DefaultStore { try DefaultStore(ModelConfiguration(schema: Schema([Two.self]), isStoredInMemoryOnly: true)) }
/// Saves rows of (k, p, v) one at a time, then updates them in one save; returns what is left.
func chain(_ start: [[Int]], _ change: [Int: [String: Int]]) throws -> Set<[Int]> {
    let store = try twoStore()
    var ids: [PersistentIdentifier] = []
    for values in start {
        let temporary = PersistentIdentifier.temporary(entityName: "Two")
        let snapshot = DefaultSnapshot(persistentIdentifier: temporary, values: ["k": .int(Int64(values[0])), "p": .int(Int64(values[1])), "v": .int(Int64(values[2]))])
        ids.append(try store.save(DataStoreSaveChangesRequest(inserted: [snapshot], updated: [], deleted: [], editingState: state)).remappedIdentifiers[temporary]!)
    }
    func current(_ id: PersistentIdentifier) -> DefaultSnapshot? { try! store.cachedSnapshots(for: [id], editingState: state)[id] }
    let updated = change.map { index, values in
        DefaultSnapshot(persistentIdentifier: ids[index], values: current(ids[index])!.values.merging(values.mapValues { .int(Int64($0)) }) { $1 })
    }
    _ = try store.save(DataStoreSaveChangesRequest(inserted: [], updated: updated, deleted: [], editingState: state))
    return Set(ids.compactMap(current).map { row in ["k", "p", "v"].map { name in if case .int(let value)? = row.values[name] { return Int(value) }; return -1 } })
}
check(try chain([[1, 1, 1], [2, 2, 2], [3, 3, 3]], [2: ["k": 1, "p": 2]]) == [[2, 2, 2]], "an update matching two rows merges through both")
check(try chain([[1, 1, 1], [2, 2, 2], [3, 3, 3]], [2: ["k": 2, "p": 1]]) == [[1, 1, 1]], "single constraints apply in name order, not as declared")
check(try chain([[1, 1, 1], [2, 2, 2], [3, 3, 3]], [2: ["k": 1, "p": 2, "v": 4]]) == [[2, 2, 4]], "a changed value goes down the chain")
check(try chain([[1, 1, 1], [2, 2, 2]], [0: ["k": 2], 1: ["p": 1]]) == [[2, 1, 2]], "two rows taking each other's values leave one")
check(try chain([[2, 2, 2], [1, 1, 1]], [1: ["k": 2], 0: ["p": 1]]) == [[2, 1, 2]], "whichever has the smaller key")
check(try chain([[9, 9, 9], [1, 1, 1], [2, 2, 2]], [1: ["p": 2], 2: ["k": 9]]) == [[9, 9, 9]], "a row moving onto a merged row's value goes with it")
check(try chain([[9, 9, 9], [1, 1, 1], [2, 2, 2]], [2: ["p": 1], 1: ["k": 9]]) == [[9, 9, 9]], "in either key order")
check(try chain([[1, 1, 1], [2, 2, 2]], [0: ["p": 3], 1: ["p": 1]]) == [[1, 3, 1], [2, 1, 2]], "guess: a value given up is free")
check(try chain([[1, 1, 1], [2, 2, 2], [3, 3, 3], [4, 4, 4]], [0: ["p": 2], 2: ["k": 1, "p": 8], 3: ["p": 2]]) == [[2, 2, 2]], "what the holder's update set stays, and it moves on with it")
check(try chain([[1, 1, 1], [2, 2, 2], [3, 3, 3], [4, 4, 4], [5, 5, 5]], [2: ["k": 1, "p": 2], 3: ["k": 1, "p": 9], 4: ["p": 2]]) == [[1, 9, 1], [2, 2, 2]], "guess: a value the holder passes through stays its owner's")
// A row that moves onto a merged row's value hands its members on to where that row went.
let linked = try twoStore()
func send(_ inserted: [DefaultSnapshot], _ updated: [DefaultSnapshot] = []) throws -> [PersistentIdentifier: PersistentIdentifier] {
    try linked.save(DataStoreSaveChangesRequest(inserted: inserted, updated: updated, deleted: [], editingState: state)).remappedIdentifiers
}
func current(_ id: PersistentIdentifier) -> DefaultSnapshot { try! linked.cachedSnapshots(for: [id], editingState: state)[id]! }
func two(_ n: Int64, one: PersistentIdentifier? = nil) -> DefaultSnapshot {
    DefaultSnapshot(persistentIdentifier: .temporary(entityName: "Two"), values: ["k": .int(n), "p": .int(n), "v": .int(n), "one": .ref(one), "many": .refs([])])
}
func changed(_ id: PersistentIdentifier, _ values: [String: StoredValue]) -> DefaultSnapshot {
    DefaultSnapshot(persistentIdentifier: id, values: current(id).values.merging(values) { $1 })
}
let trio = [two(9), two(1), two(2)]
let made = try send(trio), ids = trio.map { made[$0.persistentIdentifier]! }
let dot = two(4, one: ids[1])
let pointer = try send([dot])[dot.persistentIdentifier]!
_ = try send([], [changed(ids[1], ["many": .refs([pointer])])])
_ = try send([], [changed(ids[1], ["p": .int(2)]), changed(ids[2], ["k": .int(9)])])
check(current(pointer).values["one"] == .ref(ids[0]) && current(ids[0]).values["many"] == .refs([pointer]), "both sides follow")
// Both rows updated: the holder's own change wins, plain and to-one.
let own = try save([item("own", note: 1)]).ids[0], other = try save([item("other")]).ids[0]
_ = try save(updated: [edited(own, ["note": .int(11), "to": .ref(a)]), edited(other, ["key": key("own"), "note": .int(99), "to": .ref(b)])])
check(row(own)?.values["note"] == .int(11) && row(own)?.values["to"] == .ref(a), "the holder's change beats the merged row's")
let mixed = try save([item("m1", shelf: 71, slot: 1), item("m2", shelf: 72, slot: 2), item("m3", shelf: 73, slot: 1)]).ids
_ = try save(updated: [edited(mixed[1], ["key": key("m1"), "shelf": .int(73)])])
check(row(mixed[0]) == nil && row(mixed[1]) == nil && row(mixed[2])?.values["key"] == key("m3"), "single constraints apply before compound ones")
let empty = Schema([Item.self])
empty.entities[0].uniquenessConstraints = [[]]
empty.entities[0].storedProperties.removeAll { $0.name == "key" }
let unconstrained = try DefaultStore(ModelConfiguration(schema: empty, isStoredInMemoryOnly: true))
let three = [item(nil), item(nil), item(nil)].map(snapshot)
let rows = try unconstrained.save(DataStoreSaveChangesRequest(inserted: three, updated: [], deleted: [], editingState: state))
check(Set(rows.remappedIdentifiers.values).count == 3, "an empty constraint is ignored")

// 4: a swap.
let one = try save([item("one")]).ids[0], two = try save([item("two")]).ids[0]
_ = try save(updated: [edited(one, ["key": key("two")]), edited(two, ["key": key("one")])])
check(row(one)?.values["key"] == key("two") && row(two)?.values["key"] == key("one"), "two rows may swap values in one save")

// 5: deleted and inserted in one save.
let doomed = try save([item("reuse", note: 1, tags: [stored(a)])]).ids[0]
let reused = try save([item("reuse", note: 5)], deleted: [row(doomed)!])
check(reused.ids[0] != doomed && row(doomed) == nil && row(reused.ids[0])?.values["note"] == .int(5), "the insert is a normal new row")
check(row(reused.ids[0])?.values["tags"] == .refs([]) && reused.result.snapshotsToReregister.isEmpty, "nothing of the deleted row is merged")

// 6: nil never matches.
let nils = try save([item(nil), item(nil), item(nil, shelf: 4), item(nil, shelf: 4)]).ids
check(Set(nils).count == 4, "nil unique values make separate rows")

// Values freed and claimed within a request.
let holder = try save([item("k1", shelf: 20, slot: 1)]).ids[0]
let freed = try save([item("k2", shelf: 20, slot: 1), item("k1", shelf: 21, slot: 5)])
check(freed.ids[0] == holder && freed.ids[1] != holder, "an insert does not match a value its row no longer has")
_ = try save([item("moved on")], updated: [edited(holder, ["key": key("elsewhere")])])
let taker = try save([item("k2")]).ids[0]
check(taker != holder, "an update frees its old value")
do {
    _ = try save([item("elsewhere", shelf: 21, slot: 5)], updated: [edited(holder, ["note": .int(99)])])
    check(false, "an insert matching two rows throws")
} catch {
    check(error as? SwiftDataError == .modelValidationFailure, "an insert matching two rows throws")
}
check(row(holder)?.values["note"] == .null, "a failed save changes nothing")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
