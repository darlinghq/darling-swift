// SPDX-License-Identifier: Apache-2.0
// SwiftData: DefaultStore's file, driven through the internal request initializers, so this uses the -enable-testing build.
// Marker: SWIFTOVL-SWIFTDATA-F11E
import Darwin
import Foundation
@testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-F11E"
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
            .init(name: "friend", keypath: \Person.friend, defaultValue: nil, metadata: Schema.Relationship()),
            .init(name: "others", keypath: \Person.others, defaultValue: [Person](), metadata: Schema.Relationship()),
        ]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var friend: Person? { get { getValue(forKey: \.friend) } set { setValue(forKey: \.friend, to: newValue) } }
    var others: [Person] { get { getValue(forKey: \.others) } set { setValue(forKey: \.others, to: newValue) } }
}
var hook: () -> Void = {}
extension Person {
    var hooked: String { hook(); return name }
}

let manager = FileManager.default

// Another process of this program: saves rows one by one into a store another process writes too.
let arguments = CommandLine.arguments
let writerMode = arguments.count == 3 && arguments[1] == "writer"

let people = Schema([Person.self])
let state = EditingState()
func open(_ path: String, _ schema: Schema = people, allowsSave: Bool = true) throws -> DefaultStore {
    try DefaultStore(ModelConfiguration("file", schema: schema, url: URL(fileURLWithPath: path), allowsSave: allowsSave))
}
func save(_ store: DefaultStore, inserted: [DefaultSnapshot] = [], updated: [DefaultSnapshot] = [], deleted: [DefaultSnapshot] = []) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
    try store.save(DataStoreSaveChangesRequest(inserted: inserted, updated: updated, deleted: deleted, editingState: state))
}
/// Inserts rows of one entity and returns their permanent identifiers, in order.
@discardableResult
func insert(_ store: DefaultStore, _ rows: [[String: StoredValue]], entity: String = "Person") throws -> [PersistentIdentifier] {
    let snapshots = rows.map { DefaultSnapshot(persistentIdentifier: .temporary(entityName: entity), values: $0) }
    let result = try save(store, inserted: snapshots)
    return snapshots.map { result.remappedIdentifiers[$0.persistentIdentifier]! }
}
func named(_ name: String, friend: PersistentIdentifier? = nil, others: [PersistentIdentifier] = []) -> [String: StoredValue] {
    ["name": .string(name), "friend": .ref(friend), "others": .refs(others)]
}
func row(_ store: DefaultStore, _ id: PersistentIdentifier) -> DefaultSnapshot? {
    try! store.cachedSnapshots(for: [id], editingState: state)[id]
}
func edited(_ row: DefaultSnapshot, _ values: [String: StoredValue]) -> DefaultSnapshot {
    DefaultSnapshot(persistentIdentifier: row.persistentIdentifier, values: row.values.merging(values) { $1 })
}
func rows(_ store: DefaultStore) -> [DefaultSnapshot] { try! store.current().orderedRows(of: "Person") }
func names(_ store: DefaultStore) -> String {
    rows(store).map { if case .string(let name)? = $0.values["name"] { return name } else { return "?" } }.joined(separator: ",")
}
func key(_ id: PersistentIdentifier) -> Int64 { id.integerKey! }

/// Waits, but not for ever, until a row of that name was saved.
func seen(_ name: String, in store: DefaultStore) -> Bool {
    let end = Date().addingTimeInterval(10)
    while !names(store).split(separator: ",").contains(Substring(name)) {
        if Date() > end { return false }
        usleep(1000)
    }
    return true
}

if writerMode {
    let store = try open(arguments[2])
    try insert(store, [named("child0")])
    guard seen("parent0", in: store) else { exit(1) }
    for index in 1..<25 { try insert(store, [named("child\(index)")]) }
    exit(0)
}

// The directory of this run, the only thing removed at the end.
var template = Array((NSTemporaryDirectory() + "/swiftdata-storefile.XXXXXX").utf8CString)
let root = String(cString: mkdtemp(&template)!)

