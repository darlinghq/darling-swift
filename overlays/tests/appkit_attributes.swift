// AttributeScopes.AppKitAttributes and FontAttribute through the AppKit overlay, under Darling.
import AppKit

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

typealias Font = AttributeScopes.AppKitAttributes.FontAttribute

typealias Para = AttributeScopes.AppKitAttributes.ParagraphStyleAttribute

check(Font.name == "NSFont", "FontAttribute.name")
check(Para.name == "NSParagraphStyle", "ParagraphStyleAttribute.name")
check(Para.Value.self == NSParagraphStyle.self, "ParagraphStyleAttribute.Value is NSParagraphStyle")
check(Font.Value.self == NSFont.self, "FontAttribute.Value is NSFont")
check(Font.self is any AttributedStringKey.Type, "FontAttribute is an AttributedStringKey")
// Observed on a real Mac: both keys are Decodable and Encodable, not
// ObjectiveCConvertible, and zero-size.
check(Font.self is any DecodableAttributedStringKey.Type && Font.self is any EncodableAttributedStringKey.Type, "FontAttribute is Decodable and Encodable")
check(Para.self is any DecodableAttributedStringKey.Type && Para.self is any EncodableAttributedStringKey.Type, "ParagraphStyleAttribute is Decodable and Encodable")
check(!(Font.self is any ObjectiveCConvertibleAttributedStringKey.Type), "FontAttribute is not ObjectiveCConvertible")
check(MemoryLayout<Font>.size == 0 && MemoryLayout<Para>.size == 0, "the keys are zero-size")
check(AttributeScopes.AppKitAttributes.self is any AttributeScope.Type, "AppKitAttributes is an AttributeScope")

let regular = NSFont.systemFont(ofSize: 12)
let bold = NSFont.boldSystemFont(ofSize: 12)

// Dynamic member lookup through AttributeDynamicLookup, and subscript by key type.
var text = AttributedString("hello")
text.font = regular
check(text.font === regular, "AttributedString.font round trip")
check(text[Font.self] === regular, "subscript by FontAttribute.self")
check(text.runs.first?.font === regular, "run.font")
text.font = bold
check(text.font === bold, "font replaced")
text.font = nil
check(text.font == nil, "font removed")

let style = NSParagraphStyle()
var styled = AttributedString("para")
styled.paragraphStyle = style
check(styled.paragraphStyle === style, "AttributedString.paragraphStyle round trip")
check(styled[Para.self] === style && styled.font == nil, "paragraph style leaves the font unset")

var container = AttributeContainer()
container.font = regular
check(container.font === regular, "AttributeContainer.font")
check(container[Font.self] === regular, "AttributeContainer subscript")

// The scope reaches into Foundation's attributes and carries the font through an NSAttributedString dictionary.
let link = NSURL(string: "https://example.com/a")!
let dict: [NSAttributedString.Key: Any] = [NSAttributedString.Key("NSFont"): regular, NSAttributedString.Key("NSLink"): link, NSAttributedString.Key("NSParagraphStyle"): style]
do {
    let scoped = try AttributeContainer(dict, including: \.appKit)
    check(scoped.font === regular, "scoped container converts NSFont")
    check(scoped.paragraphStyle === style, "scoped container converts NSParagraphStyle")
    check(scoped.link == (link as URL), "scoped container converts the Foundation member (link)")
    let back = try [NSAttributedString.Key: Any](scoped, including: \.appKit)
    check(back[NSAttributedString.Key("NSFont")] as? NSFont === regular, "font converts back to the dictionary")
} catch {
    check(false, "scoped initializer threw \(error)")
}

// The default table (used by the unscoped initializers) finds AppKitAttributes through AppKit.framework.
// This needs an AppKit.framework that re-exports libswiftAppKit, as Darling's installed one does.
let unscoped = AttributeContainer(dict)
check(unscoped.font === regular && unscoped.paragraphStyle === style, "default table converts NSFont and NSParagraphStyle")

