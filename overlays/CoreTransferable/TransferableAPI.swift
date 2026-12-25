// SPDX-License-Identifier: Apache-2.0
//
// The Transferable import and export API. Written for Darling from the module's public declarations and its public
// documentation; no Apple binary or private source was read.

import Foundation
import UniformTypeIdentifiers

@available(iOS 18.2, macOS 15.2, tvOS 18.2, watchOS 11.2, visionOS 2.2, *)
extension Transferable {
	/// The content types this type exports, in order of fidelity.
	public static func exportedContentTypes(visibility: TransferRepresentationVisibility = .all) -> [UTType] {
		_uniqueTypes(_allEntries().filter { $0.exporting != nil && $0.visibility._isAtLeastAsVisible(as: visibility) })
	}

	/// The content types this type imports, in order of fidelity.
	public static func importedContentTypes() -> [UTType] {
		_uniqueTypes(_allEntries().filter { $0.importing != nil })
	}

	/// The content types this item exports now: the conditions of the representations are applied to it.
	public func exportedContentTypes(_ visibility: TransferRepresentationVisibility = .all) -> [UTType] {
		Self._uniqueTypes(_exportCandidates(as: nil).filter { $0.visibility._isAtLeastAsVisible(as: visibility) })
	}

	public func importedContentTypes() -> [UTType] { Self.importedContentTypes() }

	public init(importing file: URL, contentType: UTType?) async throws {
		self = try await Self._importing(.file(ReceivedTransferredFile(file: file, isOriginalFile: true)), contentType: contentType)
	}

	/// Exports the item as a file in `destinationDirectory`, and returns the file.
	public func export(to destinationDirectory: URL, contentType: UTType?) async throws -> URL {
		let (entry, payload) = try await _exporting(as: contentType)
		switch payload {
		case .data(let data):
			// Bytes replace a file of the same name; only a sent file is renamed out of the way.
			let destination = destinationDirectory.appendingPathComponent(_fileName(suggested: entry.fileName(for: self), for: entry.contentType))
			try _exportingFile { try data.write(to: destination, options: .atomic) }
			return destination
		case .file:
			return try await _withFile(payload, type: entry.contentType, suggestedName: nil) { source in
				try _exportingFile { try Self._copy(source, into: destinationDirectory) }
			}
		}
	}

	/// Exports the item to a file that exists only while `fileHandler` runs.
	public func withExportedFile<Result>(contentType: UTType?, fileHandler: (URL) async throws -> Result) async throws -> Result {
		let (entry, payload) = try await _exporting(as: contentType)
		return try await _withFile(payload, type: entry.contentType, suggestedName: entry.fileName(for: self), fileHandler)
	}

	/// The file name the first exporting representation suggests, whether or not its condition holds.
	public var suggestedFilename: String? {
		Self._allEntries().first { $0.exporting != nil }?.fileName(for: self)
	}

	public init(importing data: Data, contentType: UTType?) async throws {
		self = try await Self._importing(.data(data), contentType: contentType)
	}

	public func exported(as contentType: UTType?) async throws -> Data {
		try await _bytes(of: _exporting(as: contentType).payload)
	}

	// The next members have no declaration in the public interface (the cache library exports them; AppKit and SwiftUI
	// link them), so they are SPI. Their parameter and result types come from the symbol names.

	/// The content types this type can import.
	@_spi(CoreTransferable) public static var readableContentTypes: [UTType] { importedContentTypes() }

	/// The content types this type can export.
	@_spi(CoreTransferable) public static var writableContentTypes: [UTType] { exportedContentTypes() }

	@_spi(CoreTransferable) public static func exportedDataContentTypes(visibility: TransferRepresentationVisibility) -> [UTType] {
		_uniqueTypes(_allEntries().filter { $0.exporting != nil && !$0.isFile && $0.visibility._isAtLeastAsVisible(as: visibility) })
	}

	@_spi(CoreTransferable) public static func exportedFileContentTypes(visibility: TransferRepresentationVisibility) -> [UTType] {
		_uniqueTypes(_allEntries().filter { $0.exporting != nil && $0.isFile && $0.visibility._isAtLeastAsVisible(as: visibility) })
	}

	@_spi(CoreTransferable) public func data(contentType: UTType) async throws -> Data {
		try await exported(as: contentType)
	}

	@_spi(CoreTransferable) public init(data: Data, contentType: UTType) async throws {
		try await self.init(importing: data, contentType: contentType)
	}

	@_spi(CoreTransferable) public func file(contentType: UTType, fileHandler: (URL) -> Void) async throws {
		try await withExportedFile(contentType: contentType) { fileHandler($0) }
	}

	static func _uniqueTypes(_ entries: [ResolvedTransferRepresentation]) -> [UTType] {
		var seen = Set<UTType>()
		return entries.map(\.contentType).filter { seen.insert($0).inserted }
	}

	/// Copies under the source's name, or under a unique one when that is taken. The copy itself reports it, so two
	/// exports cannot both settle on one name.
	static func _copy(_ source: URL, into directory: URL) throws -> URL {
		let name = source.lastPathComponent
		var destination = directory.appendingPathComponent(name)
		do {
			try FileManager.default.copyItem(at: source, to: destination)
		} catch where _isFileExists(error) {
			let base = (name as NSString).deletingPathExtension, ext = (name as NSString).pathExtension
			let unique = "\(base)-\(UUID().uuidString)"
			destination = directory.appendingPathComponent(ext.isEmpty ? unique : "\(unique).\(ext)")
			try FileManager.default.copyItem(at: source, to: destination)
		}
		return destination
	}
}

// Foundation reports a Cocoa error, or EEXIST when the file appears while it copies.
private func _isFileExists(_ error: any Error) -> Bool {
	(error as? CocoaError)?.code == .fileWriteFileExists || (error as? POSIXError)?.code == .EEXIST
}
