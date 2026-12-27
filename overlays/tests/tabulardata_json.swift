// SPDX-License-Identifier: Apache-2.0
// JSON reading and writing and the text description. Build the overlay module, then: swiftc tabulardata_json.swift -I <module dir> -L <lib dir> -lTabularData

import Foundation
import TabularData

var failures = 0
func check(_ condition: @autoclosure () -> Bool, _ message: String, line: Int = #line) {
	if !condition() {
		failures += 1
		print("FAIL line \(line): \(message)")
	}
}

// Apple's framework is not held to the checks in here: it writes the keys of a JSON object in no stable order (X142),
// and behaviour without a measurement on a Mac is this overlay's own choice. They run when built on Linux and on Darling.
func darlingOnly(_ body: () throws -> Void) rethrows {
	#if os(Linux)
	try body()
	#else
	if FileManager.default.fileExists(atPath: "/Volumes/SystemRoot") { try body() }
	#endif
}

let source = #"[{"id":1,"price":1.5,"ok":true,"when":"2021-03-04","tags":["a","b"],"name":"xé\n"},{"id":2,"price":3,"ok":false,"when":null,"tags":[],"name":"y","extra":{"k":1}}]"#
let frame = try DataFrame(jsonData: Data(source.utf8))
check(frame.shape.rows == 2 && frame.columns.map(\.name) == ["extra", "id", "name", "ok", "price", "tags", "when"], "columns ordered by name")
check(frame["id"].wrappedElementType == Int.self && frame["price"].wrappedElementType == Double.self, "number types")
check(frame["price", Double.self][1] == 3, "integer widens to double")
check(frame["ok"].map { $0 as? Int } == [1, 0] && frame["when"].wrappedElementType == String.self && frame["when"][1] == nil, "booleans, date text and null")
check(frame["tags"].wrappedElementType == [Any?].self && frame["extra"].wrappedElementType == [String: Any?].self, "array and object columns")
let tags = "\(frame["tags", [Any?].self][0] ?? [])"
check(tags == "[Optional(a), Optional(b)]", "array cells: \(tags)")
check(frame["name"][0] as? String == "x\u{e9}\n", "string escapes")

let typed = try DataFrame(jsonData: Data(source.utf8), columns: ["name", "id"], types: ["id": .double])
check(typed.columns.map(\.name) == ["name", "id"] && typed["id"].wrappedElementType == Double.self, "column selection and explicit type")

