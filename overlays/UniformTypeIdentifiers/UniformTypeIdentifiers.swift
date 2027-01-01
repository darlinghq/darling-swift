// UniformTypeIdentifiers Swift overlay for Darling, written from the framework's public Swift API (the
// UniformTypeIdentifiers.swiftinterface declarations apps are built against). UTType wraps an instance of
// Darling's Objective-C UTType, which holds the type table, conformances and tag lookups; every member here
// forwards to it. Built with library evolution, so apps reach UTType only through these symbols.
//
// Not included: the String extensions, the remaining NSItemProvider extensions (only init(contentsOf:...),
// registerDataRepresentation(for:...), registerFileRepresentation(for:...), loadDataRepresentation(for:),
// and loadFileRepresentation(for:...) are here), the mutating URL
// forms of appendingPathComponent(_:conformingTo:) and appendingPathExtension(for:), macOS 26's referenceAccessoryURL
// and setDefaultHandler(to:completionHandler:).

// The framework's Clang module: UTTypeReference (Darling's Objective-C UTType under its Swift name) and the UTType*
// constants. Re-exported so that clients need no module map of their own.
@_exported import UniformTypeIdentifiers
import Foundation

public struct UTType: @unchecked Sendable {
	internal let _reference: UTTypeReference

	internal init(_reference: UTTypeReference) {
		self._reference = _reference
	}
}

extension UTType {
	public init?(_ identifier: String) {
		guard let reference = UTTypeReference(identifier) else { return nil }
		self.init(_reference: reference)
	}

	public init?(filenameExtension: String, conformingTo supertype: UTType = .data) {
		guard let reference = UTTypeReference(filenameExtension: filenameExtension, conformingTo: supertype._reference) else { return nil }
		self.init(_reference: reference)
	}

	public init?(mimeType: String, conformingTo supertype: UTType = .data) {
		guard let reference = UTTypeReference(mimeType: mimeType, conformingTo: supertype._reference) else { return nil }
		self.init(_reference: reference)
	}

	public var identifier: String { _reference.identifier }
	public var preferredFilenameExtension: String? { _reference.preferredFilenameExtension }
	public var preferredMIMEType: String? { _reference.preferredMIMEType }
	public var localizedDescription: String? { _reference.localizedDescription }
	public var version: Int? { _reference.typeVersion?.intValue }
	public var referenceURL: URL? { _reference.referenceURL.map { $0 as URL } }
	public var isDynamic: Bool { _reference.isDynamic }
	public var isDeclared: Bool { _reference.isDeclared }
	public var isPublic: Bool { _reference.isPublic }
}

extension UTType {
	public func conforms(to type: UTType) -> Bool { _reference.conforms(to: type._reference) }
	public func isSupertype(of type: UTType) -> Bool { _reference.isSupertype(of: type._reference) }
	public func isSubtype(of type: UTType) -> Bool { _reference.isSubtype(of: type._reference) }

	public var supertypes: Set<UTType> {
		Set(_reference.supertypes.map { UTType(_reference: $0) })
	}
}

extension UTType {
	public init?(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) {
		guard let reference = UTTypeReference(tag: tag, tagClass: tagClass.rawValue, conformingTo: supertype?._reference) else { return nil }
		self.init(_reference: reference)
	}

	public static func types(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) -> [UTType] {
		UTTypeReference.types(tag: tag, tagClass: tagClass.rawValue, conformingTo: supertype?._reference).map { UTType(_reference: $0) }
	}

	public var tags: [UTTagClass: [String]] {
		var result: [UTTagClass: [String]] = [:]
		for (tagClass, tags) in _reference.tags {
			result[UTTagClass(rawValue: tagClass)] = tags
		}
		return result
	}
}

extension UTType {
	public init(exportedAs identifier: String, conformingTo parentType: UTType? = nil) {
		if let parentType {
			self.init(_reference: UTTypeReference(exportedAs: identifier, conformingTo: parentType._reference))
		} else {
			self.init(_reference: UTTypeReference(exportedAs: identifier))
		}
	}

	public init(importedAs identifier: String, conformingTo parentType: UTType? = nil) {
		if let parentType {
			self.init(_reference: UTTypeReference(importedAs: identifier, conformingTo: parentType._reference))
		} else {
			self.init(_reference: UTTypeReference(importedAs: identifier))
		}
	}
}

