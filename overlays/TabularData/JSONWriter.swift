// SPDX-License-Identifier: Apache-2.0

import Foundation

extension DataFrameProtocol {
	public func writeJSON(to url: URL, options: JSONWritingOptions = .init()) throws {
		try jsonRepresentation(options: options).write(to: url)
	}

	public func jsonRepresentation(options: JSONWritingOptions = .init()) throws -> Data {
		let columns = self.columns
		var objects = [String]()
		for row in rows.indices {
			var pairs = columns.map { (key: $0.name, value: $0[row]) }
			if options.sortKeys { pairs.sort { $0.key < $1.key } }
			let members = pairs.map { JSONText.string($0.key) + (options.prettyPrint ? " : " : ":") + JSONText.value($0.value, options: options) }
			if options.prettyPrint {
				let inner = String(repeating: "  ", count: 2)
				objects.append("  {\n" + members.map { inner + $0 }.joined(separator: ",\n") + (members.isEmpty ? "" : "\n") + "  }")
			} else {
				objects.append("{" + members.joined(separator: ",") + "}")
			}
		}
		let body = objects.joined(separator: options.prettyPrint ? ",\n" : ",")
		let lineBreak = options.prettyPrint && !objects.isEmpty ? "\n" : ""
		return Data("[\(lineBreak)\(body)\(lineBreak)]".utf8)
	}
}

enum JSONText {
	static func string(_ text: String) -> String {
		var out = "\""
		for scalar in text.unicodeScalars {
			switch scalar {
			case "\"": out += "\\\""
			case "\\": out += "\\\\"
			case "\n": out += "\\n"
			case "\r": out += "\\r"
			case "\t": out += "\\t"
			case _ where scalar.value < 0x20: out += String(format: "\\u%04x", scalar.value)
			default: out.unicodeScalars.append(scalar)
			}
		}
		return out + "\""
	}

	private static func wholeWithoutFraction(_ text: String) -> String {
		text.hasSuffix(".0") ? String(text.dropLast(2)) : text
	}

	static func value(_ item: Any?, options: JSONWritingOptions) -> String {
		switch item {
		case nil: return Defaults.jsonNil
		case let flag as Bool: return flag ? "true" : "false"
		case let number as Int: return String(number)
		case let number as Double: return number.isFinite ? wholeWithoutFraction(String(number)) : Defaults.jsonNonFiniteNumber
		case let number as Float: return number.isFinite ? String(number) : Defaults.jsonNonFiniteNumber
		case let text as String: return string(text)
		case let date as Date: return string(options.dateFormatter(date))
		case let data as Data: return string(data.base64EncodedString())
		case let list as [Any?]: return "[" + list.map { value($0, options: options) }.joined(separator: ",") + "]"
		case let map as [String: Any?]:
			let keys = options.sortKeys ? map.keys.sorted() : Array(map.keys)
			return "{" + keys.map { string($0) + ":" + value(map[$0] ?? nil, options: options) }.joined(separator: ",") + "}"
		case let other?: return string(String(describing: other))
		}
	}
}
