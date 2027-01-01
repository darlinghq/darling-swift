// SPDX-License-Identifier: Apache-2.0
// CSV reading and writing. Build the overlay module, then: swiftc tabulardata_csv.swift -I <module dir> -L <lib dir> -lTabularData
// Run as: tabulardata_csv <scratch dir>; the file round trip writes into that directory.

import Foundation
import TabularData

var failures = 0
func check(_ condition: @autoclosure () -> Bool, _ message: String, line: Int = #line) {
	if !condition() {
		failures += 1
		print("FAIL line \(line): \(message)")
	}
}

func csv(_ text: String, columns: [String]? = nil, rows: Range<Int>? = nil, types: [String: CSVType] = [:], options: CSVReadingOptions = .init()) throws -> DataFrame {
	try DataFrame(csvData: Data(text.utf8), columns: columns, rows: rows, types: types, options: options)
}

// Inference and values
let frame = try csv("id,price,ok,when,name\n1,2.5,true,2021-03-04T00:00:00Z,\"Smith, A\"\n2,,false,2021-03-05T10:00:00Z,\"say \"\"hi\"\"\"\n3,4,true,2021-03-06T00:00:00Z,plain\n")
check(frame.shape.rows == 3 && frame.shape.columns == 5, "shape")
check(frame["id"].wrappedElementType == Int.self, "integer inferred")
check(frame["price"].wrappedElementType == Double.self && frame["price"][1] == nil, "double inferred with a missing cell")
check(frame["ok"].wrappedElementType == Bool.self, "boolean inferred")
check(frame["when"].wrappedElementType == Date.self, "date inferred")
check(frame["name"][0] as? String == "Smith, A" && frame["name"][1] as? String == "say \"hi\"", "quoted cells")
check((frame["when", Date.self][0])?.timeIntervalSince1970 == 1_614_816_000, "date value")
check((frame["when", Date.self][1])?.timeIntervalSince1970 == 1_614_938_400, "date and time value")

// Measured on macOS 26.1: X140 and X156
check(CSVReadingOptions().dateParsers.count == 1, "one default date parser")
let bare = try csv("d\n2020-01-02\n2020-01-03\n")
check(bare["d"].wrappedElementType == String.self, "a date without a time is text")
for text in ["1.5\nnan", "nan\ninf\n-inf", "NaN", "Infinity"] {
	let column = try csv("c\n" + text + "\n")["c"]
	check(column.wrappedElementType == Double.self, "non-finite literal \(text.debugDescription): \(column.wrappedElementType)")
}
let duplicates = try csv("a,a,a\n1,2,3\n")
check(duplicates.columns.map(\.name) == ["a", "a.1", "a.2"], "duplicate header names: \(duplicates.columns.map(\.name))")
var appended = DataFrame()
appended.append(column: Column(name: "a", contents: [1]))
appended.append(column: Column(name: "a", contents: [2]))
check(appended.columns.map(\.name) == ["a", "a.1"], "appending a taken name: \(appended.columns.map(\.name))")
for (text, found, wanted) in [("a,b,c\n1,2\n4,5,6\n", 2, 3), ("a,b\n1,2,3\n4,5\n", 3, 2)] {
	do {
		_ = try csv(text)
		check(false, "ragged rows throw")
	} catch {
		if case .wrongNumberOfColumns(let row, let columns, let expected)? = error as? CSVReadingError { check(row == 1 && columns == found && expected == wanted, "ragged row: \(error)") } else { check(false, "ragged row: \(error)") }
		check(error.localizedDescription == "\(error)", "ragged row text: \(error.localizedDescription)")
	}
}

// Line endings, blank lines, BOM, embedded newline
let messy = try csv("\u{FEFF}a,b\r\n1,\"x\ny\"\r\n\r\n2,z\r")
check(messy.shape.rows == 2 && messy["b"][0] as? String == "x\ny" && messy["b"][1] as? String == "z", "CRLF, BOM, blank line and embedded newline")

// Blank lines
let blank = try csv("a\n1\n\n3\n")
check(blank.shape.rows == 2 && blank["a"][1] as? Int == 3, "blank lines are skipped by default")
let blankKept = try csv("a\n1\n\n3\n", options: CSVReadingOptions(ignoresEmptyLines: false))
check(blankKept.shape.rows == 3 && blankKept["a"][1] == nil && blankKept["a"][2] as? Int == 3, "ignoresEmptyLines false keeps a blank line as a missing cell")
let blankCRLF = try csv("a\r\n1\r\n\r\n3\r\n")
check(blankCRLF.shape.rows == 2 && blankCRLF["a"][1] as? Int == 3, "CRLF blank line is skipped by default")
let blankCRLFKept = try csv("a\r\n1\r\n\r\n3\r\n", options: CSVReadingOptions(ignoresEmptyLines: false))
check(blankCRLFKept.shape.rows == 3 && blankCRLFKept["a"][1] == nil, "CRLF blank line kept with ignoresEmptyLines false")

