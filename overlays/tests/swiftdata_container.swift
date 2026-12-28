// SPDX-License-Identifier: Apache-2.0
// SwiftData: ModelContainer's initializers, checks, stores, main context, erase and release. Rows are written through the
// internal request initializers, so this uses the -enable-testing build. Marker: SWIFTOVL-SWIFTDATA-C071
import Darwin
import Foundation
@_spi(SwiftDataPrivate) @testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-C071"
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

// The directory of this run, the only thing removed at the end. It is also the home directory, so that a configuration
// without a URL never reaches a real default store.
var template = Array((NSTemporaryDirectory() + "/swiftdata-container.XXXXXX").utf8CString)
let root = URL(fileURLWithPath: String(cString: mkdtemp(&template)!)).resolvingSymlinksInPath().path
setenv("HOME", root, 1)
setenv("CFFIXED_USER_HOME", root, 1)

final class A: PersistentModel {
    var persistentBackingData: any BackingData<A>
    init(backingData: any BackingData<A>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [.init(name: "name", keypath: \A.name, defaultValue: "")] }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
}
final class B: PersistentModel {
    var persistentBackingData: any BackingData<B>
    init(backingData: any BackingData<B>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] { [.init(name: "name", keypath: \B.name, defaultValue: "")] }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
}
final class Parent: PersistentModel {
    var persistentBackingData: any BackingData<Parent>
    init(backingData: any BackingData<Parent>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "child", keypath: \Parent.child, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var child: A? { get { getValue(forKey: \.child) } set { setValue(forKey: \.child, to: newValue) } }
}
enum V1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] { [A.self] }
}
enum Plan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [V1.self] }
    static var stages: [MigrationStage] { [] }
}