// The keys' own encode and decode (Darling's Foundation has no AttributedString: Codable), through a property list and a
// JSON round trip. Observed on a real Mac: the value is an
// NSKeyedArchiver archive (secure coding is inferred, not observed), written as Data by a property list encoder and as its base64 string by JSON; the archive is
// version 100000 with the single top-level key "root", and an NSFont archive lists the classes NSFont and NSObject.
struct FontBox: Codable {
    let font: NSFont
    init(_ font: NSFont) { self.font = font }
    func encode(to encoder: Encoder) throws { try Font.encode(font, to: encoder) }
    init(from decoder: Decoder) throws { font = try Font.decode(from: decoder) }
}
struct StyleBox: Codable {
    let style: NSParagraphStyle
    init(_ style: NSParagraphStyle) { self.style = style }
    func encode(to encoder: Encoder) throws { try Para.encode(style, to: encoder) }
    init(from decoder: Decoder) throws { style = try Para.decode(from: decoder) }
}

struct ArchiveShape {
    var archiver: String?
    var version: Int?
    var top: [String]
    var classes: Set<String>
}

func archiveShape(_ data: Data) -> ArchiveShape? {
    guard let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else { return nil }
    var classes = Set<String>()
    for object in plist["$objects"] as? [Any] ?? [] {
        if let entry = object as? [String: Any], let names = entry["$classes"] as? [String] { classes.formUnion(names) }
    }
    let archiver = plist["$archiver"] as? String
    let version = plist["$version"] as? Int
    let topDictionary = plist["$top"] as? [String: Any]
    let top: [String] = topDictionary.map { Array($0.keys).sorted() } ?? []
    return ArchiveShape(archiver: archiver, version: version, top: top, classes: classes)
}

do {
    let encoder = PropertyListEncoder()
    encoder.outputFormat = .binary
    let encoded = try encoder.encode([FontBox(bold)])
    let list = try PropertyListSerialization.propertyList(from: encoded, options: [], format: nil) as? [Any]
    let archive = list?.first as? Data
    let shape = archive.flatMap(archiveShape)
    check(archive != nil, "a property list encoder writes the font as Data")
    check(shape?.archiver == "NSKeyedArchiver" && shape?.version == 100000 && shape?.top == ["root"],
          "the archive is an NSKeyedArchiver archive, version 100000, top key root (\(String(describing: shape)))")
    check(shape?.classes == ["NSFont", "NSObject"], "the archive lists exactly NSFont and NSObject (\(shape?.classes.sorted() ?? []))")
    let fonts = try PropertyListDecoder().decode([FontBox].self, from: encoded)
    check(fonts.count == 1 && fonts[0].font.fontName == bold.fontName && fonts[0].font.pointSize == bold.pointSize,
          "FontAttribute decodes the property list back to an NSFont")
} catch {
    check(false, "FontAttribute property list round trip threw \(error)")
}
do {
    let json = try JSONEncoder().encode([FontBox(bold)])
    let strings = try JSONSerialization.jsonObject(with: json) as? [String]
    let archive = strings?.first.flatMap { Data(base64Encoded: $0) }
    check(strings?.count == 1 && archive != nil && archiveShape(archive!)?.top == ["root"], "JSON writes the same archive as a base64 string")
    let fonts = try JSONDecoder().decode([FontBox].self, from: json)
    check(fonts.count == 1 && fonts[0].font.fontName == bold.fontName && fonts[0].font.pointSize == bold.pointSize,
          "FontAttribute decodes the JSON back to an NSFont")
} catch {
    check(false, "FontAttribute JSON round trip threw \(error)")
}

