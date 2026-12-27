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

// The stored schema: what matters for reading is compared, the rest is not.
func item(_ type: Any.Type = Int.self, defaultValue: Any? = 0, options: [Schema.Attribute.Option] = [], extra: Bool = false,
    version: Schema.Version = Schema.Version(1, 0, 0)) -> Schema {
    let entity = Schema.Entity("Item", properties: attribute("value", type, defaultValue: defaultValue, options: options))
    if extra { entity.storedProperties.append(attribute("more", String?.self)) }
    return Schema(entity, version: version)
}
let items = folder() + "/s.store"
try insert(try open(items, item()), [["value": .int(7)]], entity: "Item")
refused("another value class", items, item(String.self, defaultValue: ""))
refused("an added property", items, item(extra: true))
refused("another optionality", items, item(Int?.self))
refused("a new uniqueness constraint", items, item(options: [.unique]))
refused("another entity", items, box(["value"]))
check((try? open(items, item(defaultValue: 5, version: Schema.Version(2, 0, 0)))) != nil, "another default and version open the same file")
let unique = folder() + "/s.store"
try insert(try open(unique, item(options: [.unique])), [["value": .int(1)], ["value": .int(2)]], entity: "Item")
let twice = String(decoding: bytes(unique)!, as: UTF8.self).replacingOccurrences(of: "\"value\":2", with: "\"value\":1")
write(Data(twice.utf8), unique)
refused("two rows with one unique value", unique, item(options: [.unique]))

// A store that may not save: it reads, never writes, never creates.
let missing = folder() + "/no/s.store"
fails("a missing file and no saving", with: SwiftDataError.loadIssueModelContainer) { _ = try open(missing, allowsSave: false) }
check(!manager.fileExists(atPath: missing) && !manager.fileExists(atPath: String(missing.dropLast("/s.store".count))), "nothing is created")
let reader = try open(good, allowsSave: false)
check(names(reader) == "one,two" && reader.identifier == store.identifier, "a store that may not save reads")
throwsCocoa("save without allowsSave", 513) { _ = try save(reader, updated: [row(reader, pair[0])!]) }
throwsCocoa("erase without allowsSave", 513) { try reader.erase() }
throwsCocoa("delete without allowsSave", 513) {
    try reader.delete(DataStoreBatchDeleteRequest<Person>(editingState: state, predicate: nil, includeSubclasses: true))
}
check(bytes(good) == contents, "and writes nothing")
try insert(store, [named("three")])
check(names(reader) == "one,two,three", "and sees what another store saved")

// What is at the path must be a file.
let occupied = folder()
fails("a directory at the path", with: SwiftDataError.loadIssueModelContainer) { _ = try open(occupied) }
let pipe = folder() + "/s.store"
check(mkfifo(pipe, 0o600) == 0, "the test makes a pipe")
fails("a pipe", with: SwiftDataError.loadIssueModelContainer) { _ = try open(pipe) }
check(info(pipe).st_mode & S_IFMT == S_IFIFO, "and the pipe stays")
let under = folder() + "/file"
write(Data([1]), under)
fails("a parent that is a file", with: SwiftDataError.loadIssueModelContainer) { _ = try open(under + "/s.store") }

// A symbolic link stays one.
let linked = folder()
_ = try open(linked + "/real.store")
symlink(linked + "/real.store", linked + "/link.store")
try insert(try open(linked + "/link.store"), [named("through")])
let target = try open(linked + "/real.store")
check(info(linked + "/link.store").st_mode & S_IFMT == S_IFLNK && names(target) == "through", "a save through a link writes its target")