extension UTType: Equatable, Hashable {
	public static func == (lhs: UTType, rhs: UTType) -> Bool { lhs._reference.isEqual(rhs._reference) }
	public func hash(into hasher: inout Hasher) { hasher.combine(_reference.hash) }
}

extension UTType: CustomStringConvertible, CustomDebugStringConvertible {
	public var description: String { identifier }
	public var debugDescription: String { _reference.debugDescription }
}

extension UTType: ReferenceConvertible {
	public typealias ReferenceType = UTTypeReference

	public func _bridgeToObjectiveC() -> UTTypeReference { _reference }

	public static func _forceBridgeFromObjectiveC(_ source: UTTypeReference, result: inout UTType?) {
		result = UTType(_reference: source)
	}

	public static func _conditionallyBridgeFromObjectiveC(_ source: UTTypeReference, result: inout UTType?) -> Bool {
		result = UTType(_reference: source)
		return true
	}

	public static func _unconditionallyBridgeFromObjectiveC(_ source: UTTypeReference?) -> UTType {
		UTType(_reference: source!)
	}
}

// macOS encodes a built-in type as a dictionary of its identifier and an index, any other type as its identifier
// alone, and decodes both. The index is private to it, so here every type is encoded as its identifier.
extension UTType: Codable {
	private enum CodingKeys: CodingKey {
		case identifier
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.singleValueContainer()
		try container.encode(identifier)
	}

	public init(from decoder: any Decoder) throws {
		let identifier: String
		if let fields = try? decoder.container(keyedBy: CodingKeys.self) {
			identifier = try fields.decode(String.self, forKey: .identifier)
		} else {
			identifier = try decoder.singleValueContainer().decode(String.self)
		}
		guard let type = UTType(identifier) else {
			throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
				debugDescription: "\(identifier) is not a valid type identifier"))
		}
		self = type
	}
}

// How a name gets its extension, measured on macOS 26.7.3. Test: tests/uniform_type_identifiers.swift.
extension UTType {
	// The direct supertypes: those that no other supertype conforms to.
	private var _parents: [UTType] {
		let all = supertypes
		let covered = all.reduce(into: Set<UTType>()) { $0.formUnion($1.supertypes) }
		return all.subtracting(covered).sorted { $0.identifier < $1.identifier }
	}

	/// The preferred extension of this type, or else of its nearest supertype that has one.
	private var _inheritedFilenameExtension: String? {
		var level = [self]
		var seen: Set<UTType> = [self]
		while !level.isEmpty {
			if let found = level.lazy.compactMap({ $0.preferredFilenameExtension }).first { return found }
			level = level.flatMap { $0._parents }.filter { seen.insert($0).inserted }
		}
		return nil
	}

	/// What to append to a name ending in `existing` for a file of this type; nil when the name may stay.
	fileprivate func _extensionToAppend(after existing: String) -> String? {
		guard let inherited = _inheritedFilenameExtension, existing != inherited else { return nil }
		if tags[.filenameExtension]?.contains(where: { $0.caseInsensitiveCompare(existing) == .orderedSame }) == true { return nil }
		// A lookup with a supertype can return a dynamic type that only claims to conform, so require a declared one.
		if !existing.isEmpty, let current = UTType(filenameExtension: existing, conformingTo: self),
			current.isDeclared, current.conforms(to: self) {
			return nil
		}
		return inherited
	}

	fileprivate func _fileName(_ partialName: String) -> String {
		guard !partialName.isEmpty, let ext = _extensionToAppend(after: (partialName as NSString).pathExtension) else { return partialName }
		return "\(partialName).\(ext)"
	}
}

extension URL {
	@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
	public func appendingPathExtension(for contentType: UTType) -> URL {
		guard let ext = contentType._extensionToAppend(after: pathExtension) else { return self }
		return appendingPathExtension(ext)
	}
}

extension NSString {
	@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
	public func appendingPathComponent(_ partialName: String, conformingTo contentType: UTType) -> String {
		appendingPathComponent(contentType._fileName(partialName))
	}

	@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
	public func appendingPathExtension(for contentType: UTType) -> String {
		guard let ext = contentType._extensionToAppend(after: pathExtension) else { return self as String }
		return appendingPathExtension(ext) ?? (self as String)
	}
}

extension URLResourceValues {
	public var contentType: UTType? {
		(allValues[.contentTypeKey] as? UTTypeReference).map { UTType(_reference: $0) }
	}
}

