// CoreText overlay: AttributedString.LineHeight, AttributedString.TextAlignment and AttributeScopes.CoreTextAttributes. SwiftUICore binds the
// metadata accessors of both types through CoreText by their mangled names, so the test calls them the same way and compares the
// result with the types' own metadata. Exits non-zero on failure.

import CoreText
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

@_silgen_name("$s10Foundation16AttributedStringV8CoreTextE10LineHeightVMa")
func lineHeightMetadata(_ request: Int) -> (UnsafeRawPointer?, Int)

@_silgen_name("$s10Foundation16AttributedStringV8CoreTextE0E9AlignmentOMa")
func textAlignmentMetadata(_ request: Int) -> (UnsafeRawPointer?, Int)

func pointer(to type: Any.Type) -> UnsafeRawPointer {
	unsafeBitCast(type, to: UnsafeRawPointer.self)
}

check(lineHeightMetadata(0).0 == pointer(to: AttributedString.LineHeight.self), "LineHeight metadata accessor is exported")
check(textAlignmentMetadata(0).0 == pointer(to: AttributedString.TextAlignment.self), "TextAlignment metadata accessor is exported")

typealias LineHeight = AttributedString.LineHeight
check(LineHeight.normal == LineHeight.normal, "equal line heights")
// As observed on macOS 26.7.3: normal and loose are the multiples 1.2 and 1.5.
check(LineHeight.normal == LineHeight.multiple(factor: 1.2), "normal is multiple(1.2)")
check(LineHeight.loose == LineHeight.multiple(factor: 1.5), "loose is multiple(1.5)")
check(LineHeight.variable != LineHeight.normal, "variable is not normal")
check(LineHeight.normal != LineHeight.tight && LineHeight.tight != LineHeight.loose && LineHeight.loose != LineHeight.variable, "different kinds differ")
check(LineHeight.multiple(factor: 1.5) == LineHeight.multiple(factor: 1.5), "equal factors")
check(LineHeight.multiple(factor: 1.5) != LineHeight.multiple(factor: 2), "different factors differ")
check(LineHeight.multiple(factor: 2) != LineHeight.leading(increase: 2) && LineHeight.leading(increase: 2) != LineHeight.exact(points: 2), "same number, different kind differs")
check(LineHeight.exact(points: 20).hashValue == LineHeight.exact(points: 20).hashValue, "equal line heights hash alike")
check(Set([LineHeight.tight, LineHeight.tight, LineHeight.loose]).count == 2, "usable in a Set")

check(AttributedString.TextAlignment.allCases == [.left, .center, .right], "TextAlignment cases")

do {
	for height in [LineHeight.variable, .normal, .tight, .loose, .multiple(factor: 1.25), .leading(increase: 3), .exact(points: 18)] {
		let json = try JSONEncoder().encode([height])
		check(try JSONDecoder().decode([LineHeight].self, from: json) == [height], "LineHeight JSON round trip \(height)")
	}
	for alignment in AttributedString.TextAlignment.allCases {
		let list = try PropertyListEncoder().encode([alignment])
		check(try PropertyListDecoder().decode([AttributedString.TextAlignment].self, from: list) == [alignment], "TextAlignment property list round trip \(alignment)")
	}
} catch {
	check(false, "Codable threw \(error)")
}

typealias LH = AttributeScopes.CoreTextAttributes.LineHeightAttribute
typealias TA = AttributeScopes.CoreTextAttributes.TextAlignmentAttribute

var text = AttributedString("Hello")
check(text[LH.self] == nil && text[TA.self] == nil, "no attributes are set at first")
text[LH.self] = .exact(points: 24)
text[TA.self] = .center
check(text[LH.self] == .exact(points: 24), "line height attribute is stored")
check(text[TA.self] == .center, "text alignment attribute is stored")

// runBoundaries is .paragraph: a partial-range set covers the whole paragraph and stops at its end. (Inferred boundary.)
check(LH.runBoundaries == .paragraph && TA.runBoundaries == .paragraph, "both keys have paragraph run boundaries")
var two = AttributedString("first paragraph\nsecond paragraph")
let mid = two.index(two.startIndex, offsetByCharacters: 5)
two[mid..<two.index(mid, offsetByCharacters: 3)][TA.self] = .right
let firstEnd = two.characters.firstIndex(of: "\n")!
let secondStart = two.index(afterCharacter: firstEnd)
check(two[two.startIndex..<secondStart].runs.allSatisfy { $0[TA.self] == .right }, "first paragraph is entirely set")
check(two[secondStart..<two.endIndex].runs.allSatisfy { $0[TA.self] == nil }, "second paragraph is untouched")

check(LH.name == "CoreText.LineHeight" && TA.name == "CoreText.TextAlignment", "attribute names")
check(LineHeight.tight == LineHeight.multiple(factor: 1), "tight is multiple(factor: 1)")
do {
	let enc = JSONEncoder(); enc.outputFormatting = .sortedKeys
	func json<T: Encodable>(_ v: T) throws -> String { String(decoding: try enc.encode(v), as: UTF8.self) }
	check(try json(LineHeight.exact(points: 20)) == #"{"baselineInterval":{"exact":{"points":20}}}"#, "exact encoding")
	check(try json(LineHeight.multiple(factor: 1.5)) == #"{"baselineInterval":{"multiple":{"factor":1.5}}}"#, "multiple encoding")
	check(try json(LineHeight.tight) == #"{"baselineInterval":{"multiple":{"factor":1}}}"#, "tight encoding")
	check(try json([AttributedString.TextAlignment.center]) == #"[{"center":{}}]"#, "TextAlignment encoding")
} catch {
	check(false, "encoding threw \(error)")
}

exit(failures == 0 ? 0 : 1)
