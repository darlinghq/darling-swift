// ModelCatalog.framework (private), written for Darling. Xcode's IDELanguageModelKit links it weakly and still uses
// AssetBackedResource, so the types must be real. It is written from the names Xcode imports and the SDK's .tbd;
// everything beyond names and types is a guess. Darling has no model catalog: lookups find nothing.

import Dispatch

public enum CatalogErrors {
    public enum AssetErrors: Error {
        case failedToFindAsset(String)
    }
}

public enum CatalogResourceResult {
    case success(String)
}

public struct AssetVersion {
    public let number: String
}

public protocol CatalogAssetProtocol: CustomStringConvertible {
    var version: AssetVersion { get }
    var reportedDownloadSize: Int64 { get }
}

public protocol CatalogResource: Hashable, Identifiable {
    var id: String { get }
}

public protocol ResourceBundle: Hashable, Identifiable {
    var resources: [any CatalogResource] { get }
}

public enum AssetSubscriptionStatusPendingReason {
    case outOfSpace
    case downloading
    case notDownloading
    case stalled
}

public enum AssetSubscriptionStatus {
    case networkError
    case nonNetworkError
    case pending(AssetSubscriptionStatusPendingReason)
    case unknown
    case complete
    case unmanaged
}

public struct AssetSubscription {
    public func status() -> AssetSubscriptionStatus { .unknown }
}

public protocol AssetBackedResource: CatalogResource {
    associatedtype CatalogAssetType: CatalogAssetProtocol
    var subscription: AssetSubscription { get }
    func fetchAsset() throws -> CatalogAssetType
}

public protocol AssetBackedLLMModel: AssetBackedResource {}
public protocol AssetBackedTokenInputDenyList: AssetBackedResource {}
public protocol AssetBackedTokenOutputDenyList: AssetBackedResource {}

// No asset ever exists, so this type has no values.
private enum AbsentAsset: CatalogAssetProtocol {
    var version: AssetVersion { switch self {} }
    var reportedDownloadSize: Int64 { switch self {} }
    var description: String { switch self {} }
}

// For the results that cannot be nil: a resource whose asset is never there.
private struct AbsentResource: AssetBackedLLMModel, AssetBackedTokenInputDenyList, AssetBackedTokenOutputDenyList {
    let id: String
    var subscription: AssetSubscription { AssetSubscription() }
    func fetchAsset() throws -> AbsentAsset { throw CatalogErrors.AssetErrors.failedToFindAsset(id) }
}

public struct AssetBackedLLMBundle {
    public var baseModel: any AssetBackedLLMModel { AbsentResource(id: "baseModel") }
}

public struct RequestDownloadProgressInformation {
    public let resourceIDs: [String]
    public let totalBytes: Int
    public let bytesCompleted: Int
    public let progress: Double
    public let status: AssetSubscriptionStatus
}

// Apple has a case for each key, but their raw values are not known. Any value is taken, since a caller may unwrap the
// result; the request then throws.
public enum RequestResourcesKey: RawRepresentable {
    case unknown(String)
    public init?(rawValue: String) { self = .unknown(rawValue) }
    public var rawValue: String { switch self { case .unknown(let value): return value } }
}

public class CatalogClient {
    public init() {}

    public func resource(for identifier: String) throws -> (any CatalogResource)? { nil }
    public func resourceBundle(for identifier: String) throws -> (any ResourceBundle)? { nil }

    public func requestResources(for key: RequestResourcesKey) throws {
        throw CatalogErrors.AssetErrors.failedToFindAsset(key.rawValue)
    }

    public func releaseResources(for key: RequestResourcesKey) throws {
        throw CatalogErrors.AssetErrors.failedToFindAsset(key.rawValue)
    }
}

public enum Catalog {
    public static func requestResource(identifier: String) throws -> CatalogResourceResult {
        throw CatalogErrors.AssetErrors.failedToFindAsset(identifier)
    }

    public static func releaseResource(identifier: String) throws -> CatalogResourceResult {
        throw CatalogErrors.AssetErrors.failedToFindAsset(identifier)
    }

    public static func requestDownload(for resources: [any AssetBackedResource], on queue: DispatchQueue?)
        throws -> AsyncStream<RequestDownloadProgressInformation> {
        throw CatalogErrors.AssetErrors.failedToFindAsset(resources.first?.id ?? "")
    }

    public static func monitorUpdates(for resources: [any AssetBackedResource], on queue: DispatchQueue?)
        throws -> AsyncStream<[any AssetBackedResource]> {
        AsyncStream { $0.finish() }
    }

    public enum Resource {
        public enum TokenInputDenyList {
            public static func CodeIntelligenceBaseInputDenyList() -> any AssetBackedTokenInputDenyList {
                AbsentResource(id: "CodeIntelligenceBaseInputDenyList")
            }
        }

        public enum TokenOutputDenyList {
            public static func CodeIntelligenceBaseOutputDenyList() -> any AssetBackedTokenOutputDenyList {
                AbsentResource(id: "CodeIntelligenceBaseOutputDenyList")
            }
        }
    }
}
