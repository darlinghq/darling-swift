// SPDX-License-Identifier: Apache-2.0
//
// The engine behind CoreTransferable: a representation tree is flattened into an ordered list of entries (one per
// content type and direction), and import and export pick the first entry that fits. Written for Darling.

import Foundation
import UniformTypeIdentifiers

/// What an entry hands over when it exports: bytes, or a file.
enum _SentPayload: Sendable {
	case data(Data)
	case file(SentTransferredFile)
}

/// What an entry is given when it imports.
enum _ReceivedPayload: Sendable {
	case data(Data)
	case file(ReceivedTransferredFile)
}

/// One content type of a flattened representation tree. The item is type-erased: the engine only ever passes the
/// item type the entry was built for.
struct _Entry: Sendable {
	var contentType: UTType
	var isFile: Bool
	var shouldOpenInPlace = false
	var visibility: TransferRepresentationVisibility = .all
	var condition: (@Sendable (Any) -> Bool)?
	var suggestedFileName: (@Sendable (Any) -> String?)?
	var exporter: (@Sendable (Any) async throws -> _SentPayload)?
	var importer: (@Sendable (_ReceivedPayload) async throws -> Any)?

	func accepts(_ item: Any) -> Bool { condition?(item) ?? true }
}

enum _TransferError: Error, CustomStringConvertible {
	case noExportableRepresentation(UTType?)
	case noImportableRepresentation(UTType?)
	case invalidData(String)

	var description: String {
		switch self {
		case .noExportableRepresentation(let type):
			return "no representation exports as \(type?.identifier ?? "any content type")"
		case .noImportableRepresentation(let type):
			return "no representation imports \(type?.identifier ?? "any content type")"
		case .invalidData(let reason):
			return "invalid data: \(reason)"
		}
	}
}

/// Implemented by the representations of this module, which carry their own entries.
protocol _ResolvableRepresentation {
	func _entries() -> [_Entry]
}

func _resolve<R: TransferRepresentation>(_ representation: R) -> [_Entry] {
	if let node = representation as? any _ResolvableRepresentation { return node._entries() }
	precondition(R.Body.self != Never.self, "\(R.self) has a Never body but is not a representation of CoreTransferable")
	return _resolve(representation.body)
}

func _resolveAny(_ representation: any TransferRepresentation) -> [_Entry] { _resolve(representation) }

extension Transferable {
	static func _allEntries() -> [_Entry] { _resolve(transferRepresentation) }
}

// MARK: files

func _makeScratchDirectory() throws -> URL {
	let directory = FileManager.default.temporaryDirectory.appendingPathComponent("CoreTransferable-\(UUID().uuidString)", isDirectory: true)
	try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
	return directory
}

/// A file name for bytes of `type`: the suggestion, with the type's extension when the suggestion has none.
func _fileName(suggested: String?, for type: UTType?) -> String {
	let base = suggested.flatMap { $0.isEmpty ? nil : $0 } ?? "Untitled"
	if (base as NSString).pathExtension.isEmpty, let ext = type?.preferredFilenameExtension { return base + "." + ext }
	return base
}

/// Runs `body` with a file that holds `payload`'s content, then removes whatever copy was made for it.
func _withFile<Result>(_ payload: _SentPayload, type: UTType, suggestedName: String?, _ body: (URL) async throws -> Result) async throws -> Result {
	switch payload {
	case .file(let sent):
		if sent.allowAccessingOriginalFile || sent.isTemporarySentFile {
			defer { if sent.isTemporarySentFile { try? FileManager.default.removeItem(at: sent.file) } }
			return try await body(sent.file)
		}
		let directory = try _makeScratchDirectory()
		defer { try? FileManager.default.removeItem(at: directory) }
		let copy = directory.appendingPathComponent(suggestedName.map { _fileName(suggested: $0, for: type) } ?? sent.file.lastPathComponent)
		try FileManager.default.copyItem(at: sent.file, to: copy)
		return try await body(copy)
	case .data(let data):
		let directory = try _makeScratchDirectory()
		defer { try? FileManager.default.removeItem(at: directory) }
		let file = directory.appendingPathComponent(_fileName(suggested: suggestedName, for: type))
		try data.write(to: file)
		return try await body(file)
	}
}

func _bytes(of payload: _SentPayload) async throws -> Data {
	switch payload {
	case .data(let data):
		return data
	case .file(let sent):
		defer { if sent.isTemporarySentFile { try? FileManager.default.removeItem(at: sent.file) } }
		return try Data(contentsOf: sent.file)
	}
}

/// The importer of a data representation: it takes bytes, and reads them from the file when it is given one.
func _dataImporter<Item>(_ importing: @escaping @Sendable (Data) async throws -> Item) -> @Sendable (_ReceivedPayload) async throws -> Any {
	{ payload in
		switch payload {
		case .data(let data): return try await importing(data)
		case .file(let received): return try await importing(Data(contentsOf: received.file))
		}
	}
}

/// The importer of a file representation: it takes a file, and writes the bytes to a scratch file when it is given
/// bytes.
func _fileImporter<Item>(type: UTType, _ importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) -> @Sendable (_ReceivedPayload) async throws -> Any {
	{ payload in
		switch payload {
		case .file(let received): return try await importing(received)
		case .data(let data):
			let directory = try _makeScratchDirectory()
			defer { try? FileManager.default.removeItem(at: directory) }
			let file = directory.appendingPathComponent(_fileName(suggested: nil, for: type))
			try data.write(to: file)
			return try await importing(ReceivedTransferredFile(file: file, isOriginalFile: false))
		}
	}
}

// MARK: selection

extension Transferable {
	/// The entries that can export this item as `type` (or as anything, when nil), in order of fidelity.
	func _exportCandidates(as type: UTType?) -> [_Entry] {
		Self._allEntries().filter { entry in
			entry.exporter != nil && entry.accepts(self) && (type.map { entry.contentType.conforms(to: $0) } ?? true)
		}
	}

	static func _importCandidates(of type: UTType?) -> [_Entry] {
		_allEntries().filter { entry in
			entry.importer != nil && (type.map { $0.conforms(to: entry.contentType) } ?? true)
		}
	}

	static func _importing(_ payload: _ReceivedPayload, contentType: UTType?) async throws -> Self {
		guard let entry = _importCandidates(of: contentType).first, let importer = entry.importer else {
			throw _TransferError.noImportableRepresentation(contentType)
		}
		guard let item = try await importer(payload) as? Self else {
			throw _TransferError.invalidData("the importer of \(entry.contentType.identifier) did not produce a \(Self.self)")
		}
		return item
	}

	func _exporting(as type: UTType?) async throws -> (entry: _Entry, payload: _SentPayload) {
		guard let entry = _exportCandidates(as: type).first, let exporter = entry.exporter else {
			throw _TransferError.noExportableRepresentation(type)
		}
		return (entry, try await exporter(self))
	}
}

extension TransferRepresentationVisibility {
	/// True when something of this visibility is seen at least as widely as `requested`.
	func _isAtLeastAsVisible(as requested: TransferRepresentationVisibility) -> Bool { _scope >= requested._scope }
}
