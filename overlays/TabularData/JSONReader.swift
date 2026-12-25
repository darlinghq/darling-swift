// SPDX-License-Identifier: Apache-2.0

import Foundation

extension DataFrame {
	public init(contentsOfJSONFile url: URL, columns: [String]? = nil, types: [String: JSONType] = [:], options: JSONReadingOptions = .init()) throws {
		try self.init(jsonData: try Data(contentsOf: url), columns: columns, types: types, options: options)
	}

	public init(jsonData data: Data, columns: [String]? = nil, types: [String: JSONType] = [:], options: JSONReadingOptions = .init()) throws {
		// JSONSerialization reports syntax errors as macOS does; JSONValueParser keeps the key order.
		_ = try JSONSerialization.jsonObject(with: data)
		let root: JSONValue
		do { root = try JSONValueParser.parse(data) } catch { throw JSONReadingError.unsupportedStructure }
		guard case let .array(items) = root else { throw JSONReadingError.unsupportedStructure }

		var names = [String]()
		var rows = [[String: JSONValue]]()
		for item in items {
			guard case let .object(pairs) = item else { throw JSONReadingError.unsupportedStructure }
			var row = [String: JSONValue]()
			for (key, value) in pairs {
				if row[key] == nil, !names.contains(key) { names.append(key) }
				row[key] = value
			}
			rows.append(row)
		}
		let selected = columns ?? names.sorted()  // macOS orders the columns by name

		self.init()
		for name in selected {
			let values = rows.map { $0[name] ?? .null }
			let type = try types[name] ?? JSONReader.inferType(name: name, values: values, options: options)
			append(column: try JSONReader.makeColumn(name: name, type: type, values: values, options: options))
		}
	}
}

enum JSONReader {
	static func inferType(name: String, values: [JSONValue], options: JSONReadingOptions) throws -> JSONType {
		var kinds = Set<String>()
		for value in values {
			switch value {
			case .null: continue
			case .bool: kinds.insert("bool")
			case .integer: kinds.insert("integer")
			case .double: kinds.insert("double")
			case .string: kinds.insert("string")
			case .array: kinds.insert("array")
			case .object: kinds.insert("object")
			}
		}
		// Measured: booleans without a type read as the integers 1 and 0; text is a date only in the form the writer uses.
		if kinds == ["string"], values.allSatisfy({ isWrittenDate($0, options: options) }) { return .date }
		if kinds.isEmpty || kinds == ["string"] { return .string }
		if kinds == ["integer"] || kinds == ["bool"] { return .integer }
		if kinds == ["double"] || kinds == ["integer", "double"] { return .double }
		if kinds == ["array"] { return .array }
		if kinds == ["object"] { return .object }
		throw JSONReadingError.incompatibleValues(column: name)
	}

	// True for null and for a yyyy-MM-ddTHH:mm:ssZ text that a date parser reads.
	private static func isWrittenDate(_ value: JSONValue, options: JSONReadingOptions) -> Bool {
		if case .null = value { return true }
		guard case let .string(text) = value else { return false }
		let bytes = Array(text.utf8)
		guard bytes.count == 20, bytes[10] == UInt8(ascii: "T"), bytes[16] == UInt8(ascii: ":"), bytes[19] == UInt8(ascii: "Z") else { return false }
		return options.dateParsers.contains { $0(text) != nil }
	}

	static func makeColumn(name: String, type: JSONType, values: [JSONValue], options: JSONReadingOptions) throws -> AnyColumn {
		func convert<T>(_ pick: (JSONValue) -> T?) throws -> AnyColumn {
			var out = [T?]()
			out.reserveCapacity(values.count)
			for (row, value) in values.enumerated() {
				if case .null = value { out.append(nil); continue }
				guard let converted = pick(value) else {
					// macOS names boolean when an integer was expected (measured), in the case as in its text.
					throw JSONReadingError.wrongType(row: row, column: name, expectedType: type == .integer ? .boolean : type, value: describe(value))
				}
				out.append(converted)
			}
			return Column<T>(name: name, contents: out).eraseToAnyColumn()
		}

		switch type {
		case .integer:
			return try convert {
				switch $0 {
				case let .integer(v): return v
				case let .bool(v): return v ? 1 : 0
				default: return nil
				}
			}
		case .double:
			return try convert {
				switch $0 {
				case let .double(v): return v
				case let .integer(v): return Double(v)
				default: return nil
				}
			}
		case .boolean:
			return try convert {
				switch $0 {
				case let .bool(v): return v
				case .integer(1): return true
				default: return nil
				}
			}
		case .string: return try convert { if case let .string(v) = $0 { return v } else { return nil } }
		case .array: return try convert { if case .array = $0 { return $0.foundationValue as? [Any?] } else { return nil } }
		case .object: return try convert { if case .object = $0 { return $0.foundationValue as? [String: Any?] } else { return nil } }
		case .date:
			var out = [Date?]()
			for (row, value) in values.enumerated() {
				switch value {
				case .null: out.append(nil)
				case let .string(text):
					guard let date = options.dateParsers.lazy.compactMap({ $0(text) }).first else {
						throw JSONReadingError.failedToParse(row: row, column: name, type: .date, contents: text)
					}
					out.append(date)
				default:
					throw JSONReadingError.wrongType(row: row, column: name, expectedType: .date, value: describe(value))
				}
			}
			return Column<Date>(name: name, contents: out).eraseToAnyColumn()
		}
	}

	private static func describe(_ value: JSONValue) -> String {
		switch value {
		case .null: return "null"
		case let .bool(v): return String(v)
		case let .integer(v): return String(v)
		case let .double(v): return String(v)
		case let .string(v): return v
		case .array: return "array"
		case .object: return "object"
		}
	}
}
