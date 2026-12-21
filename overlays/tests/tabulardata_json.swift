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

let source = #"[{"id":1,"price":1.5,"ok":true,"when":"2021-03-04","tags":["a","b"],"name":"xé\n"},{"id":2,"price":3,"ok":false,"when":null,"tags":[],"name":"y","extra":{"k":1}}]"#
let frame = try DataFrame(jsonData: Data(source.utf8))
check(frame.shape.rows == 2 && frame.columns.map(\.name) == ["id", "price", "ok", "when", "tags", "name", "extra"], "columns in first-seen order")
check(frame["id"].wrappedElementType == Int.self && frame["price"].wrappedElementType == Double.self, "number types")
check(frame["price", Double.self][1] == 3, "integer widens to double")
check(frame["ok"].wrappedElementType == Bool.self && frame["when"].wrappedElementType == Date.self && frame["when"][1] == nil, "bool, date and null")
check(frame["tags"].wrappedElementType == [Any].self && frame["extra"].wrappedElementType == [String: Any].self, "array and object columns")
check(frame["name"][0] as? String == "x\u{e9}\n", "string escapes")

let typed = try DataFrame(jsonData: Data(source.utf8), columns: ["name", "id"], types: ["id": .double])
check(typed.columns.map(\.name) == ["name", "id"] && typed["id"].wrappedElementType == Double.self, "column selection and explicit type")

func failure(_ text: String, types: [String: JSONType] = [:]) -> JSONReadingError? {
	do { _ = try DataFrame(jsonData: Data(text.utf8), types: types) } catch let error as JSONReadingError { return error } catch {}
	return nil
}
if case .unsupportedStructure? = failure(#"{"a":1}"#) {} else { check(false, "top-level object") }
if case .unsupportedStructure? = failure("[1]") {} else { check(false, "array of scalars") }
if case .unsupportedStructure? = failure("[{") {} else { check(false, "syntax error") }
if case .incompatibleValues(let column)? = failure(#"[{"a":1},{"a":"x"}]"#) { check(column == "a", "incompatible column") } else { check(false, "incompatible") }
if case .wrongType(let row, let column, let expected, _)? = failure(#"[{"a":1},{"a":"x"}]"#, types: ["a": .integer]) { check(row == 1 && column == "a" && expected == .integer, "wrongType") } else { check(false, "wrongType") }
if case .failedToParse(_, _, let type, let contents)? = failure(#"[{"a":"nope"}]"#, types: ["a": .date]) { check(type == .date && contents == "nope", "failedToParse") } else { check(false, "failedToParse") }

var out = DataFrame()
out.append(column: Column(name: "n", contents: [1, nil]))
out.append(column: Column(name: "s", contents: ["q\"", "z"]))
out.append(column: Column(name: "d", contents: [Date(timeIntervalSince1970: 0), nil]))
let compact = String(decoding: try out.jsonRepresentation(), as: UTF8.self)
check(compact == #"[{"n":1,"s":"q\"","d":"1970-01-01T00:00:00Z"},{"n":null,"s":"z","d":null}]"#, "compact JSON: \(compact)")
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

// Description
let text = out.description
check(text.contains("| n ") && text.contains("2 rows, 3 columns") && text.contains("nil"), "description: \(text)")
check(out["n"].description.contains("1 rows") == false && out.rows[0].description.contains("1 rows, 3 columns"), "row description")
var limited = FormattingOptions()
limited.maximumRowCount = 1
check(out.description(options: limited).contains("1 more rows"), "row limit")

print(failures == 0 ? "tabulardata_json: ok" : "tabulardata_json: \(failures) failure(s)")
exit(failures == 0 ? 0 : 1)
