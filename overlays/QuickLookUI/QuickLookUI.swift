// Copyright (C) 2026 Lubos Dolezel
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// libswiftQuickLookUI: the Swift initializers and property of QLPreviewReply. Written for Darling from the SDK's
// QuickLookUI.swiftmodule interface and the public QLPreviewReply.h; the Objective-C class is Darling's QuickLookUI
// framework. QuickLookUI.apinotes (next to the module map, see quicklookui.cmake) makes the three Objective-C
// initializers and the stringEncoding property SwiftPrivate, as the SDK's API notes do, so that these declarations
// are the ones a Swift client sees. A Swift error thrown by a closure becomes the NSError of the Objective-C block.
@_exported import QuickLookUI
import CoreGraphics
import Foundation
import UniformTypeIdentifiers

extension QLPreviewReply {
	// probe: P1
	public var stringEncoding: String.Encoding {
		get { String.Encoding(rawValue: __stringEncoding) }
		set(newEncoding) { __stringEncoding = newEncoding.rawValue }
	}

	convenience public init(contextSize: CGSize, isBitmap: Bool, drawUsing closure: @escaping (CGContext, QLPreviewReply) throws -> Void) {
		self.init(__contextSize: contextSize, isBitmap: isBitmap) { context, reply, error in
			do {
				try closure(context, reply)
				return true
			} catch let thrown {
				error?.pointee = thrown as NSError
				return false
			}
		}
	}

	convenience public init(forPDFWithPageSize defaultPageSize: CGSize, createDocumentUsing closure: @escaping (QLPreviewReply) throws -> PDFDocument) {
		self.init(__forPDFWithPageSize: defaultPageSize) { reply, error in
			do {
				return try closure(reply)
			} catch let thrown {
				error?.pointee = thrown as NSError
				return nil
			}
		}
	}

	convenience public init(dataOfContentType contentType: UTType, contentSize: CGSize, createDataUsing closure: @escaping (QLPreviewReply) throws -> Data) {
		self.init(__dataOfContentType: contentType._bridgeToObjectiveC(), contentSize: contentSize) { reply, error in
			do {
				return try closure(reply)
			} catch let thrown {
				error?.pointee = thrown as NSError
				return nil
			}
		}
	}
}
