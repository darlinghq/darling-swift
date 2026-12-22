// ListFormatStyle, the list(type:width:) shorthand, Sequence.formatted and Range<Date>.formatted(_:) through the
// Foundation overlay, under Darling.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let en = Locale(identifier: "en_US")
let items = ["red", "green", "blue"]

// StringStyle has no public initializer (SDK Foundation.swiftinterface), so the style comes from the list(type:) shorthand.
let and = ListFormatStyle<StringStyle, [String]>.list(type: .and).locale(en)
check(and.format(items) == "red, green, and blue", "and list in English: \(and.format(items))")
check(and.format(["red", "green"]) == "red and green", "and list of two")
check(and.format(["red"]) == "red", "and list of one")
check(and.format([]) == "", "empty list")

var or = and
or.listType = .or
check(or.format(items) == "red, green, or blue", "or list: \(or.format(items))")

var narrow = and
narrow.width = .narrow
check(narrow.format(items) == "red, green, blue", "narrow and list: \(narrow.format(items))")
var short = and
short.width = .short
check(short.format(["red", "green"]) == "red & green", "short and list of two: \(short.format(["red", "green"]))")

let shorthand: ListFormatStyle<StringStyle, [String]> = .list(type: .or, width: .standard)
check(shorthand.listType == .or && shorthand.width == .standard, "list(type:width:) sets both")
check(items.formatted(shorthand.locale(en)) == "red, green, or blue", "Sequence.formatted(_:) with the shorthand")
check(["a", "b"].formatted(.list(type: .and).locale(en)) == "a and b", "implicit member list(type:)")

struct IntStyle: FormatStyle {
    func format(_ value: Int) -> String { "#\(value)" }
}
let numbered = ListFormatStyle<IntStyle, [Int]>(memberStyle: IntStyle()).locale(en)
check(numbered.format([1, 2, 3]) == "#1, #2, and #3", "member style formats each element")

let deLocale = Locale(identifier: "de_DE")
check(and.locale(deLocale).format(items) == "red, green und blue", "German list: \(and.locale(deLocale).format(items))")

check(ListFormatStyle<StringStyle, [String]>.ListType.and.rawValue == 0 && ListFormatStyle<StringStyle, [String]>.Width.narrow.rawValue == 2,
      "raw values")
let encoded = try JSONEncoder().encode(ListFormatStyle<StringStyle, [String]>.Width.short)
check(String(decoding: encoded, as: UTF8.self) == "1", "Width encodes as its raw value")

struct DateRangeStyle: FormatStyle {
    func format(_ value: Range<Date>) -> String { "\(Int(value.upperBound.timeIntervalSince(value.lowerBound)))s" }
}
let start = Date(timeIntervalSince1970: 0)
check((start..<start.addingTimeInterval(90)).formatted(DateRangeStyle()) == "90s", "Range<Date>.formatted(_:)")

print(failures == 0 ? "PASS: list format style" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
