// SPDX-License-Identifier: Apache-2.0
//
// The types a representation decomposes into. Their shapes (names, member types, cases) follow the module's exported
// symbol NAMES; behaviour that names cannot fix is listed in README.md under "Probe data needed". Written for Darling;
// no Apple binary, disassembly or private header was read.

import Foundation
import UniformTypeIdentifiers

/// What an exporter produces and an importer consumes: bytes (`Data`) or a file.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public protocol TransferableCurrency {}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension Data: TransferableCurrency {}
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension SentTransferredFile: TransferableCurrency {}
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension ReceivedTransferredFile: TransferableCurrency {}

/// Context handed down while representations decompose. The names give no member, so it has none.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct _TransferRepresentationInputs {
	public init() {}
}

/// A representation about to decompose.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct _TransferRepresentationValue<Value> {
	let value: Value
	public init(_ value: Value) { self.value = value }
}

/// The resolved representations a decomposition produced, in declaration order.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct _TransferRepresentationOutputs {
	public internal(set) var storage: [ResolvedTransferRepresentation]

	init(storage: [ResolvedTransferRepresentation]) { self.storage = storage }
}

/// One content type of a flattened representation tree, with its direction-specific closures type-erased.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct ResolvedTransferRepresentation {
	public enum SuggestedFileNameStorage {
		case `static`(String)
		case dynamic(@Sendable (any Transferable) -> String?)
	}

	public var representationType: any TransferableCurrency.Type
	public var contentType: UTType
	public var visibility: TransferRepresentationVisibility = .all
	public var suggestedFileNameStorage: SuggestedFileNameStorage?
	public var shouldAttemptToOpenInPlace: Bool?
	public var exportingCondition: (@Sendable (any Transferable) throws -> Bool)?
	public var exporting: (@Sendable (any Transferable) async throws -> any TransferableCurrency)?
	public var importing: (@Sendable (any TransferableCurrency) async throws -> any Transferable)?

	/// The static name; nil for none or for a name computed from the item.
	public var suggestedFileName: String? {
		get {
			if case .static(let name)? = suggestedFileNameStorage { return name }
			return nil
		}
		set { suggestedFileNameStorage = newValue.map { .static($0) } }
	}

	init(representationType: any TransferableCurrency.Type, contentType: UTType) {
		self.representationType = representationType
		self.contentType = contentType
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension ResolvedTransferRepresentation {
	/// Exports a file (as opposed to bytes) and takes a file on import.
	var isFile: Bool { ObjectIdentifier(representationType) == ObjectIdentifier(SentTransferredFile.self) }

	/// An exporting condition that throws counts as false.
	func accepts(_ item: any Transferable) -> Bool {
		guard let exportingCondition else { return true }
		return (try? exportingCondition(item)) ?? false
	}

	func fileName(for item: any Transferable) -> String? {
		switch suggestedFileNameStorage {
		case .static(let name)?: return name
		case .dynamic(let name)?: return name(item)
		case nil: return nil
		}
	}
}

/// Why an import or export failed. The order of the cases is chosen so that the two failures measured on macOS keep
/// their `NSError` codes (0: nothing exports the type, 3: import failed, 4: export failed); cases with a payload are numbered first.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public enum TransferableError: Error, Hashable, CustomStringConvertible, Sendable {
	case noConformingContentTypesForExport(type: UTType)
	case noConformingContentTypes(type: UTType)
	case coordinatedFileReadingFailed(URL)
	case importFailed
	case exportFailed

	public var description: String {
		switch self {
		case .exportFailed: return "[CoreTransferble] Exporting the item failed for an unknown reason."
		// The misspelled prefix is what macOS returns.
		case .importFailed: return "[CoreTransferble] Importing the item failed for an unknown reason."
		case .noConformingContentTypes(let type): return "no representation imports \(type.identifier)"
		case .coordinatedFileReadingFailed(let url): return "coordinated reading of \(url.path) failed"
		case .noConformingContentTypesForExport(let type): return "[CoreTransferable] No content types conforming to \(type.identifier) found."
		}
	}
}