struct MemorySnapshot: DataStoreSnapshot {
    let persistentIdentifier: PersistentIdentifier
    init(from backingData: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData]) {
        persistentIdentifier = backingData.persistentModelID!
    }
    func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]?) -> MemorySnapshot { self }
}
struct MemoryConfiguration: DataStoreConfiguration {
    typealias Store = MemoryStore
    var name: String
    var schema: Schema?
    var identifier = "memory-store"
    var fails = false
    var invalid = false
    func validate() throws { if invalid { throw CocoaError(.featureUnsupported) } }
}
var erased: [String] = []
final class MemoryStore: DataStore {
    typealias Configuration = MemoryConfiguration
    typealias Snapshot = MemorySnapshot
    let configuration: MemoryConfiguration
    var identifier: String { configuration.identifier }
    var schema: Schema { configuration.schema! }
    let plan: (any SchemaMigrationPlan.Type)?
    required init(_ configuration: MemoryConfiguration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws {
        if configuration.fails { throw CocoaError(.fileReadUnknown) }
        self.configuration = configuration
        plan = migrationPlan
    }
    func erase() throws { erased.append(configuration.name) }
    func fetch<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, MemorySnapshot> {
        DataStoreFetchResult(descriptor: request.descriptor, fetchedSnapshots: [])
    }
    func save(_ request: DataStoreSaveChangesRequest<MemorySnapshot>) throws -> DataStoreSaveChangesResult<MemorySnapshot> {
        DataStoreSaveChangesResult(for: identifier)
    }
}

let manager = FileManager.default
let ab = Schema([A.self, B.self])
let onlyA = Schema([A.self])
var folders = 0
func folder() -> String {
    folders += 1
    let path = "\(root)/\(folders)"
    try! manager.createDirectory(atPath: path, withIntermediateDirectories: false)
    return path
}
func bytes(_ path: String) -> Data? { manager.contents(atPath: path) }
let junk = Data(repeating: 0x41, count: 100)
func disk(_ name: String, _ path: String, _ types: [any PersistentModel.Type]? = [A.self], allowsSave: Bool = true) -> ModelConfiguration {
    ModelConfiguration(name, schema: types.map { Schema($0) }, url: URL(fileURLWithPath: path), allowsSave: allowsSave)
}
func memory(_ name: String, _ types: [any PersistentModel.Type]? = nil) -> ModelConfiguration {
    ModelConfiguration(name, schema: types.map { Schema($0) }, isStoredInMemoryOnly: true)
}
func open(_ schema: Schema, _ configurations: [ModelConfiguration]) throws -> ModelContainer {
    try ModelContainer(for: schema, configurations: configurations)
}
func store(_ container: ModelContainer, _ entity: String) -> DefaultStore { container.store(for: entity) as! DefaultStore }
let state = EditingState()
func insert(_ container: ModelContainer, _ entity: String) throws {
    let row = DefaultSnapshot(persistentIdentifier: .temporary(entityName: entity), values: ["name": .string("x")])
    _ = try store(container, entity).save(DataStoreSaveChangesRequest(inserted: [row], updated: [], deleted: [], editingState: state))
}
func count(_ container: ModelContainer, _ entity: String) -> Int { try! store(container, entity).current().orderedRows(of: entity).count }

func fails<E: Error & Equatable>(_ label: String, _ expected: E, _ body: () throws -> Void) {
    do { try body(); check(false, "\(label): nothing thrown") } catch { check(error as? E == expected, "\(label): \(error)") }
}
func throwsCocoa(_ label: String, _ code: CocoaError.Code, _ body: () throws -> Void) {
    do { try body(); check(false, "\(label): nothing thrown") } catch { check((error as? CocoaError)?.code == code, "\(label): \(error)") }
}

// Every initializer.
func initializers() throws {
    let one = try ModelContainer(for: A.self, B.self, configurations: memory("m"))
    check(one.schema.entities.map(\.name).sorted() == ["A", "B"] && one.migrationPlan == nil, "types and a configuration")
    check(one.configurations.map(\.name) == ["m"] && one.configurations.first?.schema == one.schema, "a configuration without a schema gets the container's")
    check(one.datastoresByIdentifier.count == 1 && one.datastoresByIdentifier.allSatisfy { $0.key == $0.value.identifier }, "stores are filed by identifier")
    let two = try ModelContainer(for: ab, migrationPlan: Plan.self, configurations: memory("a", [A.self]), memory("b", [B.self]))
    check(two.schema == ab && two.migrationPlan == Plan.self && two.datastoresByIdentifier.count == 2, "a schema, a plan and two configurations")
    check(two.configurations.count == 2 && two.configurations.contains(memory("a", [A.self])), "the given configurations come back")
    let three = try ModelContainer(for: onlyA, configurations: [memory("m")])
    check(three.migrationPlan == nil && three.configurations.count == 1, "a schema and an array")
    let four = try ModelContainer(for: A.self, configurations: MemoryConfiguration(name: "custom"))
    let custom = four.datastoresByIdentifier["memory-store"] as? MemoryStore
    check(custom?.configuration.schema == onlyA && custom?.plan == nil, "types and a custom configuration, which gets the schema")
    check(four.configurations.isEmpty, "a custom configuration is not among the ModelConfigurations")
    let five = try ModelContainer(for: ab, configurations: [MemoryConfiguration(name: "custom", schema: onlyA), memory("b", [B.self])] as [any DataStoreConfiguration])
    check(five.store(for: "A") is MemoryStore && five.store(for: "B") is DefaultStore && five.store(for: "C") == nil, "each entity goes to its configuration's store")
    let parent = try ModelContainer(for: Parent.self, configurations: memory("m"))
    check(parent.schema.entities.map(\.name).sorted() == ["A", "Parent"] && parent.store(for: "A") != nil, "a related type is part of the schema")
    let versioned = try ModelContainer(for: Schema(versionedSchema: V1.self), migrationPlan: Plan.self, configurations: disk("v", folder() + "/v.store"))
    check(versioned.migrationPlan == Plan.self && count(versioned, "A") == 0, "a plan that ends at the current schema opens")

    let home = ModelConfiguration().url
    guard home.path.hasPrefix(root) else {
        print("SKIP: the home directory does not follow HOME, so no default store is opened")
        return
    }
    let six = try ModelContainer(for: A.self)
    check(six.configurations.map(\.url) == [home] && six.configurations.first?.name == "default" && bytes(home.path) != nil, "no configuration is the default store")
    let seven = try open(onlyA, [])
    check(seven.configurations.map(\.url) == [home], "an empty list is the default store")
}

// Every error, and what it leaves on disk.
func errors() throws {
    let dir = folder()
    let new = dir + "/new.store", second = dir + "/second.store", bad = dir + "/junk.store"
    check(manager.createFile(atPath: bad, contents: junk), "the test wrote a file")
    func refused(_ label: String, _ expected: SwiftDataError, _ schema: Schema, _ configurations: [ModelConfiguration]) {
        fails(label, expected) { _ = try open(schema, configurations) }
        check(bytes(new) == nil && bytes(second) == nil && bytes(bad) == junk, "\(label): no file is made or changed")
    }
    refused("two unnamed configurations", .duplicateConfiguration, ab, [memory("default", [A.self]), memory("default", [B.self])])
    refused("two equal names", .duplicateConfiguration, ab, [disk("x", new), disk("x", second, [B.self])])
    try manager.createSymbolicLink(atPath: dir + "/link", withDestinationPath: dir)
    refused("one file twice", .duplicateConfiguration, ab, [disk("x", new), disk("y", dir + "/link/new.store", [B.self])])
    refused("an entity outside the container's", .configurationSchemaNotFoundInContainerSchema, onlyA, [disk("x", new, [A.self, B.self])])
    refused("a long name", .configurationFileNameTooLong, ab, [disk("x", new), disk(String(repeating: "n", count: 256), second, [B.self])])
    refused("a bad name", .configurationFileNameContainsInvalidCharacters, ab, [disk("x", new), disk("a/b", second, [B.self])])
    refused("a duplicate before an unknown entity", .duplicateConfiguration, onlyA, [disk("x", new), disk("x", second, [B.self])])
    refused("an unknown entity before a bad name", .configurationSchemaNotFoundInContainerSchema, onlyA, [disk("a/b", new, [B.self])])
    refused("a bad name before a junk file", .configurationFileNameContainsInvalidCharacters, ab, [disk("x", bad), disk("a/b", new, [B.self])])
    refused("an entity nobody keeps", .loadIssueModelContainer, ab, [disk("x", new)])
    refused("a junk file after a new one", .loadIssueModelContainer, ab, [disk("x", new), disk("y", bad, [B.self])])
    refused("a missing read-only file after a new one", .loadIssueModelContainer, ab, [disk("x", new), disk("y", second, [B.self], allowsSave: false)])

    let old = folder() + "/old.store"
    try autoreleasepool { try insert(try open(onlyA, [disk("x", old)]), "A") }
    let before = bytes(old)
    refused("another schema after a new file", .loadIssueModelContainer, ab, [disk("x", new, [A.self]), disk("y", old, [B.self])])
    refused("a junk file after an old one", .loadIssueModelContainer, ab, [disk("x", old), disk("y", bad, [B.self])])
    check(bytes(old) == before, "the old store is unchanged")

    refused("a type that now reaches another", .loadIssueModelContainer, Schema([Parent.self]), [disk("x", old, [Parent.self])])

    let link = dir + "/link.store", file = folder() + "/file"
    check(manager.createFile(atPath: file, contents: junk), "the test wrote a file")
    try manager.createSymbolicLink(atPath: link, withDestinationPath: dir + "/nowhere")
    refused("a dangling link", .loadIssueModelContainer, ab, [disk("x", new), disk("y", link, [B.self])])
    refused("a file as parent folder", .loadIssueModelContainer, ab, [disk("x", new), disk("y", file + "/s.store", [B.self])])
    let remote = ModelConfiguration("y", schema: Schema([B.self]), url: URL(string: "https://host.invalid/s.store")!)
    refused("a URL of no file", .loadIssueModelContainer, ab, [disk("x", new), remote])
    let base = Schema.Entity("Base", subentities: Schema.Entity("Derived"))
    let inherited = Schema(Schema([A.self]).entities[0], base)
    let withBase = ModelConfiguration("y", schema: Schema(base), url: URL(fileURLWithPath: second))
    refused("an entity with subentities", .loadIssueModelContainer, inherited, [disk("x", new), withBase])

    let target = folder() + "/target"
    check(manager.createFile(atPath: target, contents: Data()), "the test wrote a file")
    try manager.createSymbolicLink(atPath: target + ".store", withDestinationPath: target)
    check((try? open(onlyA, [disk("x", target + ".store")])) != nil && bytes(target)?.isEmpty == false, "a link to an empty file is a new store")

    let copy = folder() + "/copy.store"
    try manager.copyItem(atPath: old, toPath: copy)
    fails("a store and its copy", SwiftDataError.duplicateConfiguration) { _ = try open(onlyA, [disk("x", old), disk("y", copy)]) }
    check(bytes(old) == before && bytes(copy) == before, "both are unchanged")

    func custom(_ label: String, _ configurations: [any DataStoreConfiguration], _ expected: SwiftDataError) {
        fails(label, expected) { _ = try ModelContainer(for: ab, configurations: configurations) }
        check(bytes(new) == nil, "\(label): no file is made")
    }
    custom("a custom store that fails", [MemoryConfiguration(name: "c", schema: onlyA, fails: true), disk("x", new, [B.self])], .loadIssueModelContainer)
    custom("two stores with one identifier", [MemoryConfiguration(name: "c", schema: onlyA), MemoryConfiguration(name: "d", schema: Schema([B.self]))], .duplicateConfiguration)
    throwsCocoa("a custom configuration's own check", .featureUnsupported) {
        let configurations: [any DataStoreConfiguration] = [disk("x", new), MemoryConfiguration(name: "c", schema: Schema([B.self]), invalid: true)]
        _ = try ModelContainer(for: ab, configurations: configurations)
    }
    check(bytes(new) == nil, "no file is made before the check")
    let empty = folder() + "/empty.store"
    check(manager.createFile(atPath: empty, contents: Data()), "the test wrote a file")
    check((try? open(onlyA, [disk("x", empty)])) != nil && bytes(empty)?.isEmpty == false, "an empty file is a new store")
}

// Two configurations for one entity, and two containers for one file.
func sharing() throws {
    let dir = folder()
    let wide = dir + "/wide.store", narrow = dir + "/narrow.store"
    let both = [disk("zz", wide, [A.self, B.self]), disk("aa", narrow)]
    let container = try open(ab, both)
    check(store(container, "A").configuration.name == "zz", "a shared entity goes to the configuration with most entities")
    check(store(try open(ab, [both[1], both[0]]), "A").configuration.name == "zz", "also when it comes second")
    check(store(try open(onlyA, [disk("x", dir + "/x.store"), disk("y", dir + "/y.store")]), "A").configuration.name == "x", "and to the first among equals")
    try insert(container, "A")
    let wideRows = count(try open(ab, [both[0]]), "A"), narrowRows = count(try open(onlyA, [both[1]]), "A")
    check(wideRows == 1 && narrowRows == 0, "and only there")

    let first = try open(onlyA, [disk("x", narrow)]), second = try open(onlyA, [disk("x", narrow)])
    check(first == first && first != second, "a container equals itself only")
    try insert(first, "A")
    try insert(second, "A")
    check(count(first, "A") == 2 && count(second, "A") == 2, "two containers on one file see each other's rows")
}

func parent(_ path: String) -> String { URL(fileURLWithPath: path).deletingLastPathComponent().path }

/// One of two stores cannot be erased, first and second in the order of erasing: the other keeps its rows.
func spoiled(_ label: String, _ code: CocoaError.Code?, allowsSave: Bool = true, _ spoil: (String) throws -> Void) throws {
    for (good, bad) in [("a", "b"), ("b", "a")] {
        let kept = folder() + "/kept.store", path = folder() + "/bad.store"
        try autoreleasepool { try insert(try open(ab, [disk("x", kept), disk("y", path, [B.self])]), "B") }
        let container = try open(ab, [disk(good, kept), disk(bad, path, [B.self], allowsSave: allowsSave)])
        try insert(container, "A")
        let before = bytes(kept)
        try spoil(path)
        let left = bytes(path)
        if let code {
            throwsCocoa("erase, \(label)", code) { try container.erase() }
        } else {
            fails("erase, \(label)", SwiftDataError.loadIssueModelContainer) { try container.erase() }
        }
        container.deleteAllData()
        check(bytes(kept) == before && bytes(path) == left, "\(label): neither store is written")
        try manager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: parent(path))
    }
}

