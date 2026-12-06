// Predicate and PredicateExpressions through the Foundation overlay, under Darling.
// Origin of the type: apple/swift-foundation FoundationEssentials/Predicate at swift-6.3.3-RELEASE, compiled as it ships.
// Expected output: nine "ok:" lines and "PASS: predicate". A libswiftFoundation without the Predicate files does not
// get that far: dyld collects the Predicate names as missing and the program dies (SIGSEGV in the guest). Frameworks that
// name Predicate<...> bind the type metadata accessor _$s10Foundation9PredicateVMa, which only the new dylib exports.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

struct Item {
    var name: String
    var count: Int
}

let items = [Item(name: "alpha", count: 3), Item(name: "beta", count: 1), Item(name: "gamma", count: 7)]

// What #Predicate expands to, written out: the expression builders are library code in libswiftFoundation. The macro itself
// cannot be used when compiling under Darling yet: its expansion names the module FoundationEssentials, which this overlay
// does not provide (the types live in the module Foundation).
typealias E = PredicateExpressions
let many = Predicate<Item> { item in
    E.build_Conjunction(
        lhs: E.build_Comparison(lhs: E.build_KeyPath(root: item, keyPath: \.count), rhs: E.build_Arg(2), op: .greaterThan),
        rhs: E.build_NotEqual(lhs: E.build_KeyPath(root: item, keyPath: \.name), rhs: E.build_Arg("gamma")))
}
check((try? many.evaluate(items[0])) == true, "Predicate matches alpha")
check((try? many.evaluate(items[1])) == false, "Predicate rejects beta")
check((try? items.filter(many).map(\.name)) == ["alpha"], "Sequence.filter(_:) with a Predicate")

// Two inputs (the parameter pack of Predicate<each Input>).
let pair = Predicate<Item, Int> { item, limit in
    E.build_Comparison(lhs: E.build_KeyPath(root: item, keyPath: \.count), rhs: limit, op: .lessThan)
}
check((try? pair.evaluate(items[1], 2)) == true && (try? pair.evaluate(items[2], 2)) == false, "Predicate with two inputs")

// The type SwiftUI names: a Predicate over URL, built without the macro.
let fileURL = Predicate<URL> { url in
    PredicateExpressions.build_Equal(
        lhs: PredicateExpressions.build_KeyPath(root: url, keyPath: \.isFileURL),
        rhs: PredicateExpressions.build_Arg(true))
}
check((try? fileURL.evaluate(URL(fileURLWithPath: "/tmp"))) == true, "Predicate<URL> accepts a file URL")
check((try? fileURL.evaluate(URL(string: "https://example.invalid/")!)) == false, "Predicate<URL> rejects an http URL")

check((try? Predicate<Item>.true.evaluate(items[0])) == true && (try? Predicate<Item>.false.evaluate(items[0])) == false,
      "Predicate.true and Predicate.false")

let metadata = String(reflecting: Predicate<URL>.self)
check(metadata.contains("Predicate"), "the metadata of Predicate<URL> is reachable: \(metadata)")
let text = String(describing: many.expression)
check(text.contains("Conjunction"), "the expression tree describes itself: \(text)")

if failures == 0 { print("PASS: predicate") } else { print("FAIL: predicate (\(failures))"); exit(1) }
