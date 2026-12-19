// Copyright (C) 2026 Lubos Dolezel

#if FOUNDATION_LIST_SOURCE_TEST
import FoundationListSource
#else
import Foundation
#endif

struct BoxStyle: FormatStyle {
    func format(_ value: Int) -> String { "[\(value)]" }
}

func expect<T: Equatable>(_ actual: T, _ expected: T, _ description: String) {
    precondition(actual == expected, "\(description): \(actual), expected \(expected)")
    print("PASS \(description)")
}

let en = Locale(identifier: "en_US")
let fr = Locale(identifier: "fr_FR")
let items = ["pomme", "poire", "prune"]
let standard = ListFormatStyle<StringStyle, [String]>.list(type: .and, width: .standard)
expect(items.formatted(standard.locale(en)), "pomme, poire, and prune", "English conjunction")
expect(items.formatted(standard.locale(fr)), "pomme, poire et prune", "French conjunction")

let disjunction = ListFormatStyle<StringStyle, [String]>.list(type: .or).locale(en)
expect(items.formatted(disjunction), "pomme, poire, or prune", "English disjunction")

let narrow = ListFormatStyle<StringStyle, [String]>.list(type: .and, width: .narrow).locale(en)
expect(items.formatted(narrow), "pomme, poire, prune", "English narrow width")
let short = ListFormatStyle<StringStyle, [String]>.list(type: .and, width: .short).locale(en)
expect(items.formatted(short), "pomme, poire, & prune", "English short width")

expect([String]().formatted(standard), "", "empty sequence")
expect(["✈️💼"].formatted(standard), "✈️💼", "singleton preserves Unicode")
let longItem = String(repeating: "文🚀", count: 40)
expect([longItem, "final🚀"].formatted(standard.locale(en)),
       "\(longItem) and final🚀", "UTF-16 buffer resizing")

let mixed = ["English", "آخر"].formatted(standard.locale(en))
let mixedWithoutIsolates = "English and آخر"
let mixedWithIsolates = "English and \u{2068}آخر\u{2069}"
expect(mixed == mixedWithoutIsolates || mixed == mixedWithIsolates, true,
       "mixed-direction text preserves both items")
let sequence = AnySequence(items)
let sequenceStyle = ListFormatStyle<StringStyle, AnySequence<String>>.list(type: .and)
expect(sequence.formatted(), sequence.formatted(sequenceStyle), "default sequence convenience")

let custom = ListFormatStyle<BoxStyle, [Int]>.list(memberStyle: BoxStyle(), type: .or).locale(en)
expect([3, 5, 7].formatted(custom), "[3], [5], or [7]", "custom member formatting")