// The pass types that Mail imports: identifiers and supertypes as on macOS 26.
extension UTType {
	public static var _passBundle: UTType { UTType(importedAs: "com.apple.pkpass", conformingTo: .package) }
	public static var _passData: UTType { UTType(importedAs: "com.apple.pkpass-data", conformingTo: .data) }
	public static var _passesData: UTType { UTType(importedAs: "com.apple.pkpasses-data", conformingTo: .data) }
}

extension UTType {
	public static var item: UTType { UTType(_reference: UTTypeItem) }
	public static var content: UTType { UTType(_reference: UTTypeContent) }
	public static var compositeContent: UTType { UTType(_reference: UTTypeCompositeContent) }
	public static var diskImage: UTType { UTType(_reference: UTTypeDiskImage) }
	public static var data: UTType { UTType(_reference: UTTypeData) }
	public static var directory: UTType { UTType(_reference: UTTypeDirectory) }
	public static var resolvable: UTType { UTType(_reference: UTTypeResolvable) }
	public static var symbolicLink: UTType { UTType(_reference: UTTypeSymbolicLink) }
	public static var executable: UTType { UTType(_reference: UTTypeExecutable) }
	public static var mountPoint: UTType { UTType(_reference: UTTypeMountPoint) }
	public static var aliasFile: UTType { UTType(_reference: UTTypeAliasFile) }
	public static var urlBookmarkData: UTType { UTType(_reference: UTTypeURLBookmarkData) }
	public static var url: UTType { UTType(_reference: UTTypeURL) }
	public static var fileURL: UTType { UTType(_reference: UTTypeFileURL) }
	public static var text: UTType { UTType(_reference: UTTypeText) }
	public static var plainText: UTType { UTType(_reference: UTTypePlainText) }
	public static var utf8PlainText: UTType { UTType(_reference: UTTypeUTF8PlainText) }
	public static var utf16ExternalPlainText: UTType { UTType(_reference: UTTypeUTF16ExternalPlainText) }
	public static var utf16PlainText: UTType { UTType(_reference: UTTypeUTF16PlainText) }
	public static var delimitedText: UTType { UTType(_reference: UTTypeDelimitedText) }
	public static var commaSeparatedText: UTType { UTType(_reference: UTTypeCommaSeparatedText) }
	public static var tabSeparatedText: UTType { UTType(_reference: UTTypeTabSeparatedText) }
	public static var utf8TabSeparatedText: UTType { UTType(_reference: UTTypeUTF8TabSeparatedText) }
	public static var rtf: UTType { UTType(_reference: UTTypeRTF) }
	public static var html: UTType { UTType(_reference: UTTypeHTML) }
	public static var xml: UTType { UTType(_reference: UTTypeXML) }
	public static var yaml: UTType { UTType(_reference: UTTypeYAML) }
	public static var sourceCode: UTType { UTType(_reference: UTTypeSourceCode) }
	public static var assemblyLanguageSource: UTType { UTType(_reference: UTTypeAssemblyLanguageSource) }
	public static var cSource: UTType { UTType(_reference: UTTypeCSource) }
	public static var objectiveCSource: UTType { UTType(_reference: UTTypeObjectiveCSource) }
	public static var swiftSource: UTType { UTType(_reference: UTTypeSwiftSource) }
	public static var cPlusPlusSource: UTType { UTType(_reference: UTTypeCPlusPlusSource) }
	public static var objectiveCPlusPlusSource: UTType { UTType(_reference: UTTypeObjectiveCPlusPlusSource) }
	public static var cHeader: UTType { UTType(_reference: UTTypeCHeader) }
	public static var cPlusPlusHeader: UTType { UTType(_reference: UTTypeCPlusPlusHeader) }
	public static var script: UTType { UTType(_reference: UTTypeScript) }
	public static var appleScript: UTType { UTType(_reference: UTTypeAppleScript) }
	public static var osaScript: UTType { UTType(_reference: UTTypeOSAScript) }
	public static var osaScriptBundle: UTType { UTType(_reference: UTTypeOSAScriptBundle) }
	public static var javaScript: UTType { UTType(_reference: UTTypeJavaScript) }
	public static var shellScript: UTType { UTType(_reference: UTTypeShellScript) }
	public static var perlScript: UTType { UTType(_reference: UTTypePerlScript) }
	public static var pythonScript: UTType { UTType(_reference: UTTypePythonScript) }
	public static var rubyScript: UTType { UTType(_reference: UTTypeRubyScript) }
	public static var phpScript: UTType { UTType(_reference: UTTypePHPScript) }
	public static var makefile: UTType { UTType(_reference: UTTypeMakefile) }
	public static var json: UTType { UTType(_reference: UTTypeJSON) }
	public static var propertyList: UTType { UTType(_reference: UTTypePropertyList) }
	public static var xmlPropertyList: UTType { UTType(_reference: UTTypeXMLPropertyList) }
	public static var binaryPropertyList: UTType { UTType(_reference: UTTypeBinaryPropertyList) }
	public static var pdf: UTType { UTType(_reference: UTTypePDF) }
	public static var rtfd: UTType { UTType(_reference: UTTypeRTFD) }
	public static var flatRTFD: UTType { UTType(_reference: UTTypeFlatRTFD) }
	public static var webArchive: UTType { UTType(_reference: UTTypeWebArchive) }
	public static var image: UTType { UTType(_reference: UTTypeImage) }
	public static var jpeg: UTType { UTType(_reference: UTTypeJPEG) }
	public static var tiff: UTType { UTType(_reference: UTTypeTIFF) }
	public static var gif: UTType { UTType(_reference: UTTypeGIF) }
	public static var png: UTType { UTType(_reference: UTTypePNG) }
	public static var icns: UTType { UTType(_reference: UTTypeICNS) }
	public static var bmp: UTType { UTType(_reference: UTTypeBMP) }
	public static var ico: UTType { UTType(_reference: UTTypeICO) }
	public static var rawImage: UTType { UTType(_reference: UTTypeRAWImage) }
	public static var svg: UTType { UTType(_reference: UTTypeSVG) }
	public static var livePhoto: UTType { UTType(_reference: UTTypeLivePhoto) }
	public static var heif: UTType { UTType(_reference: UTTypeHEIF) }
	public static var heic: UTType { UTType(_reference: UTTypeHEIC) }
	public static var webP: UTType { UTType(_reference: UTTypeWebP) }
	public static var threeDContent: UTType { UTType(_reference: UTType3DContent) }
	public static var usd: UTType { UTType(_reference: UTTypeUSD) }
	public static var usdz: UTType { UTType(_reference: UTTypeUSDZ) }
	public static var realityFile: UTType { UTType(_reference: UTTypeRealityFile) }
	public static var sceneKitScene: UTType { UTType(_reference: UTTypeSceneKitScene) }
	public static var arReferenceObject: UTType { UTType(_reference: UTTypeARReferenceObject) }
	public static var audiovisualContent: UTType { UTType(_reference: UTTypeAudiovisualContent) }
	public static var movie: UTType { UTType(_reference: UTTypeMovie) }
	public static var video: UTType { UTType(_reference: UTTypeVideo) }
	public static var audio: UTType { UTType(_reference: UTTypeAudio) }
	public static var quickTimeMovie: UTType { UTType(_reference: UTTypeQuickTimeMovie) }
	public static var mpeg: UTType { UTType(_reference: UTTypeMPEG) }
	public static var mpeg2Video: UTType { UTType(_reference: UTTypeMPEG2Video) }
	public static var mpeg2TransportStream: UTType { UTType(_reference: UTTypeMPEG2TransportStream) }
	public static var mp3: UTType { UTType(_reference: UTTypeMP3) }
	public static var mpeg4Movie: UTType { UTType(_reference: UTTypeMPEG4Movie) }
	public static var mpeg4Audio: UTType { UTType(_reference: UTTypeMPEG4Audio) }
	public static var appleProtectedMPEG4Audio: UTType { UTType(_reference: UTTypeAppleProtectedMPEG4Audio) }
	public static var appleProtectedMPEG4Video: UTType { UTType(_reference: UTTypeAppleProtectedMPEG4Video) }
	public static var avi: UTType { UTType(_reference: UTTypeAVI) }
	public static var aiff: UTType { UTType(_reference: UTTypeAIFF) }
	public static var wav: UTType { UTType(_reference: UTTypeWAV) }
	public static var midi: UTType { UTType(_reference: UTTypeMIDI) }
	public static var playlist: UTType { UTType(_reference: UTTypePlaylist) }
	public static var m3uPlaylist: UTType { UTType(_reference: UTTypeM3UPlaylist) }
	public static var folder: UTType { UTType(_reference: UTTypeFolder) }
	public static var volume: UTType { UTType(_reference: UTTypeVolume) }
	public static var package: UTType { UTType(_reference: UTTypePackage) }
	public static var bundle: UTType { UTType(_reference: UTTypeBundle) }
	public static var pluginBundle: UTType { UTType(_reference: UTTypePluginBundle) }
	public static var spotlightImporter: UTType { UTType(_reference: UTTypeSpotlightImporter) }
	public static var quickLookGenerator: UTType { UTType(_reference: UTTypeQuickLookGenerator) }
	public static var xpcService: UTType { UTType(_reference: UTTypeXPCService) }
	public static var framework: UTType { UTType(_reference: UTTypeFramework) }
	public static var application: UTType { UTType(_reference: UTTypeApplication) }
	public static var applicationBundle: UTType { UTType(_reference: UTTypeApplicationBundle) }
	public static var applicationExtension: UTType { UTType(_reference: UTTypeApplicationExtension) }
	public static var unixExecutable: UTType { UTType(_reference: UTTypeUnixExecutable) }
	public static var exe: UTType { UTType(_reference: UTTypeEXE) }
	public static var systemPreferencesPane: UTType { UTType(_reference: UTTypeSystemPreferencesPane) }
	public static var archive: UTType { UTType(_reference: UTTypeArchive) }
	public static var gzip: UTType { UTType(_reference: UTTypeGZIP) }
	public static var bz2: UTType { UTType(_reference: UTTypeBZ2) }
	public static var zip: UTType { UTType(_reference: UTTypeZIP) }
	public static var appleArchive: UTType { UTType(_reference: UTTypeAppleArchive) }
	public static var spreadsheet: UTType { UTType(_reference: UTTypeSpreadsheet) }
	public static var presentation: UTType { UTType(_reference: UTTypePresentation) }
	public static var database: UTType { UTType(_reference: UTTypeDatabase) }
	public static var message: UTType { UTType(_reference: UTTypeMessage) }
	public static var contact: UTType { UTType(_reference: UTTypeContact) }
	public static var vCard: UTType { UTType(_reference: UTTypeVCard) }
	public static var toDoItem: UTType { UTType(_reference: UTTypeToDoItem) }
	public static var calendarEvent: UTType { UTType(_reference: UTTypeCalendarEvent) }
	public static var emailMessage: UTType { UTType(_reference: UTTypeEmailMessage) }
	public static var internetLocation: UTType { UTType(_reference: UTTypeInternetLocation) }
	public static var internetShortcut: UTType { UTType(_reference: UTTypeInternetShortcut) }
	public static var font: UTType { UTType(_reference: UTTypeFont) }
	public static var bookmark: UTType { UTType(_reference: UTTypeBookmark) }
	public static var pkcs12: UTType { UTType(_reference: UTTypePKCS12) }
	public static var x509Certificate: UTType { UTType(_reference: UTTypeX509Certificate) }
	public static var epub: UTType { UTType(_reference: UTTypeEPUB) }
	public static var log: UTType { UTType(_reference: UTTypeLog) }
}