// NSParagraphStyle supports secure coding, so ParagraphStyleAttribute archives it as a Mac does: an NSKeyedArchiver archive that
// lists NSParagraphStyle (and NSMutableParagraphStyle for a mutable style), written as Data by a property list encoder and as a
// base64 string by JSON, and decodes back to a style of the same class with the same settings. (macOS 26.7.3 lists only those
// classes and NSObject; Darling archive also lists the classes of the tab stops it writes, so the check is for the classes
// that must be there.)
do {
    let mutable = NSMutableParagraphStyle()
    mutable.alignment = .center
    mutable.lineSpacing = 3
    mutable.lineBreakMode = .byTruncatingTail
    let json = try JSONEncoder().encode([StyleBox(mutable)])
    let strings = try JSONSerialization.jsonObject(with: json) as? [String]
    let archive = strings?.first.flatMap { Data(base64Encoded: $0) }
    let shape = archive.flatMap(archiveShape)
    check(shape?.archiver == "NSKeyedArchiver" && shape?.version == 100000 && shape?.top == ["root"],
          "the paragraph style archive is an NSKeyedArchiver archive, version 100000, top key root (\(String(describing: shape)))")
    check(shape?.classes.isSuperset(of: ["NSMutableParagraphStyle", "NSObject", "NSParagraphStyle"]) == true,
          "the archive lists NSMutableParagraphStyle, NSParagraphStyle and NSObject (\(shape?.classes.sorted() ?? []))")
    let styles = try JSONDecoder().decode([StyleBox].self, from: json)
    let back = styles.first?.style
    check(back is NSMutableParagraphStyle && back?.alignment == .center && back?.lineSpacing == 3 && back?.lineBreakMode == .byTruncatingTail,
          "ParagraphStyleAttribute decodes the JSON back to an NSMutableParagraphStyle with the same settings")
    let plain = try PropertyListDecoder().decode([StyleBox].self, from: try { () throws -> Data in
        let encoder = PropertyListEncoder(); encoder.outputFormat = .binary; return try encoder.encode([StyleBox(NSParagraphStyle.default)])
    }())
    check(plain.count == 1 && plain[0].style.alignment == NSParagraphStyle.default.alignment, "the default style round trips through a property list")
} catch {
    check(false, "ParagraphStyleAttribute round trip threw \(error)")
}

// The color attributes (Apple documents all five as @frozen enums conforming to AttributedStringKey and the Decodable and
// Encodable keys). Value is NSColor and name the raw value of the NSAttributedString.Key of the same name.
typealias Foreground = AttributeScopes.AppKitAttributes.ForegroundColorAttribute
typealias Background = AttributeScopes.AppKitAttributes.BackgroundColorAttribute
typealias Underline = AttributeScopes.AppKitAttributes.UnderlineColorAttribute
typealias Strikethrough = AttributeScopes.AppKitAttributes.StrikethroughColorAttribute
typealias Stroke = AttributeScopes.AppKitAttributes.StrokeColorAttribute
let colorKeys: [(any AttributedStringKey.Type, NSAttributedString.Key, String, String)] = [
    (Foreground.self, .foregroundColor, "NSColor", "foregroundColor"),
    (Background.self, .backgroundColor, "NSBackgroundColor", "backgroundColor"),
    (Underline.self, .underlineColor, "NSUnderlineColor", "underlineColor"),
    (Strikethrough.self, .strikethroughColor, "NSStrikethroughColor", "strikethroughColor"),
    (Stroke.self, .strokeColor, "NSStrokeColor", "strokeColor"),
]
for (key, attributeKey, expectedName, label) in colorKeys {
    check(key.name == expectedName && key.name == attributeKey.rawValue, "\(label) name is \(expectedName)")
    check(key is any DecodableAttributedStringKey.Type && key is any EncodableAttributedStringKey.Type, "\(label) is Decodable and Encodable")
    check(!(key is any ObjectiveCConvertibleAttributedStringKey.Type), "\(label) is not ObjectiveCConvertible")
}
check(Foreground.Value.self == NSColor.self && Background.Value.self == NSColor.self && Underline.Value.self == NSColor.self
      && Strikethrough.Value.self == NSColor.self && Stroke.Value.self == NSColor.self, "the color keys have Value NSColor")
check(MemoryLayout<Foreground>.size == 0 && MemoryLayout<Background>.size == 0 && MemoryLayout<Underline>.size == 0
      && MemoryLayout<Strikethrough>.size == 0 && MemoryLayout<Stroke>.size == 0, "the color keys are zero-size")