let read = try DataFrame(jsonData: Data(#"[{"a":1}]"#.utf8), types: ["a": .boolean])
check(read["a"][0] as? Bool == true, "1 read as boolean")
func failure(_ text: String, types: [String: JSONType] = [:]) -> JSONReadingError? {
	do { _ = try DataFrame(jsonData: Data(text.utf8), types: types) } catch let error as JSONReadingError { return error } catch {}
	return nil
}
if case .unsupportedStructure? = failure(#"{"a":1}"#) {} else { check(false, "top-level object") }
if case .unsupportedStructure? = failure("[1]") {} else { check(false, "array of scalars") }
if case .incompatibleValues(let column)? = failure(#"[{"a":1},{"a":"x"}]"#) { check(column == "a", "incompatible column") } else { check(false, "incompatible") }
if case .wrongType(let row, let column, let expected, _)? = failure(#"[{"a":1},{"a":"x"}]"#, types: ["a": .integer]) { check(row == 1 && column == "a" && expected == .boolean, "wrongType") } else { check(false, "wrongType") }
for (text, type, wanted, cell) in [
	(#"[{"a":1.5}]"#, JSONType.integer, JSONType.boolean, "1.5"),
	(#"[{"a":1}]"#, .string, .string, "1"),
	(#"[{"a":1}]"#, .date, .date, "1"),
] {
	let found = failure(text, types: ["a": type])
	if case .wrongType(let row, let column, let expected, let value)? = found { check(row == 0 && column == "a" && expected == wanted && "\(value)" == cell, "typed error: \(value) \(expected)") } else { check(false, "typed error: \(text)") }
}
if case .failedToParse(let row, let column, let type, let contents)? = failure(#"[{"a":"nope"}]"#, types: ["a": .date]) { check(row == 0 && column == "a" && type == .date && contents == "nope", "failedToParse") } else { check(false, "failedToParse") }

var out = DataFrame()
out.append(column: Column(name: "n", contents: [1, nil]))
out.append(column: Column(name: "s", contents: ["q\"", "z"]))
out.append(column: Column(name: "d", contents: [Date(timeIntervalSince1970: 0), nil]))
let compact = String(decoding: try out.jsonRepresentation(), as: UTF8.self)
darlingOnly { check(compact == #"[{"n":1,"s":"q\"","d":"1970-01-01T00:00:00Z"},{"n":null,"s":"z","d":null}]"#, "compact JSON: \(compact)") }
var sorted = JSONWritingOptions()
sorted.sortKeys = true
let sortedText = String(decoding: try out.jsonRepresentation(options: sorted), as: UTF8.self)
check(sortedText.hasPrefix(#"[{"d":"1970-01-01T00:00:00Z","n":1"#), "sorted keys")
var pretty = JSONWritingOptions()
pretty.prettyPrint = true
let prettyText = String(decoding: try out.jsonRepresentation(options: pretty), as: UTF8.self)
check(prettyText.contains("\n"), "pretty print")
let again = try DataFrame(jsonData: try out.jsonRepresentation())
check(again["n"][0] as? Int == 1 && again["d"].wrappedElementType == Date.self, "round trip")

// Written dates, measured on macOS 26: Julian before 1582-10-15, no fraction, a sign or more digits where needed
let dateTexts: [(Double, String)] = [
	(-62_135_769_600, "0001-01-01"), (-14_825_808_000, "1500-03-01"), (-12_219_379_200, "1582-10-04"), (-12_219_292_800, "1582-10-15"),
	(-62_167_392_000, "0000-01-01"), (-62_198_928_000, "-0001-01-01"), (253_402_300_800, "10000-01-01"), (0.5, "1970-01-01"),
]
for (seconds, day) in dateTexts {
	var written = DataFrame()
	written.append(column: Column(name: "d", contents: [Date(timeIntervalSince1970: seconds)]))
	let json = String(decoding: try written.jsonRepresentation(), as: UTF8.self), csv = String(decoding: try written.csvRepresentation(), as: UTF8.self)
	check(json == "[{\"d\":\"\(day)T00:00:00Z\"}]" && csv == "d\n\(day)T00:00:00Z\n", "written date: \(json) \(csv)")
}

// Dates without types, measured on macOS 26
for (text, seconds) in [
	("2021-03-04T05:06:07Z", 1_614_834_367), ("2021-03-04T05:06:07+01:00", 1_614_830_767), ("2021-03-04T05:06:07+0100", 1_614_830_767),
	("2021-02-30T05:06:07Z", 1_614_661_567), ("2021-03-04T24:00:00Z", 1_614_902_400), ("20210304T050607Z", 1_614_834_367),
	("2021-3-4T5:6:7Z", 1_614_834_367), (" 2021-03-04T05:06:07Z", 1_614_834_367), ("0001-01-01T00:00:00Z", -62_135_769_600),
	("0000-01-01T00:00:00Z", -62_167_392_000), ("1500-03-01T00:00:00Z", -14_825_808_000), ("1582-10-04T00:00:00Z", -12_219_379_200),
	("1582-10-10T00:00:00Z", -12_218_860_800), ("1582-10-15T00:00:00Z", -12_219_292_800), ("1600-01-01T00:00:00Z", -11_676_096_000),
	("2021-03-04T05:06:07+01", 1_614_830_767),
] {
	let cell = try DataFrame(jsonData: Data(#"[{"a":"\#(text)"}]"#.utf8))["a"][0] as? Date
	check(cell?.timeIntervalSince1970 == Double(seconds), "date \(text): \(String(describing: cell))")
}
for text in [
	"2021-03-04T05:06:07.123Z", "2021-03-04T05:06:07", "2021-03-04 05:06:07Z", "2021-03-04", "2021-13-04T05:06:07Z",
	"2021-03-04T05:06:60Z", "2021-03-04t05:06:07z",
] {
	let type = try DataFrame(jsonData: Data(#"[{"a":"\#(text)"}]"#.utf8))["a"].wrappedElementType
	check(type == String.self, "text \(text)")
}
let dates = #"[{"a":"2021-03-04T05:06:07Z"},{"a":null},{"a":"2022-03-04T05:06:07Z"}]"#
let datesType = try DataFrame(jsonData: Data(dates.utf8))["a"].wrappedElementType
check(datesType == Date.self, "dates and null")
let dateAndText = #"[{"a":"2021-03-04T05:06:07Z"},{"a":"x"}]"#
let mixedType = try DataFrame(jsonData: Data(dateAndText.utf8))["a"].wrappedElementType
check(mixedType == String.self, "date and text")

// Encodings and trailing commas, measured on macOS 26. The bytes are written out: Foundations differ on byte order marks
let one = Array(#"[{"a":1}]"#.utf8)
func encoded(_ width: Int, bigEndian: Bool, mark: [UInt8] = []) -> Data {
	let zeros = [UInt8](repeating: 0, count: width - 1)
	return Data(mark + one.flatMap { bigEndian ? zeros + [$0] : [$0] + zeros })
}
for (name, data) in [
	("UTF-8 with a mark", Data([0xEF, 0xBB, 0xBF] + one)), ("UTF-16LE", encoded(2, bigEndian: false)), ("UTF-16BE", encoded(2, bigEndian: true)),
	("UTF-16LE with a mark", encoded(2, bigEndian: false, mark: [0xFF, 0xFE])), ("UTF-16BE with a mark", encoded(2, bigEndian: true, mark: [0xFE, 0xFF])),
	("UTF-32LE", encoded(4, bigEndian: false)), ("UTF-32BE", encoded(4, bigEndian: true)),
	("comma after an element", Data(#"[{"a":1},]"#.utf8)), ("comma after a member", Data(#"[{"a":1,}]"#.utf8)),
] {
	let found = try? DataFrame(jsonData: data)
	check(found?.shape.rows == 1 && found?["a"][0] as? Int == 1, "accepted input: \(name)")
}
for (name, data) in [
	("UTF-32 with a mark", encoded(4, bigEndian: false, mark: [0xFF, 0xFE, 0, 0])), ("only a comma", Data("[,]".utf8)),
	("two commas", Data(#"[{"a":1},,]"#.utf8)),
] {
	check((try? DataFrame(jsonData: data)) == nil, "rejected input: \(name)")
}

// Many keys, to catch a quadratic reader
let manyKeys = "[{" + (0 ..< 8000).map { "\"k\($0)\":1" }.joined(separator: ",") + "}]"
let keysStart = Date()
let keyColumns = try DataFrame(jsonData: Data(manyKeys.utf8)).shape.columns
check(keyColumns == 8000 && Date().timeIntervalSince(keysStart) < 5, "many keys")

// Measured on macOS 26.1: X142
check(JSONReadingOptions().dateParsers.count == 2, "two default date parsers")
// The sentences are this overlay's own.
darlingOnly {
	let wrong = failure(#"[{"a":1}]"#, types: ["a": .string])?.description
	check(wrong == "Row 0, column 'a': '1' is not of the type string.", "JSON error text: \(wrong ?? "no error")")
	let ragged = CSVReadingError.wrongNumberOfColumns(row: 1, columns: 2, expected: 3).description
	check(ragged == "Row 1 has 2 values for 3 columns.", "CSV error text: \(ragged)")
}
if case .incompatibleValues(let column)? = failure(#"[{"a":"hello"},{"a":42}]"#) { check(column == "a", "text and a number") } else { check(false, "text and a number") }
if case .unsupportedStructure? = failure(#"{"z":[1,2,3]}"#) {} else { check(false, "object of arrays") }
for text in ["{bad json", "123"] {
	do {
		_ = try DataFrame(jsonData: Data(text.utf8))
		check(false, "\(text) throws")
	} catch {
		check(!(error is JSONReadingError) && "\(error)".contains("Domain=NSCocoaErrorDomain Code=3840"), "\(text): \(error)")
	}
}
let stamp = Date(timeIntervalSince1970: 1_577_934_245)
var measured = DataFrame()
measured.append(column: Column<Int>(name: "z", contents: [1, nil]))
measured.append(column: Column<Double>(name: "a", contents: [1.0, 2.5]))
measured.append(column: Column<Date>(name: "d", contents: [stamp, nil]))
measured.append(column: Column<String>(name: "s", contents: ["hi", nil]))
var options = JSONWritingOptions()
options.sortKeys = true
let measuredSorted = String(decoding: try measured.jsonRepresentation(options: options), as: UTF8.self)
check(measuredSorted == #"[{"a":1,"d":"2020-01-02T03:04:05Z","s":"hi","z":1},{"a":2.5,"d":null,"s":null,"z":null}]"#, "sorted JSON: \(measuredSorted)")
options.sortKeys = false
options.prettyPrint = true
let measuredPretty = String(decoding: try measured.jsonRepresentation(options: options), as: UTF8.self)
darlingOnly { check(measuredPretty == "[\n  {\n    \"z\" : 1,\n    \"a\" : 1,\n    \"d\" : \"2020-01-02T03:04:05Z\",\n    \"s\" : \"hi\"\n  },\n  {\n    \"z\" : null,\n    \"a\" : 2.5,\n    \"d\" : null,\n    \"s\" : null\n  }\n]", "pretty JSON: \(measuredPretty.debugDescription)") }

let nested = #"[{"a":["x",null,2],"o":{"k":"v","n":null}}]"#
var byName = JSONWritingOptions()
byName.sortKeys = true
let rewritten = String(decoding: try DataFrame(jsonData: Data(nested.utf8)).jsonRepresentation(options: byName), as: UTF8.self)
darlingOnly { check(rewritten == nested, "nested values written back: \(rewritten)") }

// Description, byte for byte as measured on macOS 26.1: X143, X144 and X155
let wideText = """
┏━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━┳━━━━━━━━━━━━━━━┓
┃   ┃ s                                                  ┃ n         ┃ x             ┃
┃   ┃ <String>                                           ┃ <Int>     ┃ <Double>      ┃
┡━━━╇━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━╇━━━━━━━━━━━╇━━━━━━━━━━━━━━━┩
│ 0 │ nil                                                │ 1,234,567 │ 1,234,567.891 │
│ 1 │ aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa… │       nil │           nil │
│ 2 │ ok                                                 │        42 │          3.14 │
└───┴────────────────────────────────────────────────────┴───────────┴───────────────┘
3 rows, 3 columns

"""
let bigText = """
┏━━━━┳━━━━━━━┳━━━━━━━━━━┓
┃    ┃ num   ┃ txt      ┃
┃    ┃ <Int> ┃ <String> ┃
┡━━━━╇━━━━━━━╇━━━━━━━━━━┩
│ 0  │     1 │ row1     │
│ 1  │   nil │ row2     │
│ 2  │     3 │ nil      │
│ 3  │     4 │ row4     │
│ 4  │     5 │ row5     │
│ 5  │     6 │ row6     │
│ 6  │     7 │ row7     │
│ 7  │     8 │ row8     │
│ 8  │     9 │ row9     │
│ 9  │    10 │ row10    │
│ 10 │    11 │ row11    │
│ 11 │    12 │ row12    │
│ 12 │    13 │ row13    │
│ 13 │    14 │ row14    │
│ 14 │    15 │ row15    │
│ 15 │    16 │ row16    │
│ 16 │    17 │ row17    │
│ 17 │    18 │ row18    │
│ 18 │    19 │ row19    │
│ 19 │    20 │ row20    │
┢╍╍╍╍┷╍╍╍╍╍╍╍┷╍╍╍╍╍╍╍╍╍╍┪
┇ ...                   ┇
┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛
25 rows, 2 columns

"""
let columnText = """
┏━━━━━━━┓
┃ num   ┃
┃ <Int> ┃
┡━━━━━━━┩
│     1 │
│   nil │
│     3 │
│     4 │
│     5 │
│     6 │
│     7 │
│     8 │
│     9 │
│    10 │
│    11 │
│    12 │
│    13 │
│    14 │
│    15 │
│    16 │
│    17 │
│    18 │
│    19 │
│    20 │
┢╍╍╍╍╍╍╍┪
┇ 5 mo… ┇
┗╍╍╍╍╍╍╍┛

"""
let summaryText = """
┏━━━┳━━━━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━━┳━━━━━━━━━━━━━━┳━━━━━━━━━━━━━┳━━━━━━━━━━━┳━━━━━━━━━━━┓
┃   ┃ column   ┃ mean     ┃ std      ┃ min      ┃ max      ┃ median   ┃ Q1       ┃ Q3       ┃ mode         ┃ uniqueCount ┃ noneCount ┃ someCount ┃
┃   ┃ <String> ┃ <Double> ┃ <Double> ┃ <Double> ┃ <Double> ┃ <Double> ┃ <Double> ┃ <Double> ┃ <Array<Any>> ┃ <Int>       ┃ <Int>     ┃ <Int>     ┃
┡━━━╇━━━━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━━╇━━━━━━━━━━━━━━╇━━━━━━━━━━━━━╇━━━━━━━━━━━╇━━━━━━━━━━━┩
│ 0 │ i        │      2,2 │  0,83666 │      1,0 │      3,0 │      2,0 │      2,0 │      3,0 │ [2, 3]       │           4 │         1 │         5 │
│ 1 │ d        │      2,8 │  1,30384 │      1,0 │      4,0 │      3,0 │      2,0 │      4,0 │ [4.0]        │           5 │         1 │         5 │
│ 2 │ s        │      nil │      nil │      nil │      nil │      nil │      nil │      nil │ ["b", "a"]   │           4 │         1 │         5 │
│ 3 │ b        │      nil │      nil │      nil │      nil │      nil │      nil │      nil │ [true]       │           3 │         1 │         5 │
└───┴──────────┴──────────┴──────────┴──────────┴──────────┴──────────┴──────────┴──────────┴──────────────┴─────────────┴───────────┴───────────┘
4 rows, 12 columns

"""
let countsText = """
┏━━━┳━━━━━━━━━━┳━━━━━━━┓
┃   ┃ k        ┃ count ┃
┃   ┃ <String> ┃ <Int> ┃
┡━━━╇━━━━━━━━━━╇━━━━━━━┩
│ 0 │ b        │     2 │
│ 1 │ a        │     2 │
│ 2 │ nil      │     2 │
└───┴──────────┴───────┘
3 rows, 2 columns

"""
var english = FormattingOptions()
english.locale = Locale(identifier: "en_US")
check(FormattingOptions().maximumLineWidth == 200, "line width")
var wide = DataFrame()
wide.append(column: Column<String>(name: "s", contents: [nil, String(repeating: "a", count: 65), "ok"]))
wide.append(column: Column<Int>(name: "n", contents: [1_234_567, nil, 42]))
wide.append(column: Column<Double>(name: "x", contents: [1_234_567.891, nil, 3.14]))
check(wide.description(options: english) == wideText, "wide description:\n\(wide.description(options: english))")
var big = DataFrame()
big.append(column: Column<Int>(name: "num", contents: (1 ... 25).map { $0 == 2 ? nil : $0 }))
big.append(column: Column<String>(name: "txt", contents: (1 ... 25).map { $0 == 3 ? nil : "row\($0)" }))
check(big.description(options: english) == bigText, "25 rows:\n\(big.description(options: english))")
check(big["num", Int.self].description(options: english) == columnText, "column:\n\(big["num", Int.self].description(options: english))")
var statistics = DataFrame()
statistics.append(column: Column<Int>(name: "i", contents: [1, 2, 2, 3, 3, nil]))
statistics.append(column: Column<Double>(name: "d", contents: [1.0, 2.0, 3.0, 4.0, nil, 4.0]))
statistics.append(column: Column<String>(name: "s", contents: ["b", "a", "b", "a", nil, "c"]))
statistics.append(column: Column<Bool>(name: "b", contents: [true, false, true, false, nil, true]))
let german = FormattingOptions(locale: Locale(identifier: "de_DE"))
check(statistics.summary().description(options: german) == summaryText, "summary:\n\(statistics.summary().description(options: german))")
var groups = DataFrame()
groups.append(column: Column<String>(name: "k", contents: ["b", "a", nil, "b", "a", nil]))
let counted = groups.grouped(by: "k").counts().description(options: english)
check(counted == countsText, "group counts:\n\(counted)")
var dated = DataFrame()
dated.append(column: Column<Date>(name: "dt", contents: [stamp, nil]))
var utc = english
utc.dateFormatStyle.timeZone = TimeZone(identifier: "UTC")!
let datedText = dated.description(options: utc)
check(datedText.contains("3:04") && !datedText.contains("3:04:05") && datedText.contains("│ nil "), "date cell:\n\(datedText)")
check(out.rows[0].description.contains("1 row, 3 columns"), "row description")
var limited = FormattingOptions()
limited.maximumRowCount = 1
check(out.description(options: limited).contains("┇ ..."), "row limit")

print(failures == 0 ? "tabulardata_json: ok" : "tabulardata_json: \(failures) failure(s)")
exit(failures == 0 ? 0 : 1)