extension UTType {
	@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, visionOS 1.0, *)
	public static var ahap: UTType { UTType(_reference: UTTypeAHAP) }
	@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
	public static var css: UTType { UTType(_reference: UTTypeCSS) }
	@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
	public static var tarArchive: UTType { UTType(_reference: UTTypeTarArchive) }
	@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
	public static var heics: UTType { UTType(_reference: UTTypeHEICS) }
	@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
	public static var exr: UTType { UTType(_reference: UTTypeEXR) }
	@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
	public static var dng: UTType { UTType(_reference: UTTypeDNG) }
	@available(macOS 15.2, iOS 18.2, tvOS 18.2, watchOS 11.2, visionOS 2.2, *)
	public static var jpegxl: UTType { UTType(_reference: UTTypeJPEGXL) }
	@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
	public static var geoJSON: UTType { UTType(_reference: UTTypeGeoJSON) }
	@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
	public static var linkPresentationMetadata: UTType { UTType(_reference: UTTypeLinkPresentationMetadata) }
}

extension UTType {
	// QUIRK: device models use the longest declared tag prefix. A matching color on a
	// shorter prefix takes priority over an unqualified match. An unrecognized model
	// falls back to the Apple device type. Evidence: black-box macOS 26.7.3 probes
	// (tier 2). Test: tests/uti_device_model.swift.
	public init?(_deviceModelCode model: String, enclosureColor color: UTHardwareColor?) {
		let tagClass = UTTagClass(rawValue: "com.apple.device-model-code")
		let iOSDevice = UTType("com.apple.ios-device")
		let suffix = color?.modelTagSuffix
		var unqualified: UTType?
		var prefix = model.unicodeScalars[...]

		func declarations(matching tag: String) -> [UTType] {
			// Native device model matching is case sensitive. Read back the tag
			// spelling because the registry's lookup collation may fold case.
			UTType.types(tag: tag, tagClass: tagClass, conformingTo: nil).filter {
				$0.isDeclared && $0.tags[tagClass]?.contains(tag) == true
			}
		}

		while !prefix.isEmpty {
			let tag = String(prefix)
			if let suffix, let qualified = declarations(matching: tag + suffix).first {
				self = qualified
				return
			}

			// The iOS catalog also has indexed types, such as the iPhone 16 Pro's
			// -1 and -2 variants, sharing an unqualified model tag.
			if unqualified == nil || color != nil {
				let declared = declarations(matching: tag)
				if case .some(.indexed(let index)) = color, let iOSDevice,
					let variant = declared.first(where: {
						$0.identifier.hasPrefix("com.apple.") &&
						$0.identifier.hasSuffix("-\(index)") && $0.conforms(to: iOSDevice)
					}) {
					self = variant
					return
				}
				if unqualified == nil {
					unqualified = declared.first
					if suffix == nil, let unqualified {
						self = unqualified
						return
					}
				}
			}

			prefix = prefix.dropLast()
		}

		guard let device = unqualified ?? UTType("com.apple.device") else { return nil }
		self = device
	}
}

