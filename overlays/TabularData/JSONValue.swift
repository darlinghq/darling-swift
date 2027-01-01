// SPDX-License-Identifier: Apache-2.0

import Foundation

// A parsed JSON value that keeps the difference between integers, doubles and booleans, and the key order of objects.
enum JSONValue {
	case null
	case bool(Bool)
	case integer(Int)
	case double(Double)
	case string(String)
	case array([JSONValue])
	case object([(key: String, value: JSONValue)])

	// The contents of array and object cells. Text is NSString, as JSONSerialization returns it and macOS prints it.
	var foundationValue: Any? {
		switch self {
		case .null: return nil
		case let .bool(value): return value
		case let .integer(value): return value
		case let .double(value): return value
		case let .string(value): return NSString(string: value)
		case let .array(values): return values.map { $0.foundationValue }
		case let .object(pairs):
			var result = [String: Any?]()
			for (key, value) in pairs { result.updateValue(value.foundationValue, forKey: key) }
			return result
		}
	}
}

struct JSONSyntaxError: Error {}

struct JSONValueParser {
	private var bytes: [UInt8]
	private var index = 0

	init(_ data: Data) {
		bytes = [UInt8](data)
		if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { bytes.removeFirst(3) }
	}

	// Measured: UTF-16 and UTF-32 are read in both byte orders, told apart by the zeros around the first characters;
	// UTF-16 may carry a byte order mark, UTF-32 may not.
	static func utf8(_ data: Data) throws -> Data {
		var bytes = [UInt8](data)
		let invalid = CocoaError(.propertyListReadCorrupt)
		if bytes.starts(with: [0xFF, 0xFE, 0, 0]) || bytes.starts(with: [0, 0, 0xFE, 0xFF]) { throw invalid }
		var width = 2
		var bigEndian = false
		if bytes.starts(with: [0xFF, 0xFE]) {
			bytes.removeFirst(2)
		} else if bytes.starts(with: [0xFE, 0xFF]) {
			bytes.removeFirst(2)
			bigEndian = true
		} else if bytes.count >= 4, bytes[0] == 0, bytes[1] == 0 {
			width = 4
			bigEndian = true
		} else if bytes.count >= 4, bytes[1] == 0, bytes[2] == 0, bytes[3] == 0 {
			width = 4
		} else if bytes.count >= 2, bytes[0] == 0 || bytes[1] == 0 {
			bigEndian = bytes[0] == 0
		} else {
			return data
		}
		guard bytes.count % width == 0 else { throw invalid }
		let units = stride(from: 0, to: bytes.count, by: width).map { start -> UInt32 in
			let unit = bytes[start ..< start + width]
			return (bigEndian ? Array(unit) : unit.reversed()).reduce(0) { $0 << 8 | UInt32($1) }
		}
		let text = width == 4 ? String(decoding: units, as: UTF32.self) : String(decoding: units.map { UInt16($0) }, as: UTF16.self)
		return Data(text.utf8)
	}

	static func parse(_ data: Data) throws -> JSONValue {
		var parser = JSONValueParser(data)
		parser.skipSpace()
		let value = try parser.value()
		parser.skipSpace()
		guard parser.index == parser.bytes.count else { throw JSONSyntaxError() }
		return value
	}

	private mutating func skipSpace() {
		while index < bytes.count, [0x20, 0x09, 0x0A, 0x0D].contains(bytes[index]) { index += 1 }
	}

	private mutating func literal(_ text: String, _ value: JSONValue) throws -> JSONValue {
		let expected = Array(text.utf8)
		guard index + expected.count <= bytes.count, Array(bytes[index ..< index + expected.count]) == expected else { throw JSONSyntaxError() }
		index += expected.count
		return value
	}

	private mutating func value() throws -> JSONValue {
		guard index < bytes.count else { throw JSONSyntaxError() }
		switch bytes[index] {
		case 0x7B: return try object()
		case 0x5B: return try array()
		case 0x22: return .string(try string())
		case 0x74: return try literal("true", .bool(true))
		case 0x66: return try literal("false", .bool(false))
		case 0x6E: return try literal("null", .null)
		default: return try number()
		}
	}

