// SPDX-License-Identifier: Apache-2.0
//
// NSItemProvider support for Transferable. Written for Darling from the module's public declarations and its public
// documentation; no Apple binary or private source was read.

import Foundation
import UniformTypeIdentifiers

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension NSItemProvider {
	/// Takes the item now and registers a representation per exporting entry that accepts it; each exports when loaded.
	public func register<T>(_ transferable: @autoclosure @escaping @Sendable () -> T) where T: Transferable {
		let item = transferable()
		for entry in T._allEntries() where entry.exporting != nil && entry.accepts(item) {
			_registerEntry(entry, removesTemporaryFiles: true) {
				do { return .success(try await entry._export(item)) } catch { return .failure(error) }
			}
		}
	}

	/// Exports the item now, once per exporting entry, and registers the results. The autoclosure is declared escaping
	/// to match the existing symbol, but it is evaluated before the first suspension.
	@_spi(CoreTransferable) public func registerTransferable<T>(_ transferable: @autoclosure @escaping @Sendable () -> T) async where T: Transferable {
		let item = transferable()
		for entry in T._allEntries() where entry.exporting != nil && entry.accepts(item) {
			let result: Result<_SentPayload, any Error>
			do { result = .success(try await entry._export(item)) } catch { result = .failure(error) }
			// The same file answers every load, so a temporary one is not removed here.
			_registerEntry(entry, removesTemporaryFiles: false) { result }
		}
	}

	@_spi(CoreTransferable) public convenience init<T>(transferable: @autoclosure @escaping @Sendable () -> T) where T: Transferable {
		self.init()
		register(transferable())
	}

	private func _registerEntry(_ entry: ResolvedTransferRepresentation, removesTemporaryFiles: Bool, produce: @escaping @Sendable () async -> Result<_SentPayload, any Error>) {
		let visibility = entry.visibility._itemProviderVisibility
		if entry.isFile {
			registerFileRepresentation(forTypeIdentifier: entry.contentType.identifier, fileOptions: entry.shouldAttemptToOpenInPlace == true ? .openInPlace : [], visibility: visibility) { completion in
				Self._run(produce) { result in
					switch result {
					case .success(.file(let sent)):
						completion(sent.file, sent.allowAccessingOriginalFile, nil)
						if removesTemporaryFiles, sent.isTemporarySentFile { try? FileManager.default.removeItem(at: sent.file) }
					case .success(.data):
						completion(nil, false, _TransferError.invalidData("a file representation produced bytes") as NSError)
					case .failure(let error):
						completion(nil, false, error as NSError)
					}
				}
			}
		} else {
			registerDataRepresentation(forTypeIdentifier: entry.contentType.identifier, visibility: visibility) { completion in
				Self._run(produce) { result in
					switch result {
					case .success(.data(let data)):
						completion(data, nil)
					case .success(.file):
						completion(nil, _TransferError.invalidData("a data representation produced a file") as NSError)
					case .failure(let error):
						completion(nil, error as NSError)
					}
				}
			}
		}
	}

	/// Loads a `T` from the first of its importing entries whose type the provider holds.
	public func loadTransferable<T>(type transferableType: T.Type, completionHandler: @escaping @Sendable (Result<T, any Error>) -> Void) -> Progress where T: Transferable {
		let progress = Progress(totalUnitCount: 1)
		guard let entry = T._allEntries().first(where: { $0.importing != nil && hasItemConforming(toTypeIdentifier: $0.contentType.identifier) }) else {
			progress.completedUnitCount = 1
			completionHandler(.failure(TransferableError.importFailed))
			return progress
		}
		// `scratch` is a directory made for this load; it goes once the importer is done with the file in it.
		let finish: @Sendable (_ReceivedPayload, _ scratch: URL?) -> Void = { payload, scratch in
			Task {
				// macOS keeps a received file past the completion and removes it shortly after.
				defer {
					if let scratch { DispatchQueue.global().asyncAfter(deadline: .now() + 1) { try? FileManager.default.removeItem(at: scratch) } }
				}
				do {
					guard let item = try await entry._import(payload) as? T else { throw _TransferError.invalidData("not a \(T.self)") }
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
				guard let url else { return completionHandler(.failure(error ?? TransferableError.importFailed)) }
				if isInPlace { return finish(.file(ReceivedTransferredFile(file: url, isOriginalFile: true)), nil) }
				do {
					let directory = try _makeScratchDirectory()
					do {
						let copy = directory.appendingPathComponent(_safeName(url.lastPathComponent) ?? "Untitled")
						try FileManager.default.copyItem(at: url, to: copy)
						finish(.file(ReceivedTransferredFile(file: copy, isOriginalFile: false)), directory)
					} catch {
						try? FileManager.default.removeItem(at: directory)
						throw error
					}
				} catch {
					completionHandler(.failure(error))
				}
			}
			if entry.shouldAttemptToOpenInPlace == true {
				return loadInPlaceFileRepresentation(forTypeIdentifier: type, completionHandler: load)
			}
			return loadFileRepresentation(forTypeIdentifier: type) { url, error in load(url, false, error) }
		}
		return loadDataRepresentation(forTypeIdentifier: type) { data, error in
			guard let data else { return completionHandler(.failure(error ?? TransferableError.importFailed)) }
			finish(.data(data), nil)
		}
	}

	/// Runs `produce` and hands its result over; the progress completes on success and on failure.
	private static func _run(_ produce: @escaping @Sendable () async -> Result<_SentPayload, any Error>, deliver: @escaping @Sendable (Result<_SentPayload, any Error>) -> Void) -> Progress? {
		let progress = Progress(totalUnitCount: 1)
		Task {
			deliver(await produce())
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