// UTHardwareColor crosses the CoreDevice and XCTHarness overlay ABI. The legacy
// unknown case preserves support for strings written by earlier Darling builds.
public enum UTHardwareColor: Sendable, Hashable, Codable {
	case rgb(UInt8, UInt8, UInt8)
	case indexed(Int32)
	case unknown

	fileprivate var modelTagSuffix: String? {
		switch self {
		case .rgb(let red, let green, let blue): "@ECOLOR=\(red),\(green),\(blue)"
		case .indexed(let index): "@ECOLOR=\(index)"
		case .unknown: nil
		}
	}

	private enum CodingKeys: String, CodingKey {
		case index
		case rgb
	}

	public func encode(to encoder: any Encoder) throws {
		switch self {
		case .rgb(let red, let green, let blue):
			var fields = encoder.container(keyedBy: CodingKeys.self)
			try fields.encode([red, green, blue], forKey: .rgb)
		case .indexed(let index):
			var fields = encoder.container(keyedBy: CodingKeys.self)
			try fields.encode(index, forKey: .index)
		case .unknown:
			var legacy = encoder.singleValueContainer()
			try legacy.encode("unknown")
		}
	}

	public init(from decoder: any Decoder) throws {
		if (try? decoder.singleValueContainer().decode(String.self)) != nil {
			self = .unknown
			return
		}

		let fields = try decoder.container(keyedBy: CodingKeys.self)
		if let rgb = try fields.decodeIfPresent([UInt8].self, forKey: .rgb) {
			guard rgb.count == 3 else {
				throw DecodingError.dataCorruptedError(forKey: .rgb, in: fields,
					debugDescription: "Expected exactly three color components.")
			}
			self = .rgb(rgb[0], rgb[1], rgb[2])
		} else {
			self = .indexed(try fields.decode(Int32.self, forKey: .index))
		}
	}
}

