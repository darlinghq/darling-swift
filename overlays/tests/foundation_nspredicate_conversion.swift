// Copyright (C) 2026 Lubos Dolezel
//
// NSPredicate.init?(Predicate<T>): the converted predicate evaluates like the Swift one, and a predicate that
// cannot be expressed as an NSPredicate gives nil.

import Foundation

final class Person: NSObject {
    @objc dynamic var name: String
    @objc dynamic var age: Int
    @objc dynamic var tags: [String]
    var nickname: String   // not @objc: no key path string, so no NSPredicate form
    init(_ name: String, _ age: Int, tags: [String] = []) { self.name = name; self.age = age; self.tags = tags; self.nickname = name }
}

var failures = 0
func check(_ ok: Bool, _ what: String) {
    if ok { print("ok \(what)") } else { print("FAIL \(what)"); failures += 1 }
}

let people = [Person("bob", 30, tags: ["a", "b"]), Person("Alice", 25, tags: ["c"]), Person("carol", 41)]

func agrees(_ predicate: Predicate<Person>, _ what: String) {
    guard let ns = NSPredicate(predicate) else { check(false, "\(what): converts"); return }
    check(true, "\(what): converts")
    for p in people {
        let swiftResult = try? predicate.evaluate(p)
        check(swiftResult == ns.evaluate(with: p), "\(what): \(p.name)")
    }
}

// What #Predicate expands to, written out: the expansion names the module FoundationEssentials, which this overlay
// does not provide (see tests/predicate.swift).
typealias E = PredicateExpressions
let olderThan30 = Predicate<Person> { p in
    E.build_Comparison(lhs: E.build_KeyPath(root: p, keyPath: \.age), rhs: E.build_Arg(30), op: .greaterThan)
}
let isBob = Predicate<Person> { p in
    E.build_Equal(lhs: E.build_KeyPath(root: p, keyPath: \.name), rhs: E.build_Arg("bob"))
}
let youngNotCarol = Predicate<Person> { p in
    E.build_Conjunction(
        lhs: E.build_Comparison(lhs: E.build_KeyPath(root: p, keyPath: \.age), rhs: E.build_Arg(26), op: .greaterThan),
        rhs: E.build_NotEqual(lhs: E.build_KeyPath(root: p, keyPath: \.name), rhs: E.build_Arg("carol")))
}
let notOlder = Predicate<Person> { p in
    E.build_Negation(E.build_Comparison(lhs: E.build_KeyPath(root: p, keyPath: \.age), rhs: E.build_Arg(26), op: .greaterThan))
}
let byNickname = Predicate<Person> { p in
    E.build_Equal(lhs: E.build_KeyPath(root: p, keyPath: \.nickname), rhs: E.build_Arg("bob"))
}

// contains(where:) over a collection property: converts through a subquery on a key path of the collection.
let hasTagA = Predicate<Person> { p in
    E.build_contains(E.build_KeyPath(root: p, keyPath: \.tags), where: { t in E.build_Equal(lhs: t, rhs: E.build_Arg("a")) })
}

agrees(olderThan30, "age > 30")
agrees(isBob, "name == bob")
agrees(youngNotCarol, "&&")
agrees(notOlder, "!")
agrees(hasTagA, "contains(where:)")

let selected = people.filter { NSPredicate(olderThan30)!.evaluate(with: $0) }.map(\.name)
check(selected == ["carol"], "filter by converted predicate \(selected)")

// The @count side is an NSKeyPathExpression on a subquery. As on macOS 27.3, its expression type is the function type,
// the operand being other than SELF.
if let cmp = NSPredicate(hasTagA) as? NSComparisonPredicate {
    let count = cmp.leftExpression
    check(count.expressionType == .function && cmp.description.contains(".@count"), "contains(where:) @count has the type macOS reports")
    check(count.operand.expressionType == .subquery, "contains(where:) @count operand is a subquery")
} else {
    check(false, "contains(where:) converts to a comparison predicate")
}

check(NSPredicate(byNickname) == nil, "key path without @objc gives nil")

if failures > 0 { print("FAIL \(failures) failures"); exit(1) }
print("PASS nspredicate conversion")