// A link that leads nowhere is not replaced, at open or later.
func stillLoose(_ link: String, _ target: String) -> Bool {
    info(link).st_mode & S_IFMT == S_IFLNK && !manager.fileExists(atPath: target)
}
let loose = folder()
symlink(loose + "/gone", loose + "/s.store")
refused("a link that leads nowhere", loose + "/s.store")
refused("a link that leads nowhere, read only", loose + "/s.store", allowsSave: false)
check(stillLoose(loose + "/s.store", loose + "/gone") && temporaries(loose).isEmpty, "the link stays and nothing is made")
let turned = folder()
var turnedStore = try open(turned + "/s.store")
unlink(turned + "/s.store")
symlink(turned + "/gone", turned + "/s.store")
check((try? insert(turnedStore, [named("no")])) == nil && stillLoose(turned + "/s.store", turned + "/gone"), "a save leaves a link put in place of the file")
_ = try open(turned + "/real.store")
symlink(turned + "/real.store", turned + "/link.store")
turnedStore = try open(turned + "/link.store")
unlink(turned + "/real.store")
check((try? insert(turnedStore, [named("no")])) == nil && stillLoose(turned + "/link.store", turned + "/real.store"), "nor writes through a link whose target went")

// A schema that names an entity or a property twice.
let doubled = folder() + "/s.store"
let peopleTwice = Schema([Person.self, Person.self])
try insert(try open(doubled, peopleTwice), [named("once")])
check(names(try open(doubled, peopleTwice)) == "once", "a repeated entity reopens with its rows")
let repeated = folder() + "/s.store"
let repeatedID = try insert(try open(repeated, box(["v", "v"])), [["v": .string("x")]], entity: "Box")[0]
check(row(try open(repeated, box(["v", "v"])), repeatedID)?.values["v"] == .string("x"), "a repeated property reopens with its rows")

// No program started later inherits a descriptor of the file.
func closesOnExec(_ path: String) -> Bool {
    let file = info(path)
    let held = (Int32(0)..<256).filter { descriptor in
        var found = stat()
        return fstat(descriptor, &found) == 0 && found.st_dev == file.st_dev && found.st_ino == file.st_ino
    }
    return !held.isEmpty && held.allSatisfy { fcntl($0, F_GETFD) & FD_CLOEXEC != 0 }
}
let inherited = folder() + "/s.store"
write(contents, inherited)
let holder = try open(inherited)
check(closesOnExec(inherited), "the descriptor of a file read is closed on exec")
try insert(holder, [named("saved")])
check(closesOnExec(inherited), "and that of a file written")

// A stray temporary file is not read and not removed.
let stray = folder()
_ = try open(stray + "/s.store")
write(Data("half".utf8), stray + "/.swiftdata-stray")
try insert(try open(stray + "/s.store"), [named("fine")])
check(names(try open(stray + "/s.store")) == "fine" && temporaries(stray) == [".swiftdata-stray"], "a stray temporary file is ignored")

// A write that fails leaves the rows, the file and the directory as they were.
let full = folder()
store = try open(full + "/s.store")
let small = try insert(store, [named("small")])[0]
var before = bytes(full + "/s.store")!
var limit = rlimit()
getrlimit(RLIMIT_FSIZE, &limit)
var tight = limit
tight.rlim_cur = 100
setrlimit(RLIMIT_FSIZE, &tight)
// The signal of the failed write arrives while the temporary file is there.
var watched = full
var modeWhileWriting: mode_t = 0
signal(SIGXFSZ) { _ in
    for name in temporaries(watched) { modeWhileWriting = info(watched + "/" + name).st_mode & 0o777 }
}
var errors = 0
do { _ = try save(store, updated: [edited(row(store, small)!, ["name": .string("large")])]) } catch { errors += 1 }
signal(SIGXFSZ, SIG_IGN)
do { try insert(store, [named("more")]) } catch { errors += 1 }
do { try store.erase() } catch { errors += 1 }
do { _ = try open(full + "/new.store") } catch { errors += 1 }
setrlimit(RLIMIT_FSIZE, &limit)
check(modeWhileWriting == 0o600, "a rewrite is closed to others while it is written")
check(errors == 4, "a write over the size limit fails")
check(names(store) == "small" && bytes(full + "/s.store") == before, "a failed write changes neither memory nor file")
check(temporaries(full).isEmpty && !manager.fileExists(atPath: full + "/new.store"), "and leaves no file of its own")
let next = try insert(store, [named("after")])[0]
check(key(next) == key(small) + 1, "a failed insert used no key")

