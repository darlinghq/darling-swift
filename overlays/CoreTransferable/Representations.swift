// SPDX-License-Identifier: Apache-2.0
//
// The representation types of CoreTransferable and their modifiers. Written for Darling from the module's public
// declarations and its public documentation; no Apple binary or private source was read.

import Foundation
import Combine
import UniformTypeIdentifiers

/// A file an exporter hands over.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct SentTransferredFile: Sendable {
	public let file: URL
	public let allowAccessingOriginalFile: Bool
	@_spi(CoreTransferable) public let isTemporarySentFile: Bool

	public init(_ file: URL, allowAccessingOriginalFile: Bool = false) {
		self.file = file
		self.allowAccessingOriginalFile = allowAccessingOriginalFile
		self.isTemporarySentFile = false
	}

	/// A file made for this one export: it is removed once the receiver is done with it.
	@_spi(CoreTransferable) public init(_ file: URL, isTemporary: Bool) {
		self.file = file
		self.allowAccessingOriginalFile = isTemporary
		self.isTemporarySentFile = isTemporary
	}
}

/// A file an importer is given.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct ReceivedTransferredFile: Sendable {
	public let file: URL
	public let isOriginalFile: Bool

	init(file: URL, isOriginalFile: Bool) {
		self.file = file
		self.isOriginalFile = isOriginalFile
	}
}

// MARK: data

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct DataTransferRepresentation<Item>: TransferRepresentation where Item: Transferable {
	let contentType: UTType
	let exporter: (@Sendable (Item) async throws -> Data)?
	let importer: (@Sendable (Data) async throws -> Item)?

	public init(contentType: UTType, exporter: @escaping @Sendable (Item) async throws -> Data, importer: @escaping @Sendable (Data) async throws -> Item) {
		self.contentType = contentType
		self.exporter = exporter
		self.importer = importer
	}

	public init(exportedContentType: UTType, exporter: @escaping @Sendable (Item) async throws -> Data) {
		self.contentType = exportedContentType
		self.exporter = exporter
		self.importer = nil
	}

	public init(importedContentType: UTType, importer: @escaping @Sendable (Data) async throws -> Item) {
		self.contentType = importedContentType
		self.exporter = nil
		self.importer = importer
	}

	public typealias Body = Never

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		let representation = value.value
		var resolved = ResolvedTransferRepresentation(representationType: Data.self, contentType: representation.contentType)
		if let exporter = representation.exporter {
			resolved.exporting = { item in try await exporter(item as! Item) }
		}
		if let importer = representation.importer {
			resolved.importing = { currency in
				guard let data = currency as? Data else { throw _TransferError.invalidData("a data representation was given \(type(of: currency))") }
				return try await importer(data)
			}
		}
		return _TransferRepresentationOutputs(storage: [resolved])
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct DataRepresentation<Item>: TransferRepresentation where Item: Transferable {
	let base: DataTransferRepresentation<Item>

	public init(contentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data, importing: @escaping @Sendable (Data) async throws -> Item) {
		base = DataTransferRepresentation(contentType: contentType, exporter: exporting, importer: importing)
	}

	public init(exportedContentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data) {
		base = DataTransferRepresentation(exportedContentType: exportedContentType, exporter: exporting)
	}

	public init(importedContentType: UTType, importing: @escaping @Sendable (Data) async throws -> Item) {
		base = DataTransferRepresentation(importedContentType: importedContentType, importer: importing)
	}

	public typealias Body = Never

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		DataTransferRepresentation<Item>._decomposedTransferRepresentation(_TransferRepresentationValue(value.value.base), inputs: inputs)
	}
}