// A wait that never ends must fail the run rather than hang it.
signal(SIGALRM) { _ in
    puts("FAIL: the test never ended")
    _exit(1)
}
alarm(50)
// A write over the size limit must fail with an error, not end the process.
signal(SIGXFSZ, SIG_IGN)

func bytes(_ path: String) -> Data? { manager.contents(atPath: path) }
func write(_ data: Data, _ path: String) { check(manager.createFile(atPath: path, contents: data), "the test wrote a file") }
func info(_ path: String) -> stat {
    var result = stat()
    lstat(path, &result)
    return result
}
func temporaries(_ directory: String) -> [String] {
    ((try? manager.contentsOfDirectory(atPath: directory)) ?? []).filter { $0.hasPrefix(".swiftdata-") }
}
var folders = 0
func folder() -> String {
    folders += 1
    let path = "\(root)/\(folders)"
    try! manager.createDirectory(atPath: path, withIntermediateDirectories: false)
    return path
}
func fails(_ label: String, with expected: any Error & Equatable, _ body: () throws -> Void) {
    func matches<E: Error & Equatable>(_ error: any Error, _ expected: E) -> Bool { error as? E == expected }
    do { try body(); check(false, "\(label): nothing thrown") } catch { check(matches(error, expected), "\(label): \(error)") }
}
func throwsCocoa(_ label: String, _ code: Int, _ body: () throws -> Void) {
    do { try body(); check(false, "\(label): nothing thrown") } catch {
        check((error as? CocoaError)?.code.rawValue == code, "\(label): \(error)")
    }
}
func refused(_ label: String, _ path: String, _ schema: Schema = people, allowsSave: Bool = true) {
    let before = bytes(path)
    fails(label, with: SwiftDataError.loadIssueModelContainer) { _ = try open(path, schema, allowsSave: allowsSave) }
    check(bytes(path) == before, "\(label): the file is unchanged")
}

// A new store: parents are made and the file is there before any save.
let first = folder() + "/a/b/s.store"
var store = try open(first)
check((bytes(first)?.count ?? 0) > 0, "opening makes the file and its missing directories")
let storeIdentifier = store.identifier
let created = try insert(store, [named("ada"), named("bob"), named("carol")])
let ada = created[0], bob = created[1], carol = created[2]
_ = try save(store, updated: [edited(row(store, ada)!, ["friend": .ref(carol), "others": .refs([bob, ada, carol])])])
let saved = rows(store)
check(temporaries(first.components(separatedBy: "/").dropLast().joined(separator: "/")).isEmpty, "a save leaves no temporary file")
store = try open(first)
check(store.identifier == storeIdentifier, "a reopened store keeps its identifier")
check(rows(store).map(\.persistentIdentifier) == created && rows(store).map(\.values) == saved.map(\.values), "a reopened store has the same rows")
check(row(store, ada)?.values["others"] == .refs([bob, ada, carol]) && row(store, ada)?.values["friend"] == .ref(carol), "references keep their order")
_ = try save(store, deleted: [row(store, carol)!])
store = try open(first)
let dan = try insert(store, [named("dan")])[0]
check(key(dan) > key(carol) && names(store) == "ada,bob,dan", "after a reopen no key is used again, also the last deleted one")
try store.erase()
store = try open(first)
check(rows(store).isEmpty && store.identifier == storeIdentifier, "erase reaches the file")
let eve = try insert(store, [named("eve")])[0]
check(key(eve) > key(dan), "counters outlive erase in the file")

