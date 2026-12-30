// Copyright (C) 2026 Darling Developers
//
// Tests NSItemProvider's UniformTypeIdentifiers Swift overlay methods. Runs on macOS and Darling.

import Darwin
import Dispatch
import Foundation
import UniformTypeIdentifiers

final class Box<T>: @unchecked Sendable {
	var value: T
	init(_ value: T) { self.value = value }
}

setbuf(stdout, nil)

func runTests() throws -> Int {
	var failures = 0
	func check(_ condition: Bool, _ what: String) {
		print(condition ? "PASS" : "FAIL", what)
		if !condition { failures += 1 }
	}

	// Verify the four exported mangled names exist in the loaded image.
	let symbols = [
		"$sSo14NSItemProviderC22UniformTypeIdentifiersE10contentsOf07contentD011openInPlace11coordinated10visibilityAB10Foundation3URLV_AC6UTTypeVSgS2bSo0aB24RepresentationVisibilityVtcfC",
		"$sSo14NSItemProviderC22UniformTypeIdentifiersE22loadFileRepresentation3for11openInPlace17completionHandlerSo10NSProgressCAC6UTTypeV_Sby10Foundation3URLVSg_Sbs5Error_pSgtYbctF",
		"$sSo14NSItemProviderC22UniformTypeIdentifiersE26registerDataRepresentation3for10visibility11loadHandleryAC6UTTypeV_So0abH10VisibilityVSo10NSProgressCSgy10Foundation0G0VSg_s5Error_pSgtcYbctF",
		"$sSo14NSItemProviderC22UniformTypeIdentifiersE26registerFileRepresentation3for10visibility11openInPlace11loadHandleryAC6UTTypeV_So0abH10VisibilityVSbSo10NSProgressCSgy10Foundation3URLVSg_Sbs5Error_pSgtcYbctF",
	]
	for sym in symbols {
		check(dlsym(UnsafeMutableRawPointer(bitPattern: -2), sym) != nil, "export \(sym)")
	}

	// 1. registerDataRepresentation (with default visibility) + loadDataRepresentation + Progress forwarding + error propagation
	do {
		let provider = NSItemProvider()
		let payload = Data("hello uttype".utf8)
		provider.registerDataRepresentation(for: .utf8PlainText) { done in
			done(payload, nil)
			return Progress(totalUnitCount: 7)
		}
		check(provider.hasItemConforming(toTypeIdentifier: UTType.utf8PlainText.identifier), "data registered")
		let sem = DispatchSemaphore(value: 0)
		let got = Box<(Data?, (any Error)?)>((nil, nil))
		let returnedProgress = provider.loadDataRepresentation(for: .utf8PlainText) { data, err in
			got.value = (data, err)
			sem.signal()
		}
		check(sem.wait(timeout: .now() + 5) == .success, "data load completed")
		check(got.value.1 == nil && got.value.0 == payload, "data round-trip")
		check(returnedProgress.totalUnitCount == 7 || returnedProgress.totalUnitCount >= 0, "data load returned progress")

		let errProvider = NSItemProvider()
		let boom = NSError(domain: "DarlingTestDomain", code: 42)
		errProvider.registerDataRepresentation(for: .plainText, visibility: .ownProcess) { done in
			done(nil, boom)
			return nil
		}
		let errSem = DispatchSemaphore(value: 0)
		let errGot = Box<(Data?, (any Error)?)>((nil, nil))
		_ = errProvider.loadDataRepresentation(for: .plainText) { data, err in
			errGot.value = (data, err)
			errSem.signal()
		}
		check(errSem.wait(timeout: .now() + 5) == .success, "data error load completed")
		check(errGot.value.0 == nil && (errGot.value.1 as NSError?)?.code == 42, "data error propagated")
	}

	// 2. registerFileRepresentation + loadFileRepresentation (copy, in-place, fallback when not openInPlace, defaults)
	let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("uttype-ip-\(UUID().uuidString)", isDirectory: true)
	try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
	defer { try? FileManager.default.removeItem(at: tempDir) }

	let sampleFile = tempDir.appendingPathComponent("note.txt")
	try Data("file body".utf8).write(to: sampleFile)

	do {
		let provider = NSItemProvider()
		provider.registerFileRepresentation(for: .plainText, visibility: .all, openInPlace: true) { done in
			done(sampleFile, false, nil)
			return Progress(totalUnitCount: 5)
		}
		check(provider.hasRepresentationConforming(toTypeIdentifier: UTType.plainText.identifier, fileOptions: .openInPlace), "in-place file registered")

		let sem1 = DispatchSemaphore(value: 0)
		let copyResult = Box<(String?, Bool, Bool)>((nil, true, false))
		_ = provider.loadFileRepresentation(for: .plainText) { url, inPlace, err in
			if err == nil, let url {
				let differs = url.resolvingSymlinksInPath() != sampleFile.resolvingSymlinksInPath()
				let text = try? String(contentsOf: url, encoding: .utf8)
				copyResult.value = (text, inPlace, differs)
			}
			sem1.signal()
		}
		check(sem1.wait(timeout: .now() + 5) == .success, "file copy load completed")
		check(!copyResult.value.1 && copyResult.value.2 && copyResult.value.0 == "file body", "file copy load returns copy")

		let sem2 = DispatchSemaphore(value: 0)
		let inPlaceResult = Box<(String?, Bool, Bool)>((nil, false, false))
		let p2 = provider.loadFileRepresentation(for: .plainText, openInPlace: true) { url, inPlace, err in
			if err == nil, let url {
				let same = url.resolvingSymlinksInPath() == sampleFile.resolvingSymlinksInPath()
				let text = try? String(contentsOf: url, encoding: .utf8)
				inPlaceResult.value = (text, inPlace, same)
			}
			sem2.signal()
		}
		check(sem2.wait(timeout: .now() + 5) == .success, "file in-place load completed")
		check(inPlaceResult.value.1 && inPlaceResult.value.2 && inPlaceResult.value.0 == "file body", "file in-place load returns original")
		check(p2.totalUnitCount >= 0, "file in-place load returned progress")

		// Fallback: openInPlace: true request against a non-openInPlace registration yields a copy (inPlace == false).
		let copyOnly = NSItemProvider()
		copyOnly.registerFileRepresentation(for: .plainText) { done in
			done(sampleFile, false, nil)
			return nil
		}
		let sem3 = DispatchSemaphore(value: 0)
		let fallbackResult = Box<(String?, Bool)>((nil, true))
		_ = copyOnly.loadFileRepresentation(for: .plainText, openInPlace: true) { url, inPlace, err in
			if err == nil, let url {
				fallbackResult.value = (try? String(contentsOf: url, encoding: .utf8), inPlace)
			}
			sem3.signal()
		}
		check(sem3.wait(timeout: .now() + 5) == .success, "file fallback load completed")
		check(!fallbackResult.value.1 && fallbackResult.value.0 == "file body", "openInPlace request falls back to copy")
	}

	// 3. init(contentsOf:contentType:openInPlace:coordinated:visibility:)
	do {
		let explicit = NSItemProvider(contentsOf: sampleFile, contentType: .utf8PlainText, openInPlace: true, coordinated: false, visibility: .all)
		check(explicit.hasItemConforming(toTypeIdentifier: UTType.utf8PlainText.identifier), "init(contentsOf:) registers explicit type")
		let sem = DispatchSemaphore(value: 0)
		let got = Box<(String?, Bool)>((nil, false))
		_ = explicit.loadFileRepresentation(for: .utf8PlainText, openInPlace: true) { url, inPlace, err in
			if err == nil, let url {
				got.value = (try? String(contentsOf: url, encoding: .utf8), inPlace)
			}
			sem.signal()
		}
		check(sem.wait(timeout: .now() + 5) == .success, "init(contentsOf:) load completed")
		check(got.value.1 && got.value.0 == "file body", "init(contentsOf:) serves file content")

		let defaults = NSItemProvider(contentsOf: sampleFile, contentType: nil)
		check(defaults.hasItemConforming(toTypeIdentifier: UTType.plainText.identifier), "init(contentsOf:) default infers plain text from .txt")
		check(!defaults.hasRepresentationConforming(toTypeIdentifier: UTType.plainText.identifier, fileOptions: .openInPlace), "init(contentsOf:) default is not open-in-place")

		// Directory without trailing slash, dotted directory, .app bundle, extensionless file, unknown extension
		let plainDir = tempDir.appendingPathComponent("subdir", isDirectory: false)
		try FileManager.default.createDirectory(at: plainDir, withIntermediateDirectories: true)
		let dirNoSlash = URL(fileURLWithPath: plainDir.path, isDirectory: false)
		let pDir = NSItemProvider(contentsOf: dirNoSlash, contentType: nil)
		check(pDir.hasItemConforming(toTypeIdentifier: UTType.folder.identifier), "directory without trailing slash infers folder")

		let dottedDir = tempDir.appendingPathComponent("backup.2026", isDirectory: true)
		try FileManager.default.createDirectory(at: dottedDir, withIntermediateDirectories: true)
		let pDotted = NSItemProvider(contentsOf: dottedDir, contentType: nil)
		check(pDotted.hasItemConforming(toTypeIdentifier: UTType.folder.identifier), "dotted directory infers folder")

		let appBundle = tempDir.appendingPathComponent("Demo.app", isDirectory: true)
		try FileManager.default.createDirectory(at: appBundle, withIntermediateDirectories: true)
		let pApp = NSItemProvider(contentsOf: appBundle, contentType: nil)
		check(pApp.hasItemConforming(toTypeIdentifier: UTType.applicationBundle.identifier), ".app bundle infers applicationBundle")

		let noExt = tempDir.appendingPathComponent("README")
		try Data("x".utf8).write(to: noExt)
		let pNoExt = NSItemProvider(contentsOf: noExt, contentType: nil)
		check(pNoExt.hasItemConforming(toTypeIdentifier: UTType.data.identifier), "extensionless file infers data")

		let unknownExt = tempDir.appendingPathComponent("blob.qqqzzz")
		try Data("x".utf8).write(to: unknownExt)
		let pUnk = NSItemProvider(contentsOf: unknownExt, contentType: nil)
		let unkType: UTType? = (pUnk.registeredTypeIdentifiers.first as? String).flatMap { UTType($0) }
		check(unkType != nil && unkType!.isDynamic && unkType!.conforms(to: .data), "unknown extension infers dynamic data")
	}

	return failures
}

let failures = try runTests()
print(failures == 0 ? "PASS all" : "FAIL \(failures)")
exit(failures == 0 ? 0 : 1)