func erasing() throws {
    let dir = folder()
    let one = dir + "/one.store", two = dir + "/two.store"
    let both = [disk("one", one), disk("two", two, [B.self])]
    let container = try open(ab, both)
    let identifiers = Set(container.datastoresByIdentifier.keys)
    for round in ["erase", "deleteAllData"] {
        try insert(container, "A")
        try insert(container, "B")
        if round == "erase" { try container.erase() } else { container.deleteAllData() }
        check(count(container, "A") == 0 && count(container, "B") == 0 && bytes(one) != nil && bytes(two) != nil, "\(round) empties every store and keeps the files")
        let again = try open(ab, both)
        check(count(again, "A") == 0 && count(again, "B") == 0 && Set(again.datastoresByIdentifier.keys) == identifiers, "\(round): reopened, still empty")
        try insert(container, "A")
        check(count(try open(ab, both), "A") == 1, "\(round): a save afterwards is kept")
    }

    if geteuid() == 0 {
        print("SKIP: root writes read-only files and folders")
    } else {
        try spoiled("a read-only file", .fileWriteNoPermission) { try manager.setAttributes([.posixPermissions: 0o444], ofItemAtPath: $0) }
        try spoiled("a read-only folder", .fileWriteNoPermission) { try manager.setAttributes([.posixPermissions: 0o555], ofItemAtPath: parent($0)) }
    }
    try spoiled("a vanished file", CocoaError.Code(rawValue: 134030)) { try manager.removeItem(atPath: $0) }
    try spoiled("a foreign file", nil) { try junk.write(to: URL(fileURLWithPath: $0)) }
    try spoiled("a store that may not save", .fileWriteNoPermission, allowsSave: false) { _ in }

    let inMemory = try open(onlyA, [memory("m")])
    try insert(inMemory, "A")
    try inMemory.erase()
    check(count(inMemory, "A") == 0, "erase empties a store in memory")
    try insert(inMemory, "A")
    check(count(inMemory, "A") == 1, "which can be saved to afterwards")

    erased = []
    let custom = try ModelContainer(for: onlyA, configurations: [MemoryConfiguration(name: "c")])
    try custom.erase()
    custom.deleteAllData()
    check(erased == ["c", "c"], "a custom store erases itself")

    let reset = try open(ab, both)
    reset.configurations = []
    check(reset.configurations.isEmpty, "the configurations can be set")
    reset.datastoresByIdentifier = [:]
    check(reset.datastoresByIdentifier.isEmpty && reset.store(for: "B") == nil, "and the stores")

    let gone = try open(ab, both)
    try insert(gone, "B")
    let before = bytes(two)
    gone.invalidate()
    check(gone.datastoresByIdentifier.isEmpty && gone.store(for: "B") == nil && gone.schema == ab, "invalidate lets the stores go")
    fails("erase after invalidate", SwiftDataError.loadIssueModelContainer) { try gone.erase() }
    gone.deleteAllData()
    check(bytes(two) == before, "and touches no file")
    check(ModelContainer.remoteChange == ModelContainer.remoteChange && !ModelContainer.remoteChange.rawValue.isEmpty, "remoteChange has a name")
}

