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
		_uniqueTypes(_allEntries().filter { $0.exporter != nil && $0.visibility._isAtLeastAsVisible(as: visibility) })
	}

	/// The content types this type imports, in order of fidelity.
	public static func importedContentTypes() -> [UTType] {
		_uniqueTypes(_allEntries().filter { $0.importer != nil })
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
		return try await _withFile(payload, type: entry.contentType, suggestedName: entry.suggestedFileName?(self)) { source in
			let destination = Self._unusedURL(for: source.lastPathComponent, in: destinationDirectory)
			try FileManager.default.copyItem(at: source, to: destination)
			return destination
		}
	}

	/// Exports the item to a file that exists only while `fileHandler` runs.
	public func withExportedFile<Result>(contentType: UTType?, fileHandler: (URL) async throws -> Result) async throws -> Result {
		let (entry, payload) = try await _exporting(as: contentType)
		return try await _withFile(payload, type: entry.contentType, suggestedName: entry.suggestedFileName?(self), fileHandler)
	}

	/// The file name the first representation that exports this item suggests.
	public var suggestedFilename: String? {
		_exportCandidates(as: nil).first?.suggestedFileName?(self)
	}

	public init(importing data: Data, contentType: UTType?) async throws {
		self = try await Self._importing(.data(data), contentType: contentType)
	}

	public func exported(as contentType: UTType?) async throws -> Data {
		try await _bytes(of: _exporting(as: contentType).payload)
	}

	static func _uniqueTypes(_ entries: [_Entry]) -> [UTType] {
		var seen = Set<UTType>()
		return entries.map(\.contentType).filter { seen.insert($0).inserted }
	}

	static func _unusedURL(for name: String, in directory: URL) -> URL {
		let manager = FileManager.default
		var candidate = directory.appendingPathComponent(name)
		let base = (name as NSString).deletingPathExtension, ext = (name as NSString).pathExtension
		var index = 2
		while manager.fileExists(atPath: candidate.path) {
			candidate = directory.appendingPathComponent(ext.isEmpty ? "\(base) \(index)" : "\(base) \(index).\(ext)")
			index += 1
		}
		return candidate
	}
}
