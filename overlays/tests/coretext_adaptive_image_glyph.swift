// CoreText overlay: AttributedString.AdaptiveImageGlyph storage, equality, hashing and Codable, and the conversions
// to and from CTAdaptiveImageGlyph, called through their mangled names as a client that declares them itself does.
// Exits non-zero on failure.

import CoreText
import Foundation
import _DarlingCoreTextShims

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

extension CTAdaptiveImageGlyph {
	@_silgen_name("$sSo20CTAdaptiveImageGlyphC8CoreTextE09_adaptivebC014convertingFromAB10Foundation16AttributedStringVACE08AdaptivebC0V_tFZ")
	static func convertingFromMangledName(_ adaptiveImageGlyph: AttributedString.AdaptiveImageGlyph) -> CTAdaptiveImageGlyph
}

@_silgen_name("$s10Foundation16AttributedStringV8CoreTextE18AdaptiveImageGlyphV15_convertingFromAFSo010CTAdaptivegH0C_tcfC")
func adaptiveImageGlyph(convertingFrom glyph: CTAdaptiveImageGlyph) -> AttributedString.AdaptiveImageGlyph

// The metadata accessor of the struct, called by SwiftUI-era clients through CoreText by its mangled name.
@_silgen_name("$s10Foundation16AttributedStringV8CoreTextE18AdaptiveImageGlyphVMa")
func adaptiveImageGlyphMetadata(_ request: Int) -> (UnsafeRawPointer?, Int)
check(adaptiveImageGlyphMetadata(0).0 == unsafeBitCast(AttributedString.AdaptiveImageGlyph.self as Any.Type, to: UnsafeRawPointer.self), "AdaptiveImageGlyph metadata accessor is exported")

check(AttributedString.AdaptiveImageGlyph(imageContent: Data([0, 0, 0, 0])).contentIdentifier == "", "garbage data does not trap, identifier is empty")
check(AttributedString.AdaptiveImageGlyph(imageContent: Data()).contentDescription == "", "description is empty")
check(AttributedString.AdaptiveImageGlyph.contentType.identifier == "public.heic", "content type is public.heic")

let content = Data([0, 0, 0, 0x18] + Array("ftypheic".utf8))
let glyph = AttributedString.AdaptiveImageGlyph(imageContent: content)
check(glyph.imageContent == content, "image content round trip")
check(glyph == AttributedString.AdaptiveImageGlyph(imageContent: content), "equal content, equal glyphs")
check(glyph.hashValue == AttributedString.AdaptiveImageGlyph(imageContent: content).hashValue, "equal content, equal hashes")
check(glyph != AttributedString.AdaptiveImageGlyph(imageContent: content + [1]), "different content, different glyphs")
check(Set([glyph, glyph, AttributedString.AdaptiveImageGlyph(imageContent: Data())]).count == 2, "usable in a Set")

do {
	let encoded = try JSONEncoder().encode(glyph)
	check(String(decoding: encoded, as: UTF8.self).contains("\"imageContent\":\"\(content.base64EncodedString(options: []))\""), "Codable writes the image content under imageContent")
	// Key order is unspecified on macOS (probe X32), so only the key set and the value types are checked.
	let object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any]
	check(object.map { Set($0.keys) } == ["imageContent", "contentIdentifier", "contentDescription"], "Codable keys are exactly imageContent, contentIdentifier, contentDescription")
	check(object?["imageContent"] is String && object?["contentIdentifier"] is String && object?["contentDescription"] is String, "all three values are strings")
	check(try JSONDecoder().decode(AttributedString.AdaptiveImageGlyph.self, from: encoded) == glyph, "Codable round trip")
	let list = try PropertyListEncoder().encode([glyph])
	check(try PropertyListDecoder().decode([AttributedString.AdaptiveImageGlyph].self, from: list) == [glyph], "property list round trip")
} catch {
	check(false, "Codable threw \(error)")
}

let ctGlyph = CTAdaptiveImageGlyph.convertingFromMangledName(glyph)
check(ctGlyph.imageContent == content, "conversion to CTAdaptiveImageGlyph keeps the content")
check(ctGlyph.conforms(to: CTAdaptiveImageProviding.self), "CTAdaptiveImageGlyph provides adaptive images")
check(ctGlyph.isEqual(CTAdaptiveImageGlyph.convertingFromMangledName(glyph)), "conversions of equal glyphs are equal")
check(adaptiveImageGlyph(convertingFrom: ctGlyph) == glyph, "converting back from CTAdaptiveImageGlyph keeps the content")

exit(failures == 0 ? 0 : 1)