// MARK: file

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct FileTransferRepresentation<Item>: TransferRepresentation where Item: Transferable {
	let contentType: UTType
	let shouldOpenInPlace: Bool
	let exporter: (@Sendable (Item) async throws -> SentTransferredFile)?
	let importer: (@Sendable (ReceivedTransferredFile) async throws -> Item)?

	public init(contentType: UTType, shouldAttemptToOpenInPlace: Bool, exporter: @escaping @Sendable (Item) async throws -> SentTransferredFile, importer: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
		self.contentType = contentType
		self.shouldOpenInPlace = shouldAttemptToOpenInPlace
		self.exporter = exporter
		self.importer = importer
	}

	public init(exportedContentType: UTType, shouldAllowToOpenInPlace: Bool, exporter: @escaping @Sendable (Item) async throws -> SentTransferredFile) {
		self.contentType = exportedContentType
		self.shouldOpenInPlace = shouldAllowToOpenInPlace
		self.exporter = exporter
		self.importer = nil
	}

	public init(importedContentType: UTType, shouldAttemptToOpenInPlace: Bool, importer: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
		self.contentType = importedContentType
		self.shouldOpenInPlace = shouldAttemptToOpenInPlace
		self.exporter = nil
		self.importer = importer
	}

	public typealias Body = Never

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		let representation = value.value
		var resolved = ResolvedTransferRepresentation(representationType: SentTransferredFile.self, contentType: representation.contentType)
		resolved.shouldAttemptToOpenInPlace = representation.shouldOpenInPlace
		if let exporter = representation.exporter {
			resolved.exporting = { item in try await exporter(item as! Item) }
		}
		if let importer = representation.importer {
			resolved.importing = { currency in
				guard let file = currency as? ReceivedTransferredFile else { throw _TransferError.invalidData("a file representation was given \(type(of: currency))") }
				return try await importer(file)
			}
		}
		return _TransferRepresentationOutputs(storage: [resolved])
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct FileRepresentation<Item>: TransferRepresentation where Item: Transferable {
	let base: FileTransferRepresentation<Item>

	public init(contentType: UTType, shouldAttemptToOpenInPlace: Bool = false, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
		base = FileTransferRepresentation(contentType: contentType, shouldAttemptToOpenInPlace: shouldAttemptToOpenInPlace, exporter: exporting, importer: importing)
	}

	public init(exportedContentType: UTType, shouldAllowToOpenInPlace: Bool = false, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile) {
		base = FileTransferRepresentation(exportedContentType: exportedContentType, shouldAllowToOpenInPlace: shouldAllowToOpenInPlace, exporter: exporting)
	}

	public init(importedContentType: UTType, shouldAttemptToOpenInPlace: Bool = false, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
		base = FileTransferRepresentation(importedContentType: importedContentType, shouldAttemptToOpenInPlace: shouldAttemptToOpenInPlace, importer: importing)
	}

	public typealias Body = Never

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		FileTransferRepresentation<Item>._decomposedTransferRepresentation(_TransferRepresentationValue(value.value.base), inputs: inputs)
	}
}

// MARK: codable

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
@preconcurrency public struct CodableTransferRepresentation<Item, Encoder, Decoder>: TransferRepresentation, Sendable where Item: Transferable, Item: Decodable, Item: Encodable, Encoder: TopLevelEncoder, Encoder: Sendable, Decoder: TopLevelDecoder, Decoder: Sendable, Encoder.Output == Data, Decoder.Input == Data {
	let contentType: UTType
	let encoder: Encoder
	let decoder: Decoder

	public init(for itemType: Item.Type = Item.self, contentType: UTType) where Encoder == JSONEncoder, Decoder == JSONDecoder {
		self.init(for: itemType, contentType: contentType, encoder: JSONEncoder(), decoder: JSONDecoder())
	}

	public init(for itemType: Item.Type = Item.self, contentType: UTType, encoder: Encoder, decoder: Decoder) {
		self.contentType = contentType
		self.encoder = encoder
		self.decoder = decoder
	}

