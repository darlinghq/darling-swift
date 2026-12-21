// Copyright (C) 2026 Lubos Dolezel
//
// The names that Apple's Foundation defines under FOUNDATION_FRAMEWORK: SortDescriptor with NSObject key paths and
// the NSSortDescriptor interop, and the localized predicate expressions.

import Foundation

final class Person: NSObject {
    @objc dynamic var name: String
    @objc dynamic var age: Int
    init(_ name: String, _ age: Int) { self.name = name; self.age = age }
}

var failures = 0
func check(_ ok: Bool, _ what: String) {
    if ok { print("ok \(what)") } else { print("FAIL \(what)"); failures += 1 }
}

let people = [Person("bob", 30), Person("Alice", 25), Person("carol", 41)]

let byAge = SortDescriptor(\Person.age, order: .reverse)
check(people.sorted(using: byAge).map(\.name) == ["carol", "bob", "Alice"], "SortDescriptor NSObject Int key path")

let byName = SortDescriptor(\Person.name, comparator: .localizedStandard)
check(people.sorted(using: byName).map(\.name) == ["Alice", "bob", "carol"], "SortDescriptor String comparator")

let ns = NSSortDescriptor(byAge)
check(ns.key() == "age" && !ns.ascending(), "NSSortDescriptor from SortDescriptor")
if let back = SortDescriptor(NSSortDescriptor(key: "age", ascending: true), comparing: Person.self) {
    check(people.sorted(using: back).map(\.name) == ["Alice", "bob", "carol"], "SortDescriptor from NSSortDescriptor")
} else {
    check(false, "SortDescriptor from NSSortDescriptor")
}

let contains = PredicateExpressions.build_localizedStandardContains(
    PredicateExpressions.Value("Caf\u{e9} Noir"), PredicateExpressions.Value("cafe"))
check((try? contains.evaluate(PredicateBindings())) == true, "StringLocalizedStandardContains")
let ci = PredicateExpressions.StringCaseInsensitiveCompare(
    root: PredicateExpressions.Value("a"), other: PredicateExpressions.Value("A"))
check((try? ci.evaluate(PredicateBindings())) == .orderedSame, "StringCaseInsensitiveCompare")
let lc = PredicateExpressions.StringLocalizedCompare(
    root: PredicateExpressions.Value("a"), other: PredicateExpressions.Value("b"))
check((try? lc.evaluate(PredicateBindings())) == .orderedAscending, "StringLocalizedCompare")

exit(failures == 0 ? 0 : 1)
