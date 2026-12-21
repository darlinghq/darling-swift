// Copyright (C) 2026 Lubos Dolezel
#if FOUNDATION_SORT_SOURCE_TEST
import FoundationSortSource
#else
import Foundation
#endif

struct Row: Equatable, Sendable {
    let name: String
    let alias: String?
    let group: Int
    var reversedName: String { String(name.reversed()) }
}

func expect<T: Equatable>(_ actual: T, _ expected: T, _ scenario: String) {
    precondition(actual == expected, "\(scenario): got \(actual), expected \(expected)")
    print("PASS \(scenario)")
}

func run() {
    let second = Row(name: "file2", alias: "file2", group: 2)
    let tenth = Row(name: "file10", alias: "file10", group: 2)
    let unnamed = Row(name: "file20", alias: nil, group: 1)
    let rows = [tenth, unnamed, second]

    expect(String.StandardComparator.localizedStandard.compare("file2", "file10"), .orderedAscending, "numeric standard ordering")
    expect(String.StandardComparator.lexical.compare("file2", "file10"), .orderedDescending, "lexical ordering")
    let finder = KeyPathComparator(\Row.name)
    expect(rows.sorted(using: finder), [second, tenth, unnamed], "default key-path standard ordering")
    expect(finder, KeyPathComparator(\Row.name, order: .forward), "equal key paths and order")
    expect(finder == KeyPathComparator(\Row.name, order: .reverse), false, "unequal key-path comparator order")
    expect(finder == KeyPathComparator(\Row.reversedName), false, "unequal computed and stored key paths")
    let computed = KeyPathComparator(\Row.reversedName)
    expect(computed.compare(second, tenth), .orderedDescending, "computed key-path extraction")
    expect(rows.sorted(using: [KeyPathComparator(\Row.group), finder]), [unnamed, second, tenth], "comparator tie breaking")
    let standard = SortDescriptor(\Row.name)
    expect(standard.keyPath, \Row.name, "descriptor exposes key path")
    expect(standard.stringComparator, .localizedStandard, "descriptor default comparator")
    expect(rows.sorted(using: standard), [second, tenth, unnamed], "default descriptor standard ordering")
    let lexical = SortDescriptor(\Row.name, comparator: .lexical)
    expect(rows.sorted(using: lexical), [tenth, second, unnamed], "explicit descriptor comparator")
    let reverseLexical = SortDescriptor(\Row.name, comparator: .lexical, order: .reverse)
    expect(rows.sorted(using: reverseLexical), [unnamed, second, tenth], "explicit reverse descriptor ordering")
    expect(rows.sorted(using: SortDescriptor(\Row.alias)), [unnamed, second, tenth], "optional descriptor nil first")
    expect(rows.sorted(using: KeyPathComparator(\Row.alias, order: .reverse)), [tenth, second, unnamed], "optional key path nil last")
}

run()
