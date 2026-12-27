// AttributedString coding. Runs on macOS and on Darling.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

enum RainbowAttribute: CodableAttributedStringKey {
    typealias Value = String
    static let name = "rainbow"
}
enum PlainAttribute: AttributedStringKey { // not codable
    typealias Value = Int
    static let name = "plain"
}
struct TestAttributes: AttributeScope {
    let rainbow: RainbowAttribute
    let plain: PlainAttribute
    let foundation: AttributeScopes.FoundationAttributes
}
extension AttributeScopes {
    var test: TestAttributes.Type { TestAttributes.self }
}
struct Box: Codable {
    @CodableConfiguration(from: \.test) var text = AttributedString()
}

let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
func json<T: Encodable>(_ value: T) throws -> String { String(decoding: try encoder.encode(value), as: UTF8.self) }
func decode(_ json: String) throws -> AttributedString { try JSONDecoder().decode(AttributedString.self, from: Data(json.utf8)) }
func linked(_ text: String, _ url: String) -> AttributedString {
    var string = AttributedString(text)
    string.link = URL(string: url)
    return string
}

do {
    // Without attributes: a string. Otherwise runs: text and attributes in turn.
    check(try json([AttributedString("plain"), AttributedString()]) == #"["plain",""]"#, "a string without attributes")
    let mixed = AttributedString("a") + linked("link", "http://a.b/c") + AttributedString("z")
    let mixedJSON = #"["a",{},"link",{"NSLink":{"relative":"http://a.b/c"}},"z",{}]"#
    check(try json(mixed) == mixedJSON, "runs (\(try json(mixed)))")
    check(try decode(mixedJSON) == mixed, "decode runs")
    check(try decode(#""x""#) == AttributedString("x"), "decode a string")

    // More than ten runs share their attributes in a table.
    var ten = AttributedString(), many = AttributedString()
    for i in 0..<12 {
        let run = i % 2 == 0 ? linked("\(i)", "http://a/\(i % 4)") : AttributedString("\(i)")
        if i < 10 { ten += run }
        many += run
    }
    check(try json(ten).hasPrefix("["), "ten runs have no table")
    let manyJSON = #"{"attributeTable":[{"NSLink":{"relative":"http://a/0"}},{"NSLink":{"relative":"http://a/2"}}],"runs":["0",0,"1",{},"2",1,"3",{},"4",0,"5",{},"6",1,"7",{},"8",0,"9",{},"10",1,"11",{}]}"#
    check(try json(many) == manyJSON, "twelve runs have a table (\(try json(many)))")
    check(try decode(manyJSON) == many && decode(json(ten)) == ten, "decode ten and twelve runs")

    // Only the attributes of the scope that can be coded are written.
    var custom = AttributedString("r")
    custom[RainbowAttribute.self] = "x"
    custom[PlainAttribute.self] = 3
    check(try json(custom) == #"["r",{}]"#, "an attribute outside the default scopes is dropped")
    let boxed = try json(Box(text: custom + linked("l", "http://a")))
    check(boxed == #"{"text":["r",{"rainbow":"x"},"l",{"NSLink":{"relative":"http://a"}}]}"#, "a scope's attributes (\(boxed))")
    let unboxed = try JSONDecoder().decode(Box.self, from: Data(boxed.utf8)).text
    check(unboxed.runs.first?[RainbowAttribute.self] == "x" && unboxed.runs.first?[PlainAttribute.self] == nil, "decode a scope's attributes")

    var alternative = AttributedString("one")
    alternative.inflectionAlternative = AttributedString("other")
    check(try decode(json(alternative)).inflectionAlternative == AttributedString("other"), "round trip of an attributed string as an attribute")

    let markdown = try AttributedString(markdown: "# T\n\n- **b** [l](http://a)\n")
    check(try decode(json(markdown)) == markdown, "round trip of presentation intents")
    let list = try PropertyListEncoder().encode(["k": mixed])
    check(try PropertyListDecoder().decode([String: AttributedString].self, from: list)["k"] == mixed, "property list round trip")
} catch {
    check(false, "unexpected error \(error)")
}

// Invalid input
for (input, label) in [("[]", "no runs"), (#"["a",{},"",{}]"#, "an empty run among others"), (#"["",{"NSLink":{"relative":"x"}}]"#, "attributes of an empty text"),
                       (#"["a",0]"#, "an index without a table"), (#"{"runs":["a",1],"attributeTable":[{}]}"#, "an index outside the table"),
                       (#"["a",{"NSLink":"http://b"}]"#, "a link that is a string"), ("5", "a number")] {
    do {
        _ = try decode(input)
        check(false, "\(label) is rejected")
    } catch {
        check(error is DecodingError, "\(label) is rejected")
    }
}

print(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