// Permissions: kept by a save; a read-only file or directory refuses it.
chmod(full + "/s.store", 0o600)
try insert(store, [named("kept")])
check(info(full + "/s.store").st_mode & 0o777 == 0o600, "a save keeps the mode of the file")
var groups = [gid_t](repeating: 0, count: 64)
let groupCount = max(0, Int(getgroups(64, &groups)))
if let another = groups.prefix(groupCount).first(where: { $0 != info(full).st_gid && $0 != info(full + "/s.store").st_gid }),
    chown(full + "/s.store", uid_t.max, another) == 0 {
    try insert(store, [named("grouped")])
    check(info(full + "/s.store").st_gid == another, "a save keeps the group of the file")
} else {
    print("ok: skipped, this user has no second group")
}
print("ok: skipped, keeping another owner, and a refused change of owner, need a second user")
let kept = names(store)
before = bytes(full + "/s.store")!
chmod(full + "/s.store", 0o400)
if access(full + "/s.store", W_OK) != 0 {
    throwsCocoa("a read-only file", 513) { try insert(store, [named("no")]) }
    check(bytes(full + "/s.store") == before && names(store) == kept, "a read-only file is left as it was")
    check(names(try open(full + "/s.store")) == kept, "and can be opened")
} else {
    print("ok: skipped, this user writes read-only files")
}
chmod(full + "/s.store", 0o600)
chmod(full, 0o500)
if access(full, W_OK) != 0 {
    do { try insert(store, [named("no")]); check(false, "a read-only directory: nothing thrown") } catch { check(true, "a read-only directory refuses a save") }
    check(bytes(full + "/s.store") == before && names(store) == kept, "and nothing changes")
} else {
    print("ok: skipped, this user writes read-only directories")
}
chmod(full, 0o700)

// A file that vanished is not made again.
let vanished = folder() + "/s.store"
store = try open(vanished)
let lost = try insert(store, [named("lost")])[0]
unlink(vanished)
check(names(store) == "lost", "a store whose file vanished still reads its rows")
throwsCocoa("save after the file vanished", 134030) { try insert(store, [named("no")]) }
throwsCocoa("erase after the file vanished", 134030) { try store.erase() }
check(!manager.fileExists(atPath: vanished) && names(store) == "lost" && row(store, lost) != nil, "and the file stays away")
check((try? save(store)) != nil, "an empty save writes nothing, so it succeeds")

// Two stores on one file see each other's changes and lose none.
let shared = folder() + "/s.store"
let a = try open(shared), b = try open(shared)
check(a.identifier == b.identifier, "two stores of one file have one identifier")
let a1 = try insert(a, [named("a1")])[0]
check(names(b) == "a1" && row(b, a1) != nil, "the other store sees a saved row")
let b1 = try insert(b, [named("b1")])[0]
let a2 = try insert(a, [named("a2")])[0]
check(key(a1) < key(b1) && key(b1) < key(a2) && names(a) == "a1,b1,a2" && names(b) == "a1,b1,a2", "alternating inserts keep every row under its own key")
_ = try save(b, updated: [edited(row(b, a1)!, ["name": .string("A1")])])
_ = try save(a, updated: [edited(row(a, b1)!, ["name": .string("B1")])])
check(names(a) == "A1,B1,a2" && names(b) == "A1,B1,a2", "alternating updates keep both")
// Text of one length, saved in quick succession: the size tells nothing.
var missed = 0
for turn in 0..<40 {
    let (writer, other) = turn % 2 == 0 ? (a, b) : (b, a)
    let value = StoredValue.string(String(format: "%02d", turn))
    _ = try save(writer, updated: [edited(row(writer, a2)!, ["name": value])])
    if row(other, a2)?.values["name"] != value { missed += 1 }
}
check(missed == 0, "a rewrite of the same size is noticed")
_ = try save(a, deleted: [row(a, a2)!])
let b2 = try insert(b, [named("b2")])[0]
check(names(a) == "A1,B1,b2" && key(b2) > key(a2), "a delete by one and an insert by the other both hold")
let untouched = info(shared).st_ino
_ = try save(a)
check(info(shared).st_ino == untouched && bytes(shared) != nil, "an empty save writes nothing")