	public typealias Body = Never

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		let representation = value.value
		let encoder = representation.encoder, decoder = representation.decoder
		var resolved = ResolvedTransferRepresentation(representationType: Data.self, contentType: representation.contentType)
		resolved.exporting = { item in try encoder.encode(item as! Item) }
		resolved.importing = { currency in
			guard let data = currency as? Data else { throw _TransferError.invalidData("a Codable representation was given \(type(of: currency))") }
			return try decoder.decode(Item.self, from: data)
		}
		return _TransferRepresentationOutputs(storage: [resolved])
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
@preconcurrency public struct CodableRepresentation<Item, Encoder, Decoder>: TransferRepresentation, Sendable where Item: Transferable, Item: Decodable, Item: Encodable, Encoder: TopLevelEncoder, Encoder: Sendable, Decoder: TopLevelDecoder, Decoder: Sendable, Encoder.Output == Data, Decoder.Input == Data {
	let base: CodableTransferRepresentation<Item, Encoder, Decoder>

	public init(for itemType: Item.Type = Item.self, contentType: UTType) where Encoder == JSONEncoder, Decoder == JSONDecoder {
		base = CodableTransferRepresentation(for: itemType, contentType: contentType)
	}

	public init(for itemType: Item.Type = Item.self, contentType: UTType, encoder: Encoder, decoder: Decoder) {
		base = CodableTransferRepresentation(for: itemType, contentType: contentType, encoder: encoder, decoder: decoder)
	}

	public typealias Body = Never

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		CodableTransferRepresentation<Item, Encoder, Decoder>._decomposedTransferRepresentation(_TransferRepresentationValue(value.value.base), inputs: inputs)
	}
}

// MARK: proxy