// Darling's headers import the NSColor initializers and class properties as optionals, a Mac's do not; the helper takes either.
func some(_ color: NSColor?) -> NSColor { color! }
let red = some(NSColor.red)
let blue = some(NSColor.blue)
let green = some(NSColor.green)
let yellow = some(NSColor.yellow)
let translucentSRGB = some(NSColor(srgbRed: 0.25, green: 0.5, blue: 0.75, alpha: 0.5))
var colored = AttributedString("color")
colored.foregroundColor = red
colored.backgroundColor = blue
check(colored.foregroundColor === red && colored.backgroundColor === blue, "AttributedString.foregroundColor and backgroundColor round trip")
check(colored[Foreground.self] === red && colored.runs.first?.foregroundColor === red, "foreground color by key type and by run")
check(colored.underlineColor == nil && colored.strikethroughColor == nil && colored.strokeColor == nil, "unset color attributes read nil")
colored.underlineColor = blue
colored.strikethroughColor = red
colored.strokeColor = blue
check(colored.underlineColor === blue && colored.strikethroughColor === red && colored.strokeColor === blue, "underline, strikethrough and stroke colors round trip")
colored.foregroundColor = nil
check(colored.foregroundColor == nil && colored.backgroundColor === blue, "foreground color removed alone")
let colorDict: [NSAttributedString.Key: Any] = [
    .foregroundColor: red,
    .backgroundColor: blue,
    .underlineColor: green,
    .strikethroughColor: yellow,
    .strokeColor: translucentSRGB,
]
do {
    let scopedColors = try AttributeContainer(colorDict, including: \.appKit)
    check(scopedColors.foregroundColor === red && scopedColors.backgroundColor === blue
          && scopedColors.underlineColor === green && scopedColors.strikethroughColor === yellow
          && scopedColors.strokeColor === translucentSRGB,
          "scoped container converts all five color attributes")
    let backColors = try [NSAttributedString.Key: Any](scopedColors, including: \.appKit)
    check(backColors[.foregroundColor] as? NSColor === red && backColors[.backgroundColor] as? NSColor === blue
          && backColors[.underlineColor] as? NSColor === green && backColors[.strikethroughColor] as? NSColor === yellow
          && backColors[.strokeColor] as? NSColor === translucentSRGB,
          "all five color attributes convert back to the dictionary")
} catch {
    check(false, "scoped color initializer threw \(error)")
}
let unscopedColors = AttributeContainer(colorDict)
check(unscopedColors.foregroundColor === red && unscopedColors.backgroundColor === blue
      && unscopedColors.underlineColor === green && unscopedColors.strikethroughColor === yellow
      && unscopedColors.strokeColor === translucentSRGB,
      "default table converts all five color attributes")