// Every kind of stored value.
let kinds: [(String, StoredValue)] = [
    ("null", .null), ("yes", .bool(true)), ("no", .bool(false)), ("low", .int(.min)), ("high", .int(.max)),
    ("tenth", .double(0.1)), ("tiny", .double(.leastNonzeroMagnitude)), ("huge", .double(.greatestFiniteMagnitude)),
    ("nan", .double(.nan)), ("inf", .double(.infinity)), ("minf", .double(-.infinity)), ("mzero", .double(-0.0)),
    ("empty", .string("")), ("text", .string("e\u{301} \u{E9} \u{1F1F7}\u{1F1F4} \u{0} \n \"\\ /")),
    ("nodata", .data(Data())), ("data", .data(Data([0, 1, 254, 255]))),
    ("date", try StoredValue.encoded(Date(timeIntervalSinceReferenceDate: 123456789.000123))), ("never", .date(.infinity)),
    ("uuid", try StoredValue.encoded(UUID())), ("url", try StoredValue.encoded(URL(string: "https://example.com/a%20b?c=d#e")!)),
    ("decimal", try StoredValue.encoded(Decimal(string: "-1234567890123456789012345678.901234567")!)),
    ("unsigned", try StoredValue.encoded(UInt64.max)), ("list", try StoredValue.encoded(["b", "a", ""])),
]
func attribute(_ name: String, _ type: Any.Type, defaultValue: Any? = nil, options: [Schema.Attribute.Option] = []) -> Schema.Attribute {
    Schema.Attribute(name: name, options: options, valueType: type, defaultValue: defaultValue)
}
// The store checks no value class, so one type serves every attribute.
func box(_ names: [String]) -> Schema {
    let entity = Schema.Entity("Box")
    for name in names { entity.storedProperties.append(attribute(name, String?.self)) }
    return Schema(entity)
}
/// Equal, with doubles and text compared bit by bit.
func same(_ a: StoredValue?, _ b: StoredValue) -> Bool {
    switch (a, b) {
    case (.double(let x)?, .double(let y)), (.date(let x)?, .date(let y)): return x.bitPattern == y.bitPattern
    case (.string(let x)?, .string(let y)): return Array(x.unicodeScalars) == Array(y.unicodeScalars)
    default: return a == b
    }
}
let boxes = folder() + "/s.store"
let boxSchema = box(kinds.map(\.0))
let boxID = try insert(try open(boxes, boxSchema), [Dictionary(uniqueKeysWithValues: kinds)], entity: "Box")[0]
let back = row(try open(boxes, boxSchema), boxID)
for (name, value) in kinds { check(same(back?.values[name], value), "\(name) survives a reopen") }
check(try back?.values["unsigned"]?.decoded(UInt64.self) == .max, "a large UInt64 decodes")
check(try back?.values["decimal"]?.decoded(Decimal.self) == Decimal(string: "-1234567890123456789012345678.901234567"), "a long Decimal decodes")

// An empty file is a new store; what is not a store is refused and left alone.
let empty = folder() + "/s.store"
write(Data(), empty)
check(rows(try open(empty)).isEmpty && (bytes(empty)?.count ?? 0) > 0, "an empty file is a new store")
let hollow = folder() + "/s.store"
write(Data(), hollow)
refused("an empty file and no saving", hollow, allowsSave: false)

