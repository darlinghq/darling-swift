// Copyright (C) 2026 Lubos Dolezel
//
// Darling: URL, URLComponents, URLRequest, URLError, URLResourceValues, NSURLCache and NSURLSession members that
// macOS 26's Foundation.swiftinterface declares and the Swift 5.4 overlay lacks, written over Darling's NSURL classes.
// Not part of swift-foundation. See DARLING-CHANGES.md.

import Foundation

// MARK: - Well-known directories

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension URL {
    private static func _directory(_ directory: FileManager.SearchPathDirectory) -> URL {
        // The user domain always has these directories; an empty answer is a broken FileManager.
        let urls = FileManager.default.urls(for: directory, in: .userDomainMask)
        guard let url = urls?.first else { fatalError("FileManager has no user domain URL for \(directory)") }
        return url
    }

    public static var applicationSupportDirectory: URL { _directory(.applicationSupportDirectory) }
    public static var cachesDirectory: URL { _directory(.cachesDirectory) }
    public static var desktopDirectory: URL { _directory(.desktopDirectory) }
    public static var documentsDirectory: URL { _directory(.documentDirectory) }
    public static var downloadsDirectory: URL { _directory(.downloadsDirectory) }
    public static var libraryDirectory: URL { _directory(.libraryDirectory) }

    /// The process's current directory.
    public static func currentDirectory() -> URL {
        URL(filePath: FileManager.default.currentDirectoryPath() ?? "/", directoryHint: .isDirectory)
    }

    /// Appends path components.
    public mutating func append<S: StringProtocol>(components: S..., directoryHint: DirectoryHint = .inferFromPath) {
        for (index, component) in components.enumerated() {
            let hint: DirectoryHint = index == components.count - 1 ? directoryHint : .isDirectory
            self = appending(path: component, directoryHint: hint)
        }
    }

    /// Appends query items to any existing ones.
    public mutating func append(queryItems: [URLQueryItem]) {
        self = appending(queryItems: queryItems)
    }
}

extension URL {
    /// The URL of a standard directory, optionally created.
    public init(for directory: FileManager.SearchPathDirectory, in domain: FileManager.SearchPathDomainMask,
                appropriateFor url: URL? = nil, create shouldCreate: Bool = false) throws {
        self = try FileManager.default.url(for: directory, in: domain, appropriateFor: url, create: shouldCreate)
    }

    /// Resolves a Finder alias file to the item it points at.
    public init(resolvingAliasFileAt url: __shared URL, options: URL.BookmarkResolutionOptions = []) throws {
        // Darling has no alias files, so every URL is a non-alias and is returned unchanged (as Apple does for one).
        self = url
    }
}

// MARK: - Cached and promised resource values

extension URL {
    /// Discards every resource value cached by this URL.
    public mutating func removeAllCachedResourceValues() {
        (self as NSURL).removeAllCachedResourceValues()
    }

    /// Sets a resource value that lives as long as this URL object and is never written to the file system.
    public mutating func setTemporaryResourceValue(_ value: Any, forKey key: URLResourceKey) {
        (self as NSURL).setTemporaryResourceValue(value, forKey: key)
    }

    /// Whether the item that a file provider promised can be reached.
    public func checkPromisedItemIsReachable() throws -> Bool {
        try (self as NSURL).checkPromisedItemIsReachable()
        return true
    }

    /// Resource values of a promised item that the file provider has not yet downloaded.
    public func promisedItemResourceValues(forKeys keys: Set<URLResourceKey>) throws -> URLResourceValues {
        let values = try (self as NSURL).promisedItemResourceValues(forKeys: Array(keys))
        var typed: [URLResourceKey: Any] = [:]
        for (key, value) in values { if let key = key as? URLResourceKey { typed[key] = value } }
        return URLResourceValues(keys: keys, values: typed)
    }
}

extension URLResourceValues {
    private func _number(_ name: String) -> NSNumber? { _values[URLResourceKey(rawValue: name)] as? NSNumber }

    public var documentIdentifier: Int? { _number("NSURLDocumentIdentifierKey")?.integerValue }
    public var fileContentIdentifier: Int64? { _number("NSURLFileContentIdentifierKey")?.longLongValue }
    public var fileIdentifier: UInt64? { _number("NSURLFileIdentifierKey")?.unsignedLongLongValue }
    public var generationIdentifier: (NSCopying & NSSecureCoding & NSObjectProtocol)? {
        _values[URLResourceKey(rawValue: "NSURLGenerationIdentifierKey")] as? (NSCopying & NSSecureCoding & NSObjectProtocol)
    }
    public var isApplication: Bool? { _number("NSURLIsApplicationKey")?.boolValue }
    public var isPurgeable: Bool? { _number("NSURLIsPurgeableKey")?.boolValue }
    public var ubiquitousItemDownloadingStatus: URLUbiquitousItemDownloadingStatus? {
        _values[URLResourceKey(rawValue: "NSURLUbiquitousItemDownloadingStatusKey")] as? URLUbiquitousItemDownloadingStatus
    }
    public var volumeAvailableCapacityForOpportunisticUsage: Int64? {
        _number("NSURLVolumeAvailableCapacityForOpportunisticUsageKey")?.longLongValue
    }
}