/// The entries of the proxy type, re-pointed at the item: an export converts the item to the proxy first, an import
/// converts the proxy back. Conditions and dynamic file names of the proxy's own representations are evaluated on the
/// proxy value, which only a synchronous exporter can produce there; the proxy's static names are dropped.
func _proxyResolved<Item: Transferable, Proxy: Transferable>(
	syncExporter: (@Sendable (Item) throws -> Proxy)?,
	exporter: (@Sendable (Item) async throws -> Proxy)?,
	importer: (@Sendable (Proxy) async throws -> Item)?
) -> [ResolvedTransferRepresentation] {
	Proxy._allEntries().map { inner in
		var entry = inner
		entry.exporting = nil
		entry.importing = nil
		entry.exportingCondition = nil
		entry.suggestedFileNameStorage = nil
		if let exporter, let innerExport = inner.exporting {
			entry.exporting = { item in try await innerExport(try await exporter(item as! Item)) }
		}
		if let importer, let innerImport = inner.importing {
			entry.importing = { currency in try await importer(try await innerImport(currency) as! Proxy) }
		}
		if let syncExporter {
			if let innerCondition = inner.exportingCondition {
				entry.exportingCondition = { item in try innerCondition(try syncExporter(item as! Item)) }
			}
			if case .dynamic(let innerName)? = inner.suggestedFileNameStorage {
				entry.suggestedFileNameStorage = .dynamic { item in (try? syncExporter(item as! Item)).flatMap { innerName($0) } }
			}
		}
		return entry
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct ProxyTransferRepresentation<Item, Proxy>: TransferRepresentation where Item: Transferable, Proxy: Transferable {
	let exporter: (@Sendable (Item) -> Proxy)?
	let importer: (@Sendable (Proxy) -> Item)?

	public init(exporter: @escaping @Sendable (Item) -> Proxy, importer: @escaping @Sendable (Proxy) -> Item) {
		self.exporter = exporter
		self.importer = importer
	}

	public init(exporter: @escaping @Sendable (Item) -> Proxy) {
		self.exporter = exporter
		self.importer = nil
	}

	public init(importer: @escaping @Sendable (Proxy) -> Item) {
		self.exporter = nil
		self.importer = importer
	}

	public typealias Body = Never

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		let representation = value.value
		let exporter = representation.exporter, importer = representation.importer
		return _TransferRepresentationOutputs(storage: _proxyResolved(
			syncExporter: exporter.map { exporter in { @Sendable (item: Item) in exporter(item) } },
			exporter: exporter.map { exporter in { @Sendable (item: Item) in exporter(item) } },
			importer: importer.map { importer in { @Sendable (proxy: Proxy) in importer(proxy) } }))
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct ProxyRepresentation<Item, ProxyRepresentation>: TransferRepresentation where Item: Transferable, ProxyRepresentation: Transferable {
	// The synchronous form of the exporter, when there is one (see _proxyResolved).
	let syncExporter: (@Sendable (Item) throws -> ProxyRepresentation)?
	let exporter: (@Sendable (Item) async throws -> ProxyRepresentation)?
	let importer: (@Sendable (ProxyRepresentation) async throws -> Item)?

	public init(importing: @escaping @Sendable (ProxyRepresentation) throws -> Item) {
		self.init(syncExporter: nil, exporter: nil, importer: { try importing($0) })
	}

	@available(iOS 16.1, macOS 13.0, tvOS 16.1, watchOS 9.1, *)
	public init(importing: @escaping @Sendable (ProxyRepresentation) async throws -> Item) {
		self.init(syncExporter: nil, exporter: nil, importer: importing)
	}

	public init(exporting: @escaping @Sendable (Item) throws -> ProxyRepresentation) {
		self.init(syncExporter: exporting, exporter: { try exporting($0) }, importer: nil)
	}

	@available(iOS, introduced: 16.1, deprecated: 17.0, message: "A synchronous exporter should be used instead.")
	@available(macOS, introduced: 13.0, deprecated: 14.0, message: "A synchronous exporter should be used instead.")
	@available(tvOS, introduced: 16.1, deprecated: 17.0, message: "A synchronous exporter should be used instead.")
	@available(watchOS, introduced: 9.1, deprecated: 10.0, message: "A synchronous exporter should be used instead.")
	public init(exporting: @escaping @Sendable (Item) async throws -> ProxyRepresentation) {
		self.init(syncExporter: nil, exporter: exporting, importer: nil)
	}

	public init(exporting: @escaping @Sendable (Item) throws -> ProxyRepresentation, importing: @escaping @Sendable (ProxyRepresentation) throws -> Item) {
		self.init(syncExporter: exporting, exporter: { try exporting($0) }, importer: { try importing($0) })
	}

	@available(iOS, introduced: 16.1, deprecated: 17.0, message: "A synchronous exporter should be used instead.")
	@available(macOS, introduced: 13.0, deprecated: 14.0, message: "A synchronous exporter should be used instead.")
	@available(tvOS, introduced: 16.1, deprecated: 17.0, message: "A synchronous exporter should be used instead.")
	@available(watchOS, introduced: 9.1, deprecated: 10.0, message: "A synchronous exporter should be used instead.")
	public init(exporting: @escaping @Sendable (Item) async throws -> ProxyRepresentation, importing: @escaping @Sendable (ProxyRepresentation) async throws -> Item) {
		self.init(syncExporter: nil, exporter: exporting, importer: importing)
	}

	@available(iOS 17.2, macOS 14.2, tvOS 17.2, watchOS 10.2, *)
	public init(exporting: @escaping @Sendable (Item) throws -> ProxyRepresentation, importing: @escaping @Sendable (ProxyRepresentation) async throws -> Item) {
		self.init(syncExporter: exporting, exporter: { try exporting($0) }, importer: importing)
	}

	init(syncExporter: (@Sendable (Item) throws -> ProxyRepresentation)?, exporter: (@Sendable (Item) async throws -> ProxyRepresentation)?, importer: (@Sendable (ProxyRepresentation) async throws -> Item)?) {
		self.syncExporter = syncExporter
		self.exporter = exporter
		self.importer = importer
	}

	public typealias Body = Never

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		let representation = value.value
		return _TransferRepresentationOutputs(storage: _proxyResolved(syncExporter: representation.syncExporter, exporter: representation.exporter, importer: representation.importer))
	}
}

// MARK: tuple

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct TupleTransferRepresentation<Item, Value>: TransferRepresentation where Item: Transferable, Value: Sendable {
	public var body: some TransferRepresentation { _ResolvedRepresentation<Item>(storage: _decompose(self)) }

	@usableFromInline
	internal var value: Value

	@usableFromInline
	internal init(_ value: Value) { self.value = value }

	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		_TransferRepresentationOutputs(storage: Mirror(reflecting: value.value.value).children.flatMap { child -> [ResolvedTransferRepresentation] in
			guard let representation = child.value as? any TransferRepresentation else {
				preconditionFailure("\(type(of: child.value)) in a transfer representation block is not a TransferRepresentation")
			}
			return _decomposeAny(representation, inputs: inputs)
		})
	}
}

/// Representations that were resolved already, standing in for the tuple's opaque body.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
struct _ResolvedRepresentation<Item: Transferable>: TransferRepresentation {
	typealias Body = Never
	let storage: [ResolvedTransferRepresentation]

	static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		_TransferRepresentationOutputs(storage: value.value.storage)
	}
}

