// SPDX-License-Identifier: Apache-2.0
// SwiftData: SwiftDataError and PersistentIdentifier. States Darling's behaviour where overlays/SwiftData/PROBES.md is open.
// Marker: SWIFTOVL-SWIFTDATA-7D3E
import Darwin
import Foundation
import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-7D3E"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var image = Dl_info()
if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s9SwiftData15SwiftDataErrorVMa"), dladdr(symbol, &image) != 0 {
    print("LOADED: \(marker): \(String(cString: image.dli_fname))")
}

// SwiftDataError: constants are equal to themselves, distinct from each other, hash consistently.
let errors: [SwiftDataError] = [
    .includePendingChangesWithBatchSize, .unsupportedPredicate, .unsupportedKeyPath, .sortingPendingChangesWithIdentifiers,
    .unsupportedSortDescriptor, .duplicateConfiguration, .configurationFileNameTooLong,
    .configurationFileNameContainsInvalidCharacters, .configurationSchemaNotFoundInContainerSchema, .loadIssueModelContainer,
    .modelValidationFailure, .missingModelContext, .backwardMigration, .unknownSchema, .historyTokenExpired,
    .invalidTransactionFetchRequest,
]
check(Set(errors).count == errors.count, "the 16 error constants are distinct")
check(errors.allSatisfy { $0 == $0 && $0.hashValue == $0.hashValue }, "each error equals itself and hashes stably")
check(SwiftDataError.unknownSchema != SwiftDataError.backwardMigration, "different constants differ")

func thrown(_ error: any Error) -> String {
    switch error {
    case SwiftDataError.unsupportedPredicate: return "predicate"
    case SwiftDataError.unknownSchema: return "schema"
    default: return "other"
    }
}
check(thrown(SwiftDataError.unsupportedPredicate) == "predicate", "pattern ~= matches the thrown constant")
check(thrown(SwiftDataError.unknownSchema) == "schema", "pattern ~= matches a second constant")
check(thrown(CocoaError(.fileNoSuchFile)) == "other", "pattern ~= does not match another error type")

// PersistentIdentifier.
struct Wrapper: Codable { let id: PersistentIdentifier }
if #available(macOS 15, *) {
    let a = try PersistentIdentifier.identifier(for: "store-1", entityName: "Person", primaryKey: 42)
    let b = try PersistentIdentifier.identifier(for: "store-1", entityName: "Person", primaryKey: 42)
    let c = try PersistentIdentifier.identifier(for: "store-1", entityName: "Person", primaryKey: 43)
    let d = try PersistentIdentifier.identifier(for: "store-2", entityName: "Person", primaryKey: 42)
    let e = try PersistentIdentifier.identifier(for: "store-1", entityName: "Pet", primaryKey: 42)
    check(a == b && a.hashValue == b.hashValue && a.id == b.id, "same store, entity and key are equal")
    check(a != c && a != d && a != e, "a different key, store or entity differs")
    check(a.entityName == "Person" && a.storeIdentifier == "store-1", "entityName and storeIdentifier read back")
    check(a < e && a < d && !(e < a), "ordering is by entity name, then store")
    let data = try JSONEncoder().encode(Wrapper(id: a))
    let back = try JSONDecoder().decode(Wrapper.self, from: data)
    check(back.id == a && back.id.entityName == "Person", "an identifier survives a JSON round trip")
    check(Set([a, b, c, d, e]).count == 4, "a set keeps four distinct identifiers")
    let s = try PersistentIdentifier.identifier(for: "store-1", entityName: "Person", primaryKey: "42")
    check(s != a, "the string key 42 differs from the integer key 42")
}

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
