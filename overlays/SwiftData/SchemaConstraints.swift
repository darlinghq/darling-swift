// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// A constraint over property names, which an entity reads back as `[[String]]` (`#Unique`, `#Index`).
protocol NamedConstraint {
	var constraintNames: [[String]] { get }
	var isIndex: Bool { get }
}

// probe: P13 (how macOS names a key path that is not a stored property of the model)
func propertyName<T: PersistentModel>(of keyPath: PartialKeyPath<T>, in type: T.Type) -> String {
	guard let metadata = T.schemaMetadata.first(where: { $0.keypath == keyPath }) else {
		preconditionFailure("SwiftData: \(keyPath) is not a persisted property of \(T.self)")
	}
	return metadata.name
}

func keyPath<T: PersistentModel>(named name: String, in type: T.Type) throws -> PartialKeyPath<T> {
	guard let found = T.schemaMetadata.first(where: { $0.name == name })?.keypath as? PartialKeyPath<T> else {
		throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "\(T.self) has no property \(name)"))
	}
	return found
}

extension Schema {
	/// An index over key paths of a model.
	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, *)
	final public class Index<T>: SchemaProperty, CustomDebugStringConvertible, Hashable, Codable, NamedConstraint where T: PersistentModel {
		public enum Types<P> where P: PersistentModel {
			case binary([PartialKeyPath<P>])
			case rtree([PartialKeyPath<P>])
		}

		// probe: P67 (fixed values, setters without effect; the object stores only its key paths)
		final public var name: String {
			get { return "Schema.Index" }
			set {}
		}
		final public var originalName: String {
			get { return "Schema.Index" }
			set {}
		}
		final public var valueType: any Any.Type {
			get { return [Schema.Index<T>.Types<T>].self }
			set {}
		}
		final public var isUnique: Bool { return false }

		public static func == (lhs: Schema.Index<T>, rhs: Schema.Index<T>) -> Bool {
			return lhs.constraintNames == rhs.constraintNames && lhs.kinds == rhs.kinds
		}

		final public func hash(into hasher: inout Hasher) {
			hasher.combine(constraintNames)
			hasher.combine(kinds)
		}

		final public let indices: [Schema.Index<T>.Types<T>]

		public init(_ indices: Schema.Index<T>.Types<T>...) {
			self.indices = indices
		}

		public init(_ binaryIndices: [PartialKeyPath<T>]...) {
			self.indices = binaryIndices.map { .binary($0) }
		}

		var kinds: [String] {
			return indices.map { if case .rtree = $0 { return "rtree" } else { return "binary" } }
		}

		var isIndex: Bool { return true }
		var constraintNames: [[String]] {
			return indices.map { index in
				switch index {
				case .binary(let paths), .rtree(let paths): return paths.map { propertyName(of: $0, in: T.self) }
				}
			}
		}

		// probe: P11
		final public var debugDescription: String {
			return "Index(\(constraintNames))"
		}

		public enum CodingKeys: CodingKey {
			case indices
		}

		// probe: P10
		final public func encode(to encoder: any Encoder) throws {
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(zip(kinds, constraintNames).map { [$0] + $1 }, forKey: .indices)
		}

		public init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)
			var decoded: [Schema.Index<T>.Types<T>] = []
			for entry in try container.decode([[String]].self, forKey: .indices) {
				guard let kind = entry.first else {
					throw DecodingError.dataCorruptedError(forKey: .indices, in: container, debugDescription: "Empty index")
				}
				let paths = try entry.dropFirst().map { try keyPath(named: $0, in: T.self) }
				decoded.append(kind == "rtree" ? .rtree(paths) : .binary(paths))
			}
			self.indices = decoded
		}

		final public var hashValue: Int {
			var hasher = Hasher()
			hash(into: &hasher)
			return hasher.finalize()
		}
	}

	/// A uniqueness constraint over key paths of a model.
	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, *)
	final public class Unique<T>: SchemaProperty, CustomDebugStringConvertible, Hashable, Codable, NamedConstraint where T: PersistentModel {
		// probe: P67 (fixed values, setters without effect; the object stores only its key paths)
		final public var name: String {
			get { return "Schema.Unique" }
			set {}
		}
		final public var originalName: String {
			get { return "Schema.Unique" }
			set {}
		}
		final public var valueType: any Any.Type {
			get { return [[PartialKeyPath<T>]].self }
			set {}
		}
		final public var isUnique: Bool { return true }

		public static func == (lhs: Schema.Unique<T>, rhs: Schema.Unique<T>) -> Bool {
			return lhs.constraintNames == rhs.constraintNames
		}

		final public func hash(into hasher: inout Hasher) {
			hasher.combine(constraintNames)
		}

		final public let constraints: [[PartialKeyPath<T>]]

		public init(_ constraints: [PartialKeyPath<T>]...) {
			self.constraints = constraints
		}

		var isIndex: Bool { return false }
		var constraintNames: [[String]] {
			return constraints.map { $0.map { propertyName(of: $0, in: T.self) } }
		}

		// probe: P11
		final public var debugDescription: String {
			return "Unique(\(constraintNames))"
		}

		public enum CodingKeys: CodingKey {
			case constraints
		}

		// probe: P10
		final public func encode(to encoder: any Encoder) throws {
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(constraintNames, forKey: .constraints)
		}

		public init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)
			self.constraints = try container.decode([[String]].self, forKey: .constraints).map { try $0.map { try keyPath(named: $0, in: T.self) } }
		}

		final public var hashValue: Int {
			var hasher = Hasher()
			hash(into: &hasher)
			return hasher.finalize()
		}
	}
}
