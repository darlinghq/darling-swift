// SPDX-License-Identifier: Apache-2.0
//
// NSItemProvider support for Transferable. Written for Darling from the module's public declarations and its public
// documentation; no Apple binary or private source was read.

import Foundation
import UniformTypeIdentifiers

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension NSItemProvider {
	/// Registers a representation per exporting entry of `T`; each loads the item and exports it when asked.
	public func register<T>(_ transferable: @autoclosure @escaping @Sendable () -> T) where T: Transferable {
		_register { transferable() }
	}

	@_spi(CoreTransferable) public convenience init<T>(transferable: @autoclosure @escaping @Sendable () -> T) where T: Transferable {
		self.init()
		register(transferable())
	}

	private func _register<T: Transferable>(_ transferable: @escaping @Sendable () async -> T) {
		for entry in T._allEntries() where entry.exporter != nil {
			let visibility = entry.visibility._itemProviderVisibility
			if entry.isFile {
				registerFileRepresentation(forTypeIdentifier: entry.contentType.identifier, fileOptions: entry.shouldOpenInPlace ? .openInPlace : [], visibility: visibility) { completion in
					Self._run(entry, transferable, completion: { payload in
						guard case .file(let sent) = payload else { return completion(nil, false, nil) }
						completion(sent.file, sent.allowAccessingOriginalFile, nil)
					}, failure: { completion(nil, false, $0 as NSError) })
				}
			} else {
				registerDataRepresentation(forTypeIdentifier: entry.contentType.identifier, visibility: visibility) { completion in
					Self._run(entry, transferable, completion: { payload in
						guard case .data(let data) = payload else { return completion(nil, nil) }
						completion(data, nil)
					}, failure: { completion(nil, $0 as NSError) })
				}
			}
		}
	}

	/// Loads a `T` from the first of its importing entries whose type the provider holds.
	public func loadTransferable<T>(type transferableType: T.Type, completionHandler: @escaping @Sendable (Result<T, any Error>) -> Void) -> Progress where T: Transferable {
		let progress = Progress(totalUnitCount: 1)
		guard let entry = T._allEntries().first(where: { $0.importer != nil && hasItemConforming(toTypeIdentifier: $0.contentType.identifier) }), let importer = entry.importer else {
			completionHandler(.failure(_TransferError.noImportableRepresentation(nil)))
			return progress
		}
		let finish: @Sendable (_ReceivedPayload) -> Void = { payload in
			Task {
				do {
					guard let item = try await importer(payload) as? T else { throw _TransferError.invalidData("not a \(T.self)") }
					completionHandler(.success(item))
				} catch {
					completionHandler(.failure(error))
				}
			}
		}
		let type = entry.contentType.identifier
		if entry.isFile {
			// The provider removes the file it hands over when this handler returns, so the item reads a copy.
			let load: @Sendable (URL?, Bool, (any Error)?) -> Void = { url, isInPlace, error in
				guard let url else { return completionHandler(.failure(error ?? _TransferError.noImportableRepresentation(entry.contentType))) }
				if isInPlace { return finish(.file(ReceivedTransferredFile(file: url, isOriginalFile: true))) }
				do {
					let directory = try _makeScratchDirectory()
					let copy = directory.appendingPathComponent(url.lastPathComponent)
					try FileManager.default.copyItem(at: url, to: copy)
					finish(.file(ReceivedTransferredFile(file: copy, isOriginalFile: false)))
				} catch {
					completionHandler(.failure(error))
				}
			}
			if entry.shouldOpenInPlace {
				return loadInPlaceFileRepresentation(forTypeIdentifier: type, completionHandler: load)
			}
			return loadFileRepresentation(forTypeIdentifier: type) { url, error in load(url, false, error) }
		}
		return loadDataRepresentation(forTypeIdentifier: type) { data, error in
			guard let data else { return completionHandler(.failure(error ?? _TransferError.noImportableRepresentation(entry.contentType))) }
			finish(.data(data))
		}
	}

	private static func _run<T: Transferable>(_ entry: _Entry, _ transferable: @escaping @Sendable () async -> T, completion: @escaping @Sendable (_SentPayload) -> Void, failure: @escaping @Sendable (any Error) -> Void) -> Progress? {
		let progress = Progress(totalUnitCount: 1)
		Task {
			let item = await transferable()
			guard entry.accepts(item), let exporter = entry.exporter else { return failure(_TransferError.noExportableRepresentation(entry.contentType)) }
			do {
				completion(try await exporter(item))
			} catch {
				failure(error)
			}
			progress.completedUnitCount = 1
		}
		return progress
	}
}

extension TransferRepresentationVisibility {
	var _itemProviderVisibility: NSItemProviderRepresentationVisibility {
		switch _id {
		case 0: return .all
		case 1: return .team
		case 2: return .group
		default: return .ownProcess
		}
	}
}