typealias E = PredicateExpressions
let hasB = Predicate<Person> { E.build_contains(E.build_KeyPath(root: $0, keyPath: \.name), E.build_Arg("b")) }
func delete(_ store: DefaultStore, _ predicate: Predicate<Person>) throws {
    try store.delete(DataStoreBatchDeleteRequest(editingState: state, predicate: predicate, includeSubclasses: true))
}
try insert(b, [named("b3")])
var calls = 0
hook = { calls += 1 }
try delete(a, Predicate<Person> { E.build_contains(E.build_KeyPath(root: $0, keyPath: \.hooked), E.build_Arg("zz")) })
hook = {}
check(calls == rows(b).count, "a batch delete selects once, from the rows another store saved")
try delete(a, hasB)
check(names(a) == "A1,B1" && names(b) == "A1,B1", "a batch delete takes the rows another store saved")
try insert(a, [named("b4")])
let hooked = Predicate<Person> { E.build_contains(E.build_KeyPath(root: $0, keyPath: \.hooked), E.build_Arg("b")) }
var interfered = false
hook = {
    if interfered { return }
    interfered = true
    try! insert(b, [named("b5")])
    try! insert(b, [named("c")])
}
try delete(a, hooked)
check(names(a) == "A1,B1,c" && names(b) == "A1,B1,c", "a save by another store during a batch delete makes it select again")
hook = {}
try b.erase()
check(rows(a).isEmpty, "erase by one store empties the other")

// Writers wait for the lock, which another descriptor or process holds as well as a store.
let locked = folder()
store = try open(locked + "/s.store")
let lock = opendir(locked)!
check(flock(dirfd(lock), LOCK_EX) == 0, "the test takes the lock")
let done = DispatchSemaphore(value: 0)
DispatchQueue.global().async {
    try! insert(store, [named("waited")])
    done.signal()
}
check(done.wait(timeout: .now() + 0.5) == .timedOut, "a save waits for the lock")
closedir(lock)
check(done.wait(timeout: .now() + 10) == .success && names(store) == "waited", "and goes on after it")

let threads = folder() + "/s.store"
let both = [try open(threads), try open(threads)]
DispatchQueue.concurrentPerform(iterations: 2) { index in
    for turn in 0..<25 { try! insert(both[index], [named("\(index).\(turn)")]) }
}
check(Set(rows(try open(threads)).map(\.persistentIdentifier)).count == 50, "two stores on two threads lose no row")

let processes = folder() + "/s.store"
store = try open(processes)
var child = pid_t()
var spawnArguments: [UnsafeMutablePointer<CChar>?] = [strdup(arguments[0]), strdup("writer"), strdup(processes), nil]
var spawnEnvironment = ProcessInfo.processInfo.environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
check(posix_spawn(&child, arguments[0], nil, nil, &spawnArguments, &spawnEnvironment) == 0, "a second process starts")
check(seen("child0", in: store), "and saves")
try insert(store, [named("parent0")])
check(seen("child1", in: store), "and saves again after this one did")
for turn in 1..<25 { try insert(store, [named("parent\(turn)")]) }
var status: Int32 = -1
waitpid(child, &status, 0)
check(status == 0 && rows(store).count == 50 && Set(rows(store).map { key($0.persistentIdentifier) }).count == 50, "two processes lose no row")
let order = names(store).split(separator: ",")
check(order.prefix(3) == ["child0", "parent0", "child1"], "each process wrote while the other ran")
alarm(0)

try manager.removeItem(atPath: root)
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