	private mutating func number() throws -> JSONValue {
		let start = index
		var isInteger = true
		if index < bytes.count, bytes[index] == 0x2D { index += 1 }
		while index < bytes.count {
			let byte = bytes[index]
			if byte >= 0x30 && byte <= 0x39 { index += 1 } else if [0x2E, 0x65, 0x45, 0x2B, 0x2D].contains(byte) { isInteger = false; index += 1 } else { break }
		}
		let text = String(decoding: bytes[start ..< index], as: UTF8.self)
		if isInteger, let value = Int(text) { return .integer(value) }
		guard let value = Double(text), index > start else { throw JSONSyntaxError() }
		return .double(value)
	}

	private mutating func string() throws -> String {
		index += 1
		var out = [UInt8]()
		while index < bytes.count {
			let byte = bytes[index]
			index += 1
			if byte == 0x22 { return String(decoding: out, as: UTF8.self) }
			guard byte == 0x5C else { out.append(byte); continue }
			guard index < bytes.count else { throw JSONSyntaxError() }
			let escape = bytes[index]
			index += 1
			switch escape {
			case 0x22, 0x5C, 0x2F: out.append(escape)
			case 0x62: out.append(0x08)
			case 0x66: out.append(0x0C)
			case 0x6E: out.append(0x0A)
			case 0x72: out.append(0x0D)
			case 0x74: out.append(0x09)
			case 0x75:
				var scalar = try hex4()
				if scalar >= 0xD800, scalar < 0xDC00, index + 1 < bytes.count, bytes[index] == 0x5C, bytes[index + 1] == 0x75 {
					index += 2
					let low = try hex4()
					scalar = 0x10000 + ((scalar - 0xD800) << 10) + (low - 0xDC00)
				}
				guard let unicode = Unicode.Scalar(scalar) else { throw JSONSyntaxError() }
				out.append(contentsOf: Array(String(Character(unicode)).utf8))
			default: throw JSONSyntaxError()
			}
		}
		throw JSONSyntaxError()
	}

	private mutating func hex4() throws -> UInt32 {
		guard index + 4 <= bytes.count, let value = UInt32(String(decoding: bytes[index ..< index + 4], as: UTF8.self), radix: 16) else { throw JSONSyntaxError() }
		index += 4
		return value
	}

	private mutating func array() throws -> JSONValue {
		index += 1
		var values = [JSONValue]()
		skipSpace()
		if index < bytes.count, bytes[index] == 0x5D { index += 1; return .array(values) }
		while true {
			skipSpace()
			// Measured: a comma may follow the last element.
			if !values.isEmpty, index < bytes.count, bytes[index] == 0x5D { index += 1; return .array(values) }
			values.append(try value())
			skipSpace()
			guard index < bytes.count else { throw JSONSyntaxError() }
			if bytes[index] == 0x2C { index += 1; continue }
			if bytes[index] == 0x5D { index += 1; return .array(values) }
			throw JSONSyntaxError()
		}
	}

	private mutating func object() throws -> JSONValue {
		index += 1
		var pairs = [(key: String, value: JSONValue)]()
		skipSpace()
		if index < bytes.count, bytes[index] == 0x7D { index += 1; return .object(pairs) }
		while true {
			skipSpace()
			if !pairs.isEmpty, index < bytes.count, bytes[index] == 0x7D { index += 1; return .object(pairs) }
			guard index < bytes.count, bytes[index] == 0x22 else { throw JSONSyntaxError() }
			let key = try string()
			skipSpace()
			guard index < bytes.count, bytes[index] == 0x3A else { throw JSONSyntaxError() }
			index += 1
			skipSpace()
			pairs.append((key, try value()))
			skipSpace()
			guard index < bytes.count else { throw JSONSyntaxError() }
			if bytes[index] == 0x2C { index += 1; continue }
			if bytes[index] == 0x7D { index += 1; return .object(pairs) }
			throw JSONSyntaxError()
		}
	}
}