extension URL {
	/// Appends `partialName`, with the extension of `contentType` unless the name may stay as it is. The result is a
	/// directory URL (`hasDirectoryPath`) for a type that conforms to `.directory`, as on macOS.
	public func appendingPathComponent(_ partialName: String, conformingTo contentType: UTType) -> URL {
		// QUIRK: the result is a directory URL for a type that conforms to .directory ("Foo" with .folder, "Foo.app" with
		// .applicationBundle); observed on macOS 26.7.3 (black-box, evidence tier 2). Test: tests/uti_hardware_color.swift
		appendingPathComponent(contentType._fileName(partialName), isDirectory: contentType.conforms(to: .directory))
	}
}

public struct UTTagClass: RawRepresentable {
	public let rawValue: String

	public init(rawValue: String) {
		self.rawValue = rawValue
	}

	public typealias RawValue = String
}

extension UTTagClass {
	public static var filenameExtension: UTTagClass { UTTagClass(rawValue: UTTagClassFilenameExtension) }
	public static var mimeType: UTTagClass { UTTagClass(rawValue: UTTagClassMIMEType) }
}

extension UTTagClass: Equatable, Hashable {
	public static func == (lhs: UTTagClass, rhs: UTTagClass) -> Bool { lhs.rawValue == rhs.rawValue }
	public func hash(into hasher: inout Hasher) { hasher.combine(rawValue) }
}

