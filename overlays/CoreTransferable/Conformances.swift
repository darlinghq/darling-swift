// SPDX-License-Identifier: Apache-2.0
//
// Transferable conformances of Foundation and Swift types. Written for Darling from the module's public
// declarations and its public documentation; no Apple binary or private source was read.

import Foundation
import UniformTypeIdentifiers

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension Data: Transferable {
	public static var transferRepresentation: some TransferRepresentation {
		DataRepresentation(contentType: .data, exporting: { $0 }, importing: { $0 })
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension String: Transferable {
	public static var transferRepresentation: some TransferRepresentation {
		DataRepresentation(contentType: .utf8PlainText, exporting: { Data($0.utf8) }, importing: { String(decoding: $0, as: UTF8.self) })
	}
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension URL: Transferable {
	public static var transferRepresentation: some TransferRepresentation {
		DataRepresentation(contentType: .url, exporting: { $0._transferBytes }, importing: { try URL(_transferBytes: $0) })
		DataRepresentation(contentType: .fileURL, exporting: { $0._transferBytes }, importing: { try URL(_transferBytes: $0) })
			.exportingCondition { $0.isFileURL }
	}
}

extension URL {
	fileprivate var _transferBytes: Data { Data(absoluteString.utf8) }

	fileprivate init(_transferBytes data: Data) throws {
		guard let url = URL(string: String(decoding: data, as: UTF8.self)) else { throw _TransferError.invalidData("not a URL") }
		self = url
	}
}

@available(iOS 16.1, macOS 13.0, tvOS 16.1, watchOS 9.1, *)
extension AttributedString: Transferable {
	@available(iOS 16.1, macOS 13.0, tvOS 16.1, watchOS 9.1, *)
	public static var transferRepresentation: some TransferRepresentation {
		DataRepresentation(contentType: .utf8PlainText, exporting: { Data(String($0.characters).utf8) }, importing: { AttributedString(String(decoding: $0, as: UTF8.self)) })
	}
}
