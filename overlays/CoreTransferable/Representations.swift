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
public struct DataRepresentation<Item>: TransferRepresentation where Item: Transferable {
	let contentType: UTType
	let exporter: (@Sendable (Item) async throws -> Data)?
	let importer: (@Sendable (Data) async throws -> Item)?

	public init(contentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data, importing: @escaping @Sendable (Data) async throws -> Item) {
		self.contentType = contentType
		self.exporter = exporting
		self.importer = importing
	}

	public init(exportedContentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data) {
		self.contentType = exportedContentType
		self.exporter = exporting
		self.importer = nil
	}

	public init(importedContentType: UTType, importing: @escaping @Sendable (Data) async throws -> Item) {
		self.contentType = importedContentType
		self.exporter = nil
		self.importer = importing
	}

	public typealias Body = Never
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension DataRepresentation: _ResolvableRepresentation {
	func _entries() -> [_Entry] {
		let exporter = exporter, importer = importer
		return [_Entry(
			contentType: contentType,
			isFile: false,
			exporter: exporter.map { exporter in { @Sendable item in .data(try await exporter(item as! Item)) } },
			importer: importer.map { _dataImporter($0) })]
	}
}

// MARK: file

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct FileRepresentation<Item>: TransferRepresentation where Item: Transferable {
	let contentType: UTType
	let shouldOpenInPlace: Bool
	let exporter: (@Sendable (Item) async throws -> SentTransferredFile)?
	let importer: (@Sendable (ReceivedTransferredFile) async throws -> Item)?

	public init(contentType: UTType, shouldAttemptToOpenInPlace: Bool = false, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
		self.contentType = contentType
		self.shouldOpenInPlace = shouldAttemptToOpenInPlace
		self.exporter = exporting
		self.importer = importing
	}

	public init(exportedContentType: UTType, shouldAllowToOpenInPlace: Bool = false, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile) {
		self.contentType = exportedContentType
		self.shouldOpenInPlace = shouldAllowToOpenInPlace
		self.exporter = exporting
		self.importer = nil
	}

	public init(importedContentType: UTType, shouldAttemptToOpenInPlace: Bool = false, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
		self.contentType = importedContentType
		self.shouldOpenInPlace = shouldAttemptToOpenInPlace
		self.exporter = nil
		self.importer = importing
	}

	public typealias Body = Never
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension FileRepresentation: _ResolvableRepresentation {
	func _entries() -> [_Entry] {
		let exporter = exporter, importer = importer
		return [_Entry(
			contentType: contentType,
			isFile: true,
			shouldOpenInPlace: shouldOpenInPlace,
			exporter: exporter.map { exporter in { @Sendable item in .file(try await exporter(item as! Item)) } },
			importer: importer.map { _fileImporter(type: contentType, $0) })]
	}
}

// MARK: codable

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
@preconcurrency public struct CodableRepresentation<Item, Encoder, Decoder>: TransferRepresentation, Sendable where Item: Transferable, Item: Decodable, Item: Encodable, Encoder: TopLevelEncoder, Encoder: Sendable, Decoder: TopLevelDecoder, Decoder: Sendable, Encoder.Output == Data, Decoder.Input == Data {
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
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension CodableRepresentation: _ResolvableRepresentation {
	func _entries() -> [_Entry] {
		let encoder = encoder, decoder = decoder
		return [_Entry(
			contentType: contentType,
			isFile: false,
			exporter: { item in .data(try encoder.encode(item as! Item)) },
			importer: _dataImporter { (data: Data) in try decoder.decode(Item.self, from: data) })]
	}
}

// MARK: proxy

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct ProxyRepresentation<Item, ProxyRepresentation>: TransferRepresentation where Item: Transferable, ProxyRepresentation: Transferable {
	// The synchronous form of the exporter, when there is one: conditions and file names of the proxy's own
	// representations are evaluated on the proxy value, which only a synchronous exporter can produce there.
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
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension ProxyRepresentation: _ResolvableRepresentation {
	// The entries of the proxy type, re-pointed at the item: an export converts the item to the proxy first, an import
	// converts the proxy back.
	func _entries() -> [_Entry] {
		let syncExporter = syncExporter, exporter = exporter, importer = importer
		return ProxyRepresentation._allEntries().map { inner in
			var entry = inner
			entry.exporter = nil
			entry.importer = nil
			entry.condition = nil
			entry.suggestedFileName = nil
			if let exporter, let innerExport = inner.exporter {
				entry.exporter = { item in try await innerExport(try await exporter(item as! Item)) }
			}
			if let importer, let innerImport = inner.importer {
				entry.importer = { payload in try await importer(try await innerImport(payload) as! ProxyRepresentation) }
			}
			if let syncExporter {
				if let innerCondition = inner.condition {
					entry.condition = { item in (try? syncExporter(item as! Item)).map { innerCondition($0) } ?? false }
				}
				if let innerName = inner.suggestedFileName {
					entry.suggestedFileName = { item in (try? syncExporter(item as! Item)).flatMap { innerName($0) } }
				}
			}
			return entry
		}
	}
}

// MARK: tuple

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct TupleTransferRepresentation<Item, Value>: TransferRepresentation where Item: Transferable, Value: Sendable {
	public var body: some TransferRepresentation { _ResolvedRepresentation<Item>(entries: _entries()) }

	@usableFromInline
	internal var value: Value

	@usableFromInline
	internal init(_ value: Value) { self.value = value }
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension TupleTransferRepresentation: _ResolvableRepresentation {
	func _entries() -> [_Entry] {
		Mirror(reflecting: value).children.flatMap { child -> [_Entry] in
			guard let representation = child.value as? any TransferRepresentation else {
				preconditionFailure("\(type(of: child.value)) in a transfer representation block is not a TransferRepresentation")
			}
			return _resolveAny(representation)
		}
	}
}

/// Entries that were resolved already, standing in for the tuple's opaque body.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
struct _ResolvedRepresentation<Item: Transferable>: TransferRepresentation, _ResolvableRepresentation {
	typealias Body = Never
	let entries: [_Entry]
	func _entries() -> [_Entry] { entries }
}

// MARK: modifiers

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension TransferRepresentation {
	public func visibility(_ visibility: TransferRepresentationVisibility) -> some TransferRepresentation<Self.Item> {
		_ModifiedRepresentation<Self>(base: self) { entries in entries.map { var entry = $0; entry.visibility = visibility; return entry } }
	}

	public func suggestedFileName(_ fileName: String) -> some TransferRepresentation<Self.Item> {
		_ModifiedRepresentation<Self>(base: self) { entries in entries.map { var entry = $0; entry.suggestedFileName = { _ in fileName }; return entry } }
	}

	@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
	public func suggestedFileName(_ fileName: @escaping @Sendable (Self.Item) -> String?) -> some TransferRepresentation<Self.Item> {
		_ModifiedRepresentation<Self>(base: self) { entries in entries.map { var entry = $0; entry.suggestedFileName = { fileName($0 as! Self.Item) }; return entry } }
	}

	public func exportingCondition(_ condition: @escaping @Sendable (Self.Item) -> Bool) -> _ConditionalTransferRepresentation<Self> {
		_ConditionalTransferRepresentation<Self>(base: self, condition: condition)
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
struct _ModifiedRepresentation<Base: TransferRepresentation>: TransferRepresentation, _ResolvableRepresentation {
	typealias Item = Base.Item
	typealias Body = Never
	let base: Base
	let modify: @Sendable ([_Entry]) -> [_Entry]
	func _entries() -> [_Entry] { modify(_resolve(base)) }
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
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension _ConditionalTransferRepresentation: _ResolvableRepresentation {
	// Only exports are conditional: an entry already conditional needs both conditions to hold.
	func _entries() -> [_Entry] {
		let condition = condition
		return _resolve(base).map { inner in
			var entry = inner
			let innerCondition = inner.condition
			entry.condition = { item in (innerCondition?(item) ?? true) && condition(item as! Base.Item) }
			return entry
		}
	}
}
