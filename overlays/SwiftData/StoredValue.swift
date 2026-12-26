// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

enum StoredValueError: Error, Equatable {
	/// The stored value cannot be read as the requested type (a different class, or an integer out of range).
	case mismatch(stored: String, requested: String)
	/// A stored reference no model can be found for.
	case unresolved(PersistentIdentifier)
	/// A required property has no value, default or baseline to save.
	case noValue(property: String, entity: String)
}

/// One persisted attribute value in the class DefaultStore stores it as (DESIGN-phase3.md section 4.1). Scalars have their
/// own case; anything else Codable is JSON text in `json`, so the file stays readable and one codec covers enums, structs,
/// arrays and dictionaries.
enum StoredValue: Codable, Equatable {
	case null
	case bool(Bool)
	case int(Int64)
	case double(Double)
	case string(String)
	case data(Data)
	/// `timeIntervalSinceReferenceDate`.
	case date(Double)
	case uuid(String)
	case url(String)
	/// `Decimal.description`, so no digit passes through a Double.
	case decimal(String)
	case json(Data)
	/// A to-one relationship: the destination's identifier, nil when empty.
	case ref(PersistentIdentifier?)
	/// A to-many relationship, in the order it was set.
	case refs([PersistentIdentifier])

	private enum CodingKeys: String, CodingKey { case type, value, special }

	/// JSON cannot hold NaN or an infinity, and a JSONEncoder configured for them is the file writer's choice, not this
	/// type's, so they are coded as a name in `special` whatever the encoder.
	private static func encodeDouble(_ value: Double, _ container: inout KeyedEncodingContainer<CodingKeys>) throws {
		if value.isNaN { try container.encode("nan", forKey: .special) }
		else if value == .infinity { try container.encode("inf", forKey: .special) }
		else if value == -.infinity { try container.encode("-inf", forKey: .special) }
		else { try container.encode(value, forKey: .value) }
	}

	private static func decodeDouble(_ container: KeyedDecodingContainer<CodingKeys>) throws -> Double {
		guard let special = try container.decodeIfPresent(String.self, forKey: .special) else {
			return try container.decode(Double.self, forKey: .value)
		}
		switch special {
		case "nan": return .nan
		case "inf": return .infinity
		case "-inf": return -.infinity
		default: throw DecodingError.dataCorruptedError(forKey: .special, in: container, debugDescription: "unknown special value \(special)")
		}
	}

	init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		let type = try container.decode(String.self, forKey: .type)
		if type == "null" { self = .null; return }
		switch type {
		case "bool": self = .bool(try container.decode(Bool.self, forKey: .value))
		case "int": self = .int(try container.decode(Int64.self, forKey: .value))
		case "double": self = .double(try Self.decodeDouble(container))
		case "string": self = .string(try container.decode(String.self, forKey: .value))
		case "data": self = .data(try container.decode(Data.self, forKey: .value))
		case "date": self = .date(try Self.decodeDouble(container))
		case "uuid": self = .uuid(try container.decode(String.self, forKey: .value))
		case "url": self = .url(try container.decode(String.self, forKey: .value))
		case "decimal": self = .decimal(try container.decode(String.self, forKey: .value))
		case "json": self = .json(Data(try container.decode(String.self, forKey: .value).utf8))
		case "ref": self = .ref(try container.decodeIfPresent(PersistentIdentifier.self, forKey: .value))
		case "refs": self = .refs(try container.decode([PersistentIdentifier].self, forKey: .value))
		default:
			throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "unknown stored value type \(type)")
		}
	}

	func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		switch self {
		case .null: try container.encode("null", forKey: .type)
		case .bool(let value): try container.encode("bool", forKey: .type); try container.encode(value, forKey: .value)
		case .int(let value): try container.encode("int", forKey: .type); try container.encode(value, forKey: .value)
		case .double(let value): try container.encode("double", forKey: .type); try Self.encodeDouble(value, &container)
		case .string(let value): try container.encode("string", forKey: .type); try container.encode(value, forKey: .value)
		case .data(let value): try container.encode("data", forKey: .type); try container.encode(value, forKey: .value)
		case .date(let value): try container.encode("date", forKey: .type); try Self.encodeDouble(value, &container)
		case .uuid(let value): try container.encode("uuid", forKey: .type); try container.encode(value, forKey: .value)
		case .url(let value): try container.encode("url", forKey: .type); try container.encode(value, forKey: .value)
		case .decimal(let value): try container.encode("decimal", forKey: .type); try container.encode(value, forKey: .value)
		case .json(let value): try container.encode("json", forKey: .type); try container.encode(String(decoding: value, as: UTF8.self), forKey: .value)
		case .ref(let value): try container.encode("ref", forKey: .type); try container.encodeIfPresent(value, forKey: .value)
		case .refs(let value): try container.encode("refs", forKey: .type); try container.encode(value, forKey: .value)
		}
	}
}

