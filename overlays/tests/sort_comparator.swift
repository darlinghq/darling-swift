// SortComparator, SortOrder, KeyPathComparator and SortDescriptor through the Foundation overlay, under Darling.
// Origin of the types: apple/swift-foundation FoundationEssentials/SortComparator.swift and
// FoundationInternationalization/String/{SortDescriptor,KeyPathComparator,String+SortComparator}.swift at
// swift-6.3.3-RELEASE (the last two as the copies in overlays/Foundation, see DARLING-CHANGES.md).
// Expected output: the marker line, "ok:" lines and "PASS: sort_comparator". A libswiftFoundation without these types does not get that far:
// dyld collects names such as _$s10Foundation14SortComparatorMp and _$s10Foundation17KeyPathComparatorVMn as missing
// and the program dies (SIGSEGV in the guest).
import Foundation

let marker = "SORTCMP_B10_MARKER_7f3a9c"
print(marker)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

struct File {
    var name: String
    var size: Int
    var tag: String?
}

let files = [
    File(name: "file10", size: 30, tag: "b"),
    File(name: "File2", size: 10, tag: nil),
    File(name: "file1", size: 20, tag: "a"),
    File(name: "alpha", size: 10, tag: "a"),
]
func names(_ f: [File]) -> [String] { f.map(\.name) }

// SortOrder
check(SortOrder.forward == SortOrder.forward && SortOrder.forward != SortOrder.reverse, "SortOrder equality")
check(Set([SortOrder.forward, .reverse, .forward]).count == 2, "SortOrder hashing")

// ComparableComparator and the SortComparator protocol requirements
var intComparator = ComparableComparator<Int>()
check(intComparator.compare(1, 2) == .orderedAscending && intComparator.compare(2, 2) == .orderedSame, "ComparableComparator forward")
intComparator.order = .reverse
check(intComparator.compare(1, 2) == .orderedDescending, "ComparableComparator reverse")

// sorted(using:) with one comparator and with a list of comparators
check([3, 1, 2].sorted(using: ComparableComparator<Int>()) == [1, 2, 3], "Sequence.sorted(using: comparator)")
var ints = [3, 1, 2]
ints.sort(using: ComparableComparator<Int>(order: .reverse))
check(ints == [3, 2, 1], "MutableCollection.sort(using:) in reverse")

// String comparators: localizedStandard orders numbers by value and ignores case, lexical does not
let lexical = String.StandardComparator.lexical
let standard = String.StandardComparator.localizedStandard
check(standard.compare("file2", "file10") == .orderedAscending, "localizedStandard compares numerically")
check(standard.compare("alpha", "Beta") == .orderedAscending, "localizedStandard ignores case")
check(lexical.compare("alpha", "Beta") == .orderedDescending, "lexical is case sensitive")
// forcedOrdering (part of localizedStandard) makes strings that differ only in case unequal, for a stable sort
check(standard.compare("File1", "file1") != .orderedSame, "localizedStandard forces an order on case-only differences")
check(lexical.compare("file2", "file10") == .orderedDescending, "lexical compares code points")
check(String.Comparator(standard).compare("file2", "file10") == .orderedAscending, "String.Comparator(standardComparator)")

// .localized is not numeric: "file10" sorts before "file2"; String.Comparator(options:locale:order:) with .numeric does the reverse
let localized = String.StandardComparator.localized
check(localized.compare("file2", "file10") == .orderedDescending, "localized compares digits as characters")
check(localized.compare("a", "b") == .orderedAscending, "localized orders distinct letters")
let numericComparator = String.Comparator(options: .numeric, locale: Locale(identifier: "en_US"), order: .forward)
check(numericComparator.compare("file2", "file10") == .orderedAscending, "String.Comparator(options: .numeric)")
let plainComparator = String.Comparator(options: [], locale: Locale(identifier: "en_US"), order: .forward)
check(plainComparator.compare("file2", "file10") == .orderedDescending, "String.Comparator(options: []) is not numeric")
let reverseNumeric = String.Comparator(options: .numeric, locale: Locale(identifier: "en_US"), order: .reverse)
check(reverseNumeric.compare("file2", "file10") == .orderedDescending && reverseNumeric.order == .reverse, "String.Comparator order: .reverse")
// SortComparator.localized and .localizedStandard where Self == String.Comparator
func ordered<C: SortComparator>(_ comparator: C, _ a: String, _ b: String) -> ComparisonResult where C.Compared == String { comparator.compare(a, b) }
check(ordered(.localizedStandard, "file2", "file10") == .orderedAscending, "SortComparator.localizedStandard is numeric")
check(ordered(.localized, "file2", "file10") == .orderedDescending, "SortComparator.localized is not numeric")

// KeyPathComparator: String key paths default to localizedStandard
check(names(files.sorted(using: KeyPathComparator(\File.name))) == ["alpha", "file1", "File2", "file10"],
      "KeyPathComparator(\\.name) sorts with localizedStandard")
check(names(files.sorted(using: KeyPathComparator(\File.name, order: .reverse))) == ["file10", "File2", "file1", "alpha"],
      "KeyPathComparator reverse order")
check(names(files.sorted(using: [KeyPathComparator(\File.size), KeyPathComparator(\File.name)])) == ["alpha", "File2", "file1", "file10"],
      "KeyPathComparator list: size, then name")
check(files.sorted(using: KeyPathComparator(\File.tag)).first?.tag == nil, "KeyPathComparator over an optional puts nil first")
check(names(files.sorted(using: KeyPathComparator(\File.name, comparator: String.StandardComparator.lexical))) == ["File2", "alpha", "file1", "file10"],
      "KeyPathComparator(_:comparator:) with a lexical comparator")

// SortDescriptor
let byName = SortDescriptor(\File.name, comparator: .localizedStandard)
check(names(files.sorted(using: byName)) == ["alpha", "file1", "File2", "file10"], "SortDescriptor with localizedStandard")
let byNameReversed = SortDescriptor(\File.name, comparator: .localizedStandard, order: .reverse)
check(names(files.sorted(using: byNameReversed)) == ["file10", "File2", "file1", "alpha"], "SortDescriptor with an explicit reverse order")
check(names(files.sorted(using: [SortDescriptor(\File.size), byName])) == ["alpha", "File2", "file1", "file10"], "SortDescriptor list")
check(byName.order == .forward && byNameReversed.order == .reverse, "SortDescriptor.order")

// SortOrder is Codable (SortDescriptor of a plain Swift type is not: it needs a key string)
let orderData = try JSONEncoder().encode([SortOrder.forward, .reverse])
check((try JSONDecoder().decode([SortOrder].self, from: orderData)) == [.forward, .reverse], "SortOrder round trips through JSON")

if failures == 0 { print("PASS: sort_comparator") } else { print("FAIL: sort_comparator", failures); exit(1) }
