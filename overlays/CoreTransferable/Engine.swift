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

/// What an importer is given: bytes or a file.
enum _ReceivedPayload: Sendable {
	case data(Data)
	case file(ReceivedTransferredFile)
}

enum _TransferError: Error, CustomStringConvertible {
	case invalidData(String)

	var description: String {
		switch self {
		case .invalidData(let reason): return "invalid data: \(reason)"
		}
	}
}

extension TransferableError {
	static func _noExport(_ type: UTType?) -> TransferableError { type.map { .noConformingContentTypesForExport(type: $0) } ?? .exportFailed }
}

func _decompose<R: TransferRepresentation>(_ representation: R, inputs: _TransferRepresentationInputs = _TransferRepresentationInputs()) -> [ResolvedTransferRepresentation] {
	R._decomposedTransferRepresentation(_TransferRepresentationValue(representation), inputs: inputs).storage
}

func _decomposeAny(_ representation: any TransferRepresentation, inputs: _TransferRepresentationInputs) -> [ResolvedTransferRepresentation] {
	_decompose(representation, inputs: inputs)
}

extension Transferable {
	static func _allEntries() -> [ResolvedTransferRepresentation] { _decompose(transferRepresentation) }
}

extension ResolvedTransferRepresentation {
	func _export(_ item: any Transferable) async throws -> _SentPayload {
		guard let exporting else { throw TransferableError.exportFailed }
		let currency: any TransferableCurrency
		do { currency = try await exporting(item) } catch { throw TransferableError.exportFailed }
		if let data = currency as? Data { return .data(data) }
		if let file = currency as? SentTransferredFile { return .file(file) }
		throw _TransferError.invalidData("an exporter produced \(type(of: currency)), not bytes or a file")
	}

	/// Runs the importer on `payload`: a file importer given bytes reads a scratch file, a data importer given a file
	/// reads its bytes.
	func _import(_ payload: _ReceivedPayload) async throws -> any Transferable {
		do {
			return try await _runImporter(payload)
		} catch {
			throw TransferableError.importFailed
		}
	}

	private func _runImporter(_ payload: _ReceivedPayload) async throws -> any Transferable {
		guard let importing else { throw TransferableError.importFailed }
		if isFile {
			switch payload {
			case .file(let received):
				return try await importing(received)
			case .data(let data):
				let directory = try _makeScratchDirectory()
				defer { try? FileManager.default.removeItem(at: directory) }
				let file = directory.appendingPathComponent(_fileName(suggested: nil, for: contentType))
				try data.write(to: file)
				return try await importing(ReceivedTransferredFile(file: file, isOriginalFile: false))
			}
		}
		switch payload {
		case .data(let data): return try await importing(data)
		case .file(let received): return try await importing(Data(contentsOf: received.file))
		}
	}
}

// MARK: files

func _makeScratchDirectory() throws -> URL {
	let directory = FileManager.default.temporaryDirectory.appendingPathComponent("CoreTransferable-\(UUID().uuidString)", isDirectory: true)
	try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
	return directory
}

/// The last path component of a suggested or received name; nil when that names no file inside a folder.
func _safeName(_ name: String?) -> String? {
	// By scalar: a "/" followed by a combining mark is one Character, and still a separator in a path.
	guard let scalars = name?.unicodeScalars.split(separator: "/").last else { return nil }
	let last = String(String.UnicodeScalarView(scalars))
	return last == "." || last == ".." ? nil : last
}

/// A file name for bytes of `type`: the suggestion or a UUID, with the extension UniformTypeIdentifiers gives it.
func _fileName(suggested: String?, for type: UTType?) -> String {
	let base = _safeName(suggested) ?? UUID().uuidString
	guard let type else { return base }
	return URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true).appendingPathComponent(base, conformingTo: type).lastPathComponent
}

/// Runs `body` with a scratch file that holds `payload`'s content, then removes it. A file keeps its own name and is
/// copied even when the receiver may access the original; the suggested name is for bytes only.
func _withFile<Result>(_ payload: _SentPayload, type: UTType, suggestedName: String?, _ body: (URL) async throws -> Result) async throws -> Result {
	let directory = try _exportingFile(_makeScratchDirectory)
	defer { try? FileManager.default.removeItem(at: directory) }
	let file: URL
	switch payload {
	case .file(let sent):
		defer { if sent.isTemporarySentFile { try? FileManager.default.removeItem(at: sent.file) } }
		file = directory.appendingPathComponent(_safeName(sent.file.lastPathComponent) ?? UUID().uuidString)
		try _exportingFile { try FileManager.default.copyItem(at: sent.file, to: file) }
	case .data(let data):
		file = directory.appendingPathComponent(_fileName(suggested: suggestedName, for: type))
		try _exportingFile { try data.write(to: file) }
	}
	return try await body(file)
}

// macOS reports a file it cannot read or write during an export as exportFailed.
func _exportingFile<Result>(_ operation: () throws -> Result) throws -> Result {
	do { return try operation() } catch { throw TransferableError.exportFailed }
}

func _bytes(of payload: _SentPayload) async throws -> Data {
	switch payload {
	case .data(let data):
		return data
	case .file(let sent):
		defer { if sent.isTemporarySentFile { try? FileManager.default.removeItem(at: sent.file) } }
		return try _exportingFile { try Data(contentsOf: sent.file) }
	}
}

// MARK: selection

extension Transferable {
	/// The entries that can export this item as `type` (or as anything, when nil), in order of fidelity.
	func _exportCandidates(as type: UTType?) -> [ResolvedTransferRepresentation] {
		Self._allEntries().filter { entry in
			entry.exporting != nil && entry.accepts(self) && (type.map { entry.contentType.conforms(to: $0) } ?? true)
		}
	}

	/// A requested type may be a supertype of a representation's type, not a subtype of it.
	static func _importCandidates(of type: UTType?) -> [ResolvedTransferRepresentation] {
		_allEntries().filter { entry in
			entry.importing != nil && (type.map { entry.contentType.conforms(to: $0) } ?? true)
		}
	}

	static func _importing(_ payload: _ReceivedPayload, contentType: UTType?) async throws -> Self {
		guard let entry = _importCandidates(of: contentType).first else { throw TransferableError.importFailed }
		guard let item = try await entry._import(payload) as? Self else {
			throw _TransferError.invalidData("the importer of \(entry.contentType.identifier) did not produce a \(Self.self)")
		}
		return item
	}

	func _exporting(as type: UTType?) async throws -> (entry: ResolvedTransferRepresentation, payload: _SentPayload) {
		// With no type asked for, macOS takes the first representation even when its condition is false.
		let chosen = type == nil ? Self._allEntries().first(where: { $0.exporting != nil }) : _exportCandidates(as: type).first
		guard let entry = chosen else { throw TransferableError._noExport(type) }
		return (entry, try await entry._export(self))
	}
}

extension TransferRepresentationVisibility {
	/// True when something of this visibility is seen at least as widely as `requested`.
	func _isAtLeastAsVisible(as requested: TransferRepresentationVisibility) -> Bool { _scope >= requested._scope }
}