/// Lets the encoder see through an Optional of any wrapped type: a nil of a non-Codable type still has a stored form.
protocol StoredOptional {
	var storedWrapped: Any? { get }
}

extension Optional: StoredOptional {
	var storedWrapped: Any? { return self }
}

/// The reading side, which needs a wrapped type it can decode.
protocol StoredDecodableOptional {
	static func storedDecode(_ stored: StoredValue) throws -> Self
}

extension Optional: StoredDecodableOptional where Wrapped: Decodable {
	static func storedDecode(_ stored: StoredValue) throws -> Wrapped? {
		if case .null = stored { return nil }
		return try stored.decoded(Wrapped.self)
	}
}

extension StoredValue {
	/// The stored form of `value`: an Optional that is nil is `.null`; `UInt` and `UInt64` can exceed `Int64.max`, so they go to JSON.
	static func encoded(_ value: Any) throws -> StoredValue {
		if let optional = value as? StoredOptional {
			guard let wrapped = optional.storedWrapped else { return .null }
			return try encoded(wrapped)
		}
		switch value {
		case let value as Bool: return .bool(value)
		case let value as Int: return .int(Int64(value))
		case let value as Int8: return .int(Int64(value))
		case let value as Int16: return .int(Int64(value))
		case let value as Int32: return .int(Int64(value))
		case let value as Int64: return .int(value)
		case let value as UInt8: return .int(Int64(value))
		case let value as UInt16: return .int(Int64(value))
		case let value as UInt32: return .int(Int64(value))
		case let value as Float: return .double(Double(value))
		case let value as Double: return .double(value)
		case let value as String: return .string(value)
		case let value as Data: return .data(value)
		case let value as Date: return .date(value.timeIntervalSinceReferenceDate)
		case let value as UUID: return .uuid(value.uuidString)
		case let value as URL: return .url(value.absoluteString)
		case let value as Decimal: return .decimal(value.description)
		default:
			guard let encodable = value as? any Encodable else {
				throw StoredValueError.mismatch(stored: String(describing: Swift.type(of: value)), requested: "Encodable")
			}
			// Compared as bytes, so keys are sorted. Sets and dictionaries with non-String keys encode as arrays and can
			// still differ between equal values.
			let encoder = JSONEncoder()
			encoder.outputFormatting = [.sortedKeys]
			return .json(try encoder.encode(encodable))
		}
	}

	/// The value of type `V` this stored value holds.
	func decoded<V: Decodable>(_ type: V.Type) throws -> V {
		if let optional = type as? any StoredDecodableOptional.Type {
			guard let value = try optional.storedDecode(self) as? V else { throw mismatch(type) }
			return value
		}
		switch self {
		case .null: throw mismatch(type)
		case .bool(let value): if let result = value as? V { return result }
		case .int(let value):
			if let result = value as? V { return result }
			if let integer = type as? any FixedWidthInteger.Type, let result = Self.narrow(value, to: integer) as? V { return result }
		case .double(let value):
			if let result = value as? V { return result }
			if V.self == Float.self, let result = Float(value) as? V { return result }
		case .string(let value): if let result = value as? V { return result }
		case .data(let value): if let result = value as? V { return result }
		case .date(let value): if let result = Date(timeIntervalSinceReferenceDate: value) as? V { return result }
		case .uuid(let value): if let result = UUID(uuidString: value) as? V { return result }
		case .url(let value): if let result = URL(string: value) as? V { return result }
		case .decimal(let value): if let result = Decimal(string: value, locale: Locale(identifier: "en_US_POSIX")) as? V { return result }
		case .json(let value): return try JSONDecoder().decode(V.self, from: value)
		case .ref, .refs: break
		}
		throw mismatch(type)
	}

	private func mismatch(_ type: Any.Type) -> StoredValueError {
		return .mismatch(stored: String(describing: self), requested: String(describing: type))
	}

	private static func narrow<T: FixedWidthInteger>(_ value: Int64, to type: T.Type) -> T? {
		return T(exactly: value)
	}
}