// Options
var semicolon = CSVReadingOptions(delimiter: ";")
semicolon.hasHeaderRow = false
let plain = try csv("1;2\n3;4\n", options: semicolon)
check(plain.indexOfColumn("Column 0") == 0 && plain["Column 1"][1] as? Int == 4, "no header, semicolon delimiter")
let escaped = try csv("a\nx\\,y\n", options: CSVReadingOptions(usesEscaping: true))
check(escaped.shape.columns == 1 && escaped["a"][0] as? String == "x,y", "escaped delimiter")
let selected = try csv("a,b,c\n1,2,3\n4,5,6\n7,8,9\n", columns: ["c", "a"], rows: 1 ..< 3)
check(selected.columns.map(\.name) == ["c", "a"] && selected.shape.rows == 2 && selected["c"][0] as? Int == 6, "column and row selection")
let typed = try csv("a\n007\n", types: ["a": .string])
check(typed["a"][0] as? String == "007", "explicit string type keeps the text")
let floats = try csv("a\n1.5\n", options: CSVReadingOptions(floatingPointType: .float))
check(floats["a"].wrappedElementType == Float.self, "float type for floating point")

// Pack initialiser
let id = ColumnID("id", Int.self)
let name = ColumnID("name", String.self)
let packed = try DataFrame(csvData: Data("id,name\n1,x\n".utf8), columns: id, name)
check(packed[id][0] == 1 && packed[name][0] == "x", "ColumnID pack")

// Errors
func error(_ text: String, types: [String: CSVType] = [:], columns: [String]? = nil, rows: Range<Int>? = nil) -> CSVReadingError? {
	do { _ = try csv(text, columns: columns, rows: rows, types: types) } catch let error as CSVReadingError { return error } catch {}
	return nil
}
if case .wrongNumberOfColumns(let row, let count, let expected)? = error("a,b\n1\n") { check(row == 1 && count == 1 && expected == 2, "wrong column count values") } else { check(false, "wrong column count") }
if case .misplacedQuote? = error("a\nx\"y\n") {} else { check(false, "misplaced quote") }
if case .misplacedQuote? = error("a\n\"x\n") {} else { check(false, "unterminated quote") }
if case .failedToParse(let row, let column, let type, _)? = error("a,b\n1,x\n", types: ["b": .integer]) { check(row == 1 && column == 1 && type == .integer, "failedToParse row \(row)") } else { check(false, "failedToParse") }
if case .failedToParse(let row, _, _, _)? = error("a,b\n1,2\n3,x\n", types: ["b": .integer], rows: 1 ..< 2) { check(row == 2, "failedToParse row with a row range: \(row)") } else { check(false, "failedToParse in a row range") }
if case .missingColumn(let missing)? = error("a\n1\n", columns: ["zz"]) { check(missing == "zz", "missingColumn") } else { check(false, "missingColumn") }
let clamped = try csv("a\n1\n", rows: 0 ..< 5)
check(clamped.shape.rows == 1, "a range past the end is cut short")
let inside = try csv("a\n1\n2\n", rows: 1 ..< 9)
check(inside["a"][0] as? Int == 2, "a range that starts inside")
let none = try csv("a\n1\n", rows: 1 ..< 1)
check(none.shape.rows == 0, "an empty range at the end")
let beyond = error("a\n1\n", rows: 3 ..< 5)
if case .outOfBounds(let requested, let actual)? = beyond { check(requested == 4 && actual == 2, "start past the end: \(requested) \(actual)") } else { check(false, "start past the end") }
check(error("a\n\u{0}\n") == nil, "a control character is data")
// Line breaks, delimiters and quotes before a combining accent, measured on macOS 26
var accents = DataFrame()
accents.append(column: Column(name: "s", contents: ["a,\u{301}b", "q\"\u{301}z", "n\n\u{301}", "r\r\u{301}"]))
let accented = String(decoding: try accents.csvRepresentation(), as: UTF8.self)
check(accented.unicodeScalars.elementsEqual("s\na,\u{301}b\nq\"\u{301}z\n\"n\n\u{301}\"\n\"r\r\u{301}\"\n".unicodeScalars), "accents: \(accented.debugDescription)")

// Quotes followed by a combining accent, byte for byte as measured on macOS 26
var quotes = DataFrame()
quotes.append(column: Column(name: "s", contents: ["q\"\u{301}z", "\"\u{301}", "a\"b", ",\u{301}", "x\"\u{301}y\"z"]))
let quotedText = String(decoding: try quotes.csvRepresentation(), as: UTF8.self)
let quotedBytes = "s\nq\"\u{301}z\n\"\u{301}\n\"a\"\"b\"\n,\u{301}\n\"x\"\u{301}y\"\"z\"\n"
check(quotedText.utf8.elementsEqual(quotedBytes.utf8), "quotes: \(quotedText.debugDescription)")