// MARK: - URLComponents

extension URLComponents {
    /// Initializes from a URL string, percent-encoding the characters a URL cannot contain when
    /// `encodingInvalidCharacters` is true, and returning nil for an invalid string otherwise.
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public init?(string: __shared String, encodingInvalidCharacters: Bool) {
        if encodingInvalidCharacters {
            var allowed = CharacterSet()
            for set in [CharacterSet.urlHostAllowed, .urlPathAllowed, .urlQueryAllowed, .urlFragmentAllowed, .urlUserAllowed, .urlPasswordAllowed] {
                allowed.formUnion(set)
            }
            allowed.insert(charactersIn: ":/?#[]@%")
            self.init(string: string.addingPercentEncoding(withAllowedCharacters: allowed) ?? string)
        } else {
            self.init(string: string)
        }
    }

    /// The host in its encoded form. Darling has no IDNA encoder, so non-ASCII hosts are percent-encoded, not
    /// punycode-encoded (inference: macOS returns punycode).
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public var encodedHost: String? {
        get { percentEncodedHost }
        // Inference: without an IDNA encoder the value is stored as given, as percentEncodedHost.
        set { percentEncodedHost = newValue }
    }
}

extension URLComponents: _ObjectiveCBridgeable {
    public typealias _ObjectType = NSURLComponents

    public func _bridgeToObjectiveC() -> NSURLComponents {
        let components = NSURLComponents()!
        components.scheme = scheme
        components.percentEncodedUser = percentEncodedUser
        components.percentEncodedPassword = percentEncodedPassword
        components.percentEncodedHost = percentEncodedHost
        components.port = port.map { NSNumber(value: $0) }
        components.percentEncodedPath = percentEncodedPath
        components.percentEncodedQuery = percentEncodedQuery
        components.percentEncodedFragment = percentEncodedFragment
        return components
    }

    public static func _forceBridgeFromObjectiveC(_ source: NSURLComponents, result: inout URLComponents?) {
        result = _unconditionallyBridgeFromObjectiveC(source)
    }

    public static func _conditionallyBridgeFromObjectiveC(_ source: NSURLComponents, result: inout URLComponents?) -> Bool {
        result = _unconditionallyBridgeFromObjectiveC(source)
        return true
    }

    public static func _unconditionallyBridgeFromObjectiveC(_ source: NSURLComponents?) -> URLComponents {
        var components = URLComponents()
        guard let source else { return components }
        components.scheme = source.scheme
        components.percentEncodedUser = source.percentEncodedUser
        components.percentEncodedPassword = source.percentEncodedPassword
        components.percentEncodedHost = source.percentEncodedHost
        components.port = source.port?.integerValue
        components.percentEncodedPath = source.percentEncodedPath ?? ""
        components.percentEncodedQuery = source.percentEncodedQuery
        components.percentEncodedFragment = source.percentEncodedFragment
        return components
    }
}

// MARK: - URLRequest, URLError, NSURLCache, metrics

extension URLRequest {
    /// Whether the request may use HTTP/3 without first learning that the server supports it. Darling's networking
    /// stack has no HTTP/3, so the value is kept and has no effect.
    @available(macOS 11.3, iOS 14.5, tvOS 14.5, watchOS 7.4, *)
    public var assumesHTTP3Capable: Bool {
        get { _assumesHTTP3(_handle._uncopiedReference()) }
        set { _applyMutation { _setAssumesHTTP3($0, newValue) } }
    }
}

private nonisolated(unsafe) var _assumesHTTP3Key: UInt8 = 0
private func _assumesHTTP3(_ request: NSURLRequest) -> Bool {
    (objc_getAssociatedObject(request, &_assumesHTTP3Key) as? NSNumber)?.boolValue ?? false
}
private func _setAssumesHTTP3(_ request: NSURLRequest, _ value: Bool) {
    objc_setAssociatedObject(request, &_assumesHTTP3Key, NSNumber(value: value), .OBJC_ASSOCIATION_RETAIN)
}
/// Associated objects are not copied by `copy`/`mutableCopy`, so URLRequest's own copies carry the value across.
internal func _carryAssumesHTTP3(from source: NSURLRequest, to destination: NSURLRequest) {
    if _assumesHTTP3(source) { _setAssumesHTTP3(destination, true) }
}

extension URLError {
    /// Resume data of a failed upload task.
    @available(macOS 11.3, iOS 14.5, watchOS 7.4, tvOS 14.5, *)
    public var uploadTaskResumeData: Data? {
        ((self as NSError).userInfo() ?? [:])["NSURLSessionUploadTaskResumeData" as NSString] as? Data
    }
}

extension NSURLCache {
    /// A cache backed by a directory; nil uses the default location.
    @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
    public convenience init(memoryCapacity: Int, diskCapacity: Int, directory: URL? = nil) {
        self.init(memoryCapacity: memoryCapacity, diskCapacity: diskCapacity, directoryURL: directory)
    }
}

extension FileManager {
    public typealias SearchPathDirectory = NSSearchPathDirectory
    public typealias SearchPathDomainMask = NSSearchPathDomainMask
}