struct ColorBox<Key: EncodableAttributedStringKey & DecodableAttributedStringKey>: Codable where Key.Value == NSColor {
    let color: NSColor
    init(_ color: NSColor) { self.color = color }
    func encode(to encoder: Encoder) throws { try Key.encode(color, to: encoder) }
    init(from decoder: Decoder) throws { color = try Key.decode(from: decoder) }
}
func sameSRGB(_ lhs: NSColor?, _ rhs: NSColor?) -> Bool {
    guard let a = lhs?.usingColorSpace(.sRGB), let b = rhs?.usingColorSpace(.sRGB) else { return false }
    let tolerance: CGFloat = 1e-4
    return abs(a.redComponent - b.redComponent) <= tolerance
        && abs(a.greenComponent - b.greenComponent) <= tolerance
        && abs(a.blueComponent - b.blueComponent) <= tolerance
        && abs(a.alphaComponent - b.alphaComponent) <= tolerance
}
func checkColorJSONRoundTrip<Key: EncodableAttributedStringKey & DecodableAttributedStringKey>(
    _ key: Key.Type, _ sample: NSColor, _ label: String
) where Key.Value == NSColor {
    do {
        let json = try JSONEncoder().encode([ColorBox<Key>(sample)])
        let strings = try JSONSerialization.jsonObject(with: json) as? [String]
        let archive = strings?.first.flatMap { Data(base64Encoded: $0) }
        check(archive.flatMap(archiveShape)?.top == ["root"], "\(label) JSON writes the color as a base64 NSKeyedArchiver archive")
        let back = try JSONDecoder().decode([ColorBox<Key>].self, from: json).first?.color
        check(sameSRGB(back, sample), "\(label) decodes the JSON back to the same sRGB color and alpha")
    } catch {
        check(false, "\(label) JSON round trip threw \(error)")
    }
}
func checkColorRejectsInvalidArchive<Key: EncodableAttributedStringKey & DecodableAttributedStringKey>(
    _ key: Key.Type, _ wrongArchiveJSON: Data, _ label: String
) where Key.Value == NSColor {
    do {
        _ = try JSONDecoder().decode([ColorBox<Key>].self, from: wrongArchiveJSON)
        check(false, "\(label) rejects a non-NSColor archive")
    } catch {
        check(true, "\(label) rejects a non-NSColor archive")
    }
}
checkColorJSONRoundTrip(Foreground.self, red, "ForegroundColorAttribute")
checkColorJSONRoundTrip(Foreground.self, translucentSRGB, "ForegroundColorAttribute translucent sRGB")
checkColorJSONRoundTrip(Background.self, blue, "BackgroundColorAttribute")
checkColorJSONRoundTrip(Underline.self, translucentSRGB, "UnderlineColorAttribute")
checkColorJSONRoundTrip(Strikethrough.self, green, "StrikethroughColorAttribute")
checkColorJSONRoundTrip(Stroke.self, translucentSRGB, "StrokeColorAttribute")
do {
    let fontArchiveJSON = try JSONEncoder().encode([FontBox(bold)])
    checkColorRejectsInvalidArchive(Foreground.self, fontArchiveJSON, "ForegroundColorAttribute")
    checkColorRejectsInvalidArchive(Background.self, fontArchiveJSON, "BackgroundColorAttribute")
    checkColorRejectsInvalidArchive(Underline.self, fontArchiveJSON, "UnderlineColorAttribute")
    checkColorRejectsInvalidArchive(Strikethrough.self, fontArchiveJSON, "StrikethroughColorAttribute")
    checkColorRejectsInvalidArchive(Stroke.self, fontArchiveJSON, "StrokeColorAttribute")
} catch {
    check(false, "encoding non-NSColor archive fixture threw \(error)")
}

typealias UnderlineStyle = AttributeScopes.AppKitAttributes.UnderlineStyleAttribute
check(UnderlineStyle.name == NSAttributedString.Key.underlineStyle.rawValue, "UnderlineStyleAttribute.name")
do {
    check(try UnderlineStyle.objectiveCValue(for: .single) == NSNumber(value: 1), "UnderlineStyleAttribute to Objective-C")
    check(try UnderlineStyle.value(for: NSNumber(value: 9)) == .double, "UnderlineStyleAttribute from Objective-C")
} catch {
    check(false, "UnderlineStyleAttribute conversion threw \(error)")
}
// Observed on a real Mac: the encoded value is the style's integer.
struct UnderlineBox: Codable {
    let style: NSUnderlineStyle
    init(_ style: NSUnderlineStyle) { self.style = style }
    init(from decoder: Decoder) throws { style = try UnderlineStyle.decode(from: decoder) }
    func encode(to encoder: Encoder) throws { try UnderlineStyle.encode(style, to: encoder) }
}
do {
    let data = try JSONEncoder().encode([UnderlineBox(.double)])
    check(String(decoding: data, as: UTF8.self) == "[9]", "UnderlineStyleAttribute encodes as its integer")
    check(try JSONDecoder().decode([UnderlineBox].self, from: data).first?.style == .double, "UnderlineStyleAttribute decodes")
} catch {
    check(false, "coding an underline style threw \(error)")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