// Not measured: bytes that are not UTF-8 in a column of another type than data are an error
do {
	_ = try DataFrame(csvData: Data("a\n".utf8) + Data([0xFF, 0x0A]), types: ["a": .string])
	check(false, "non-UTF-8 text throws")
} catch CSVReadingError.badEncoding {
} catch {
	check(false, "non-UTF-8 text: \(error)")
}

// Bytes that are not UTF-8 make a data column; only the header throws (measured).
let binary = try DataFrame(csvData: Data([0x61, 0x0A, 0x78, 0x0A, 0x79, 0xFF, 0x0A]))
check(binary["a"].wrappedElementType == Data.self && binary["a", Data.self][0] == Data([0x78]) && binary["a", Data.self][1] == Data([0x79, 0xFF]), "data column: \(binary)")
do {
	_ = try DataFrame(csvData: Data([0xFF, 0x0A, 0x31, 0x0A]))
	check(false, "bad header")
} catch {
	if case .badEncoding(let row, let column, let contents)? = error as? CSVReadingError { check(row == 0 && column == 0 && contents == Data([0xFF]), "bad header: \(error)") } else { check(false, "bad header: \(error)") }
}
check(error("a,b\n1,2\n")?.description == nil, "no error")

// Writing and round trip
var out = DataFrame()
out.append(column: Column(name: "n", contents: [1, 2, nil]))
out.append(column: Column(name: "s", contents: ["a,b", "say \"x\"", "line\nbreak"]))
out.append(column: Column(name: "b", contents: [true, false, nil]))
out.append(column: Column(name: "d", contents: [Date(timeIntervalSince1970: 0), nil, Date(timeIntervalSince1970: 86_400.5)]))
let text = String(decoding: try out.csvRepresentation(), as: UTF8.self)
check(text == "n,s,b,d\n1,\"a,b\",true,1970-01-01T00:00:00Z\n2,\"say \"\"x\"\"\",false,\n,\"line\nbreak\",,1970-01-02T00:00:00Z\n", "csv text: \(text.debugDescription)")
let back = try csv(text)
check(back["s"][1] as? String == "say \"x\"" && back["n"].missingCount == 1, "round trip")
check(back["d"].wrappedElementType == Date.self, "round trip date type")
var noHeader = CSVWritingOptions(includesHeader: false, nilEncoding: "-", trueEncoding: "yes", falseEncoding: "no", newline: "\r\n", delimiter: ";")
noHeader.dateFormatter = { _ in "D" }
let noHeaderText = String(decoding: try out.csvRepresentation(options: noHeader), as: UTF8.self)
check(noHeaderText.hasPrefix("1;a,b;yes;D\n"), "writing options, the initializer's newline is not used: \(noHeaderText.debugDescription)")
let prefixText = String(decoding: try out.prefix(1).csvRepresentation(), as: UTF8.self)
check(prefixText == "n,s,b,d\n1,\"a,b\",true,1970-01-01T00:00:00Z\n", "slice writes its rows")
// Measured on macOS 26.1: X141
let stamp = Date(timeIntervalSince1970: 1_577_934_245)
var measured = DataFrame()
measured.append(column: Column<Date>(name: "date", contents: [stamp, stamp.addingTimeInterval(0.123), nil, nil, nil, nil]))
measured.append(column: Column<Bool>(name: "bool", contents: [true, false, nil, true, false, nil]))
measured.append(column: Column<Double>(name: "dbl", contents: [1e21, 0.1, 100.0, -0.0, .nan, .infinity]))
measured.append(column: Column<String>(name: "str", contents: ["a,b", "q\"q", "line1\nline2", " lead", "", nil]))
let measuredText = String(decoding: try measured.csvRepresentation(), as: UTF8.self)
check(measuredText == "date,bool,dbl,str\n2020-01-02T03:04:05Z,true,1e+21,\"a,b\"\n2020-01-02T03:04:05Z,false,0.1,\"q\"\"q\"\n,,100.0,\"line1\nline2\"\n,true,-0.0, lead\n,false,nan,\n,,inf,\n", "measured CSV: \(measuredText.debugDescription)")

guard CommandLine.arguments.count > 1 else { fatalError("usage: tabulardata_csv <scratch dir>") }
let path = CommandLine.arguments[1] + "/tabulardata-\(ProcessInfo.processInfo.processIdentifier).csv"
try out.writeCSV(to: URL(fileURLWithPath: path))
let fileFrame = try DataFrame(contentsOfCSVFile: URL(fileURLWithPath: path))
check(fileFrame.shape.rows == 3, "file round trip")
try? FileManager.default.removeItem(atPath: path)

print(failures == 0 ? "tabulardata_csv: ok" : "tabulardata_csv: \(failures) failure(s)")
exit(failures == 0 ? 0 : 1)