// MARK: modifiers

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension TransferRepresentation {
	public func visibility(_ visibility: TransferRepresentationVisibility) -> some TransferRepresentation<Self.Item> {
		_ModifiedRepresentation<Self>(base: self) { entries in entries.map { var entry = $0; entry.visibility = visibility; return entry } }
	}

	public func suggestedFileName(_ fileName: String) -> some TransferRepresentation<Self.Item> {
		_ModifiedRepresentation<Self>(base: self) { entries in entries.map { var entry = $0; entry.suggestedFileNameStorage = .static(fileName); return entry } }
	}

	@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
	public func suggestedFileName(_ fileName: @escaping @Sendable (Self.Item) -> String?) -> some TransferRepresentation<Self.Item> {
		_ModifiedRepresentation<Self>(base: self) { entries in entries.map { var entry = $0; entry.suggestedFileNameStorage = .dynamic { fileName($0 as! Self.Item) }; return entry } }
	}

	public func exportingCondition(_ condition: @escaping @Sendable (Self.Item) -> Bool) -> _ConditionalTransferRepresentation<Self> {
		_ConditionalTransferRepresentation<Self>(base: self, condition: condition)
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
struct _ModifiedRepresentation<Base: TransferRepresentation>: TransferRepresentation {
	typealias Item = Base.Item
	typealias Body = Never
	let base: Base
	let modify: @Sendable ([ResolvedTransferRepresentation]) -> [ResolvedTransferRepresentation]

	static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		let modified = value.value
		return _TransferRepresentationOutputs(storage: modified.modify(_decompose(modified.base, inputs: inputs)))
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct _ConditionalTransferRepresentation<Base>: TransferRepresentation where Base: TransferRepresentation {
	let base: Base
	let condition: @Sendable (Base.Item) -> Bool

	init(base: Base, condition: @escaping @Sendable (Base.Item) -> Bool) {
		self.base = base
		self.condition = condition
	}

	public typealias Item = Base.Item

	@available(iOS 16.0, tvOS 16.0, watchOS 9.0, macOS 13.0, *)
	public typealias Body = Never

	/// An entry already conditional needs both conditions to hold.
	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		let conditional = value.value
		let condition = conditional.condition
		return _TransferRepresentationOutputs(storage: _decompose(conditional.base, inputs: inputs).map { inner in
			var entry = inner
			let innerCondition = inner.exportingCondition
			entry.exportingCondition = { item in
				if let innerCondition, try !innerCondition(item) { return false }
				return condition(item as! Base.Item)
			}
			return entry
		})
	}
}