let good = folder() + "/s.store"
store = try open(good)
let pair = try insert(store, [named("one"), named("two")])
let contents = bytes(good)!
var sqlite = Data("SQLite format 3\u{0}".utf8)
sqlite.append(Data(count: 4080))
func replaced(_ old: String, _ new: String) -> Data {
    let text = String(decoding: contents, as: UTF8.self)
    check(text.contains(old), "the file has \(old)")
    return Data(text.replacingOccurrences(of: old, with: new).utf8)
}
var damaged: [(String, Data)] = [
    ("junk", Data(repeating: 0x41, count: 8192)), ("a SQLite file", sqlite), ("an empty object", Data("{}".utf8)),
    ("a truncated file", contents.prefix(contents.count / 2)), ("a newer version", replaced("\"version\":1", "\"version\":2")),
    ("another format", replaced("DarlingSwiftData", "SomebodyElses")),
    ("an unknown value type", replaced("\"type\":\"string\"", "\"type\":\"colour\"")),
]
/// The good file with its first row, or the whole document, changed.
func tampered(_ label: String, _ change: (inout [String: Any], inout [[String: Any]]) -> Void) {
    var document = try! JSONSerialization.jsonObject(with: contents) as! [String: Any]
    let objects = document["objects"] as! [String: Any]
    var list = objects["Person"] as! [[String: Any]]
    change(&document, &list)
    if var kept = document["objects"] as? [String: Any], kept["Person"] != nil {
        kept["Person"] = list
        document["objects"] = kept
    }
    damaged.append((label, try! JSONSerialization.data(withJSONObject: document)))
}
func identifier(_ change: [String: String], of row: [String: Any]) -> [String: Any] {
    (row["persistentIdentifier"] as! [String: Any]).merging(change) { $1 }
}
tampered("a key above the counter") { document, _ in document["counters"] = ["Person": 1] }
tampered("a negative counter") { document, list in document["counters"] = ["Person": -1]; list = [] }
tampered("a counter of an unknown entity") { document, _ in document["counters"] = ["Person": 2, "Ghost": 1] }
tampered("an unknown entity") { document, _ in
    var objects = document["objects"] as! [String: Any]
    objects["Ghost"] = [Any]()
    document["objects"] = objects
}
tampered("an identifier twice") { _, list in list.append(list[0]) }
tampered("another store's identifier") { _, list in list[0]["persistentIdentifier"] = identifier(["storeIdentifier": "x"], of: list[0]) }
tampered("another entity's identifier") { _, list in list[0]["persistentIdentifier"] = identifier(["entityName": "Ghost"], of: list[0]) }
tampered("a key that is not canonical") { _, list in list[0]["persistentIdentifier"] = identifier(["primaryKey": "01"], of: list[0]) }
tampered("key zero") { _, list in list[0]["persistentIdentifier"] = identifier(["primaryKey": "0"], of: list[0]) }
tampered("a reference to no row") { _, list in
    list[0]["friend"] = ["type": "ref", "value": identifier(["primaryKey": "99"], of: list[0])]
}
tampered("a member that is no row") { _, list in
    list[0]["others"] = ["type": "refs", "value": [identifier(["primaryKey": "99"], of: list[0])]]
}
tampered("an unknown property") { _, list in list[0]["colour"] = ["type": "null"] }
tampered("a relationship holding text") { _, list in list[0]["friend"] = ["type": "string", "value": "x"] }
tampered("an attribute holding a reference") { _, list in list[0]["name"] = ["type": "ref"] }
tampered("a to-one holding members") { _, list in list[0]["friend"] = ["type": "refs", "value": [Any]()] }
tampered("a to-many holding one") { _, list in list[0]["others"] = ["type": "ref", "value": list[0]["persistentIdentifier"]!] }
tampered("a bad second row") { _, list in list[1]["name"] = ["type": "int", "value": "x"] }
for (label, data) in damaged {
    let path = folder() + "/s.store"
    write(data, path)
    refused(label, path)
    refused("\(label), read only", path, allowsSave: false)
}
let other = folder() + "/s.store"
let document = try! JSONSerialization.jsonObject(with: contents) as! [String: Any]
write(try! JSONSerialization.data(withJSONObject: document), other)
check(names(try open(other)) == "one,two", "rewriting the JSON alone does not damage the file")

// A store open while its file stops being one: every call fails and nothing is written.
for (label, data) in [("junk", Data(repeating: 0x41, count: 100)), ("emptied", Data()), ("another store", bytes(first)!)] {
    let path = folder() + "/s.store"
    let open1 = try open(path)
    let id = try insert(open1, [named("kept")])[0]
    let kept = row(open1, id)!
    write(data, path)
    fails("fetch after \(label)", with: SwiftDataError.loadIssueModelContainer) { _ = try open1.current() }
    fails("save after \(label)", with: SwiftDataError.loadIssueModelContainer) { _ = try save(open1, updated: [kept]) }
    fails("delete after \(label)", with: SwiftDataError.loadIssueModelContainer) {
        try open1.delete(DataStoreBatchDeleteRequest<Person>(editingState: state, predicate: nil, includeSubclasses: true))
    }
    fails("erase after \(label)", with: SwiftDataError.loadIssueModelContainer) { try open1.erase() }
    check(bytes(path) == data, "\(label): nothing was written")
}

alarm(0)

try manager.removeItem(atPath: root)
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
