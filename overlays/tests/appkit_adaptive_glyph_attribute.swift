// AttributeScopes.AppKitAttributes.AdaptiveImageGlyphAttribute through the AppKit overlay: name, run boundaries (the attribute
// only sticks to U+FFFC), conformances, the scope property and the NSAdaptiveImageGlyph conversions. Exits non-zero on failure.
import AppKit
import CoreText

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

typealias Glyph = AttributedString.AdaptiveImageGlyph
typealias Key = AttributeScopes.AppKitAttributes.AdaptiveImageGlyphAttribute

check(Key.name == "CTAdaptiveImageProvider", "name")
check(Key.runBoundaries == .character("\u{FFFC}"), "run boundaries are the object replacement character")
check(Key.self is any CodableAttributedStringKey.Type && Key.self is any ObjectiveCConvertibleAttributedStringKey.Type, "conformances")
check(Key.Value.self == Glyph.self && Key.ObjectiveCValue.self == NSAdaptiveImageGlyph.self, "value types")

let glyph = Glyph(imageContent: Data([1, 2, 3]))

var plain = AttributedString("a\u{FFFC}b")
let objectChar = plain.index(afterCharacter: plain.startIndex)
let afterObject = plain.index(afterCharacter: objectChar)
plain[plain.startIndex..<objectChar][Key.self] = glyph
check(plain.runs.allSatisfy { $0[Key.self] == nil }, "set on an ordinary character is dropped")
plain[objectChar..<afterObject][Key.self] = glyph
let carriers = plain.characters.indices.filter { plain[$0..<plain.index(afterCharacter: $0)][Key.self] != nil }
check(carriers == [objectChar], "only the U+FFFC carries the attribute")

check(Key.inheritedByAddedText == false, "added text does not inherit the attribute")
var grown = AttributedString("a\u{FFFC}")
grown[grown.index(afterCharacter: grown.startIndex)..<grown.endIndex][Key.self] = glyph
grown.characters.append(contentsOf: "bc")
check(grown.runs.filter { $0[Key.self] != nil }.count == 1 && grown.characters.count == 4, "characters appended after the glyph do not carry it")

let ns = NSAdaptiveImageGlyph(glyph)
check(ns.imageContent == glyph.imageContent, "conversion to NSAdaptiveImageGlyph keeps the content")
check(Glyph(ns) == glyph, "conversion back keeps the content")
check((try? Key.value(for: try Key.objectiveCValue(for: glyph))) == glyph, "key conversions round trip")

exit(failures == 0 ? 0 : 1)