extension UTTagClass: CustomStringConvertible, CustomDebugStringConvertible {
	public var description: String { rawValue }
	public var debugDescription: String { rawValue }
}

extension UTTagClass: Codable {
	public func encode(to encoder: any Encoder) throws {
		var container = encoder.singleValueContainer()
		try container.encode(rawValue)
	}

	public init(from decoder: any Decoder) throws {
		self.init(rawValue: try decoder.singleValueContainer().decode(String.self))
	}
}

extension NSItemProvider {
	/// Creates an item provider that provides the contents of a file URL.
	@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
	public convenience init(
		contentsOf fileURL: URL,
		contentType: UTType? = nil,
		openInPlace: Bool = false,
		coordinated: Bool = false,
		visibility: NSItemProviderRepresentationVisibility = .all
	) {
		self.init()
		let resolvedType: UTType
		if let contentType {
			resolvedType = contentType
		} else if let resourceType = try? fileURL.resourceValues(forKeys: [.contentTypeKey]).contentType {
			resolvedType = resourceType
		} else {
			let ext = fileURL.pathExtension
			if fileURL.hasDirectoryPath {
				if !ext.isEmpty, let dirType = UTType(filenameExtension: ext, conformingTo: .directory), dirType.isDeclared {
					resolvedType = dirType
				} else {
					resolvedType = .directory
				}
			} else if !ext.isEmpty {
				if let declared = UTType(tag: ext, tagClass: .filenameExtension, conformingTo: nil), declared.isDeclared {
					resolvedType = declared
				} else {
					resolvedType = UTType(filenameExtension: ext) ?? .data
				}
			} else {
				resolvedType = .data
			}
		}
		let name = fileURL.lastPathComponent
		if !name.isEmpty && name != "/" {
			suggestedName = name
		}
		registerFileRepresentation(
			for: resolvedType,
			visibility: visibility,
			openInPlace: openInPlace
		) { completionHandler in
			completionHandler(fileURL, coordinated, nil)
			return nil
		}
	}

	/// Registers a data-backed representation for the given content type.
	@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
	public func registerDataRepresentation(
		for contentType: UTType,
		visibility: NSItemProviderRepresentationVisibility = .all,
		loadHandler: @escaping @Sendable (@escaping (Data?, (any Error)?) -> Void) -> Progress?
	) {
		registerDataRepresentation(forTypeIdentifier: contentType.identifier, visibility: visibility) { completion in
			loadHandler { data, error in
				completion(data, error as NSError?)
			}
		}
	}

	/// Registers a file-backed representation for the given content type.
	@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
	public func registerFileRepresentation(
		for contentType: UTType,
		visibility: NSItemProviderRepresentationVisibility = .all,
		openInPlace: Bool = false,
		loadHandler: @escaping @Sendable (@escaping (URL?, Bool, (any Error)?) -> Void) -> Progress?
	) {
		let fileOptions: NSItemProviderFileOptions = openInPlace ? .openInPlace : []
		registerFileRepresentation(forTypeIdentifier: contentType.identifier, fileOptions: fileOptions, visibility: visibility) { completion in
			loadHandler { url, completed, error in
				completion(url, completed, error as NSError?)
			}
		}
	}

	/// Loads the data of the representation with the given content type.
	@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
	public func loadDataRepresentation(for contentType: UTType, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress {
		return loadDataRepresentation(forTypeIdentifier: contentType.identifier, completionHandler: completionHandler)
	}

	/// Loads a file representation for the given content type.
	@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
	public func loadFileRepresentation(
		for contentType: UTType,
		openInPlace: Bool = false,
		completionHandler: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void
	) -> Progress {
		if openInPlace {
			return loadInPlaceFileRepresentation(forTypeIdentifier: contentType.identifier, completionHandler: completionHandler)
		}
		return loadFileRepresentation(forTypeIdentifier: contentType.identifier) { url, error in
			completionHandler(url, false, error)
		}
	}
}