@MainActor func contexts() throws {
    weak var weakContainer: ModelContainer?
    weak var weakContext: ModelContext?
    var context: ModelContext?
    do {
        let container = try open(onlyA, [memory("m")])
        weakContainer = container
        context = ModelContext(container)
        check(context?.container === container && context?.autosaveEnabled == true, "a context knows its container and autosaves")
        check(context! == context! && context! != ModelContext(container), "a context equals itself only")
    }
    check(weakContainer != nil, "a context keeps its container")
    context = nil
    check(weakContainer == nil, "which goes with the last one")

    var container: ModelContainer? = try open(onlyA, [memory("m")])
    weakContainer = container
    do {
        let main = container!.mainContext
        weakContext = main
        check(main === container!.mainContext && main.container === container && main.autosaveEnabled, "one main context, which autosaves")
        main.autosaveEnabled = false
    }
    check(weakContext != nil && container!.mainContext.autosaveEnabled == false, "the container keeps its main context")
    context = container!.mainContext
    container = nil
    check(weakContainer == nil, "the main context does not keep the container")
    context = nil
    check(weakContext == nil, "and neither is left")

    do {
        let other = try open(onlyA, [memory("m")])
        weakContext = ModelContext(other)
        check(weakContext == nil, "the container does not keep other contexts")
    }
}

do {
    try initializers()
    try errors()
    try sharing()
    try erasing()
    try MainActor.assumeIsolated { try contexts() }
} catch {
    check(false, "unexpected error: \(error)")
}
try? manager.removeItem(atPath: root)
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
