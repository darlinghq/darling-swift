// Copyright (C) 2026 Lubos Dolezel
//
// DeviceSpecSupport.framework: the device specification schema types that the CoreDevice frameworks of Xcode
// import. The schema is a plain Codable model; nothing here talks to a device.
//
// Stub: the public shape (types, nesting, initialiser labels and the load function) follows the names that the
// importing frameworks bind. The meaning of the properties, the cases of the enums and the property names of the
// types that have no initialiser among the imports are not established; the values below are placeholders.

import Foundation

public enum DeviceSpecTypes {
    public enum SchemaVersion: String, Codable, Sendable {
        case v2_0_0
    }
}

public enum Components {
    public enum Schemas {
        public enum Reality: String, Codable, Sendable {
            case unknown
        }

        public struct VirtualProduct: Codable, Hashable, Sendable {
            public init() {}
        }

        public struct NVRAM: Codable, Hashable, Sendable {
            public init() {}
        }

        public struct PRKit: Codable, Hashable, Sendable {
            public init() {}
        }

        public struct Root: Codable, Hashable, Sendable {
            public init() {}
        }

        public struct DarwinupRoot: Codable, Hashable, Sendable {
            public init() {}
        }

        public struct FeatureFlag: Codable, Hashable, Sendable {
            public init() {}
        }

        public struct ProviderProperties: Codable, Hashable, Sendable {
            public init() {}
        }

        public struct OperatingSystem: Codable, Hashable, Sendable {
            public var train: String?
            public var update: String?
            public var variant: String?
            public var platform: String?
            public init(train: String? = nil, update: String? = nil, variant: String? = nil, platform: String? = nil) {
                self.train = train
                self.update = update
                self.variant = variant
                self.platform = platform
            }
        }

        public struct SetupProperties: Codable, Hashable, Sendable {
            public var osTrain: String?
            public var osVersion: String?
            public var osVariant: String?
            public var roots: [Root]?
            public var prkit: PRKit?
            public var setupCompleted: Bool?
            public init(osTrain: String? = nil, osVersion: String? = nil, osVariant: String? = nil, roots: [Root]? = nil,
                        prkit: PRKit? = nil, setupCompleted: Bool? = nil) {
                self.osTrain = osTrain
                self.osVersion = osVersion
                self.osVariant = osVariant
                self.roots = roots
                self.prkit = prkit
                self.setupCompleted = setupCompleted
            }
        }

        public struct IdentityProperties: Codable, Hashable, Sendable {
            public enum realityPayload: String, Codable, Sendable {
                case unknown
            }
            public var deviceName: String?
            public var hardwareModels: [String]?
            public var marketingName: String?
            public var platform: String?
            public var productType: String?
            public var reality: realityPayload?
            public var ecid: String?
            public var udid: String?
            public init(deviceName: String? = nil, hardwareModels: [String]? = nil, marketingName: String? = nil,
                        platform: String? = nil, productType: String? = nil, reality: realityPayload? = nil,
                        ecid: String? = nil, udid: String? = nil) {
                self.deviceName = deviceName
                self.hardwareModels = hardwareModels
                self.marketingName = marketingName
                self.platform = platform
                self.productType = productType
                self.reality = reality
                self.ecid = ecid
                self.udid = udid
            }
        }

        public struct SoftwareProperties: Codable, Hashable, Sendable {
            public var darwinupRoots: [DarwinupRoot]?
            public var featureFlags: [FeatureFlag]?
            public var nvram: NVRAM?
            public var operatingSystem: OperatingSystem?
            public init(darwinupRoots: [DarwinupRoot]? = nil, featureFlags: [FeatureFlag]? = nil, nvram: NVRAM? = nil,
                        operatingSystem: OperatingSystem? = nil) {
                self.darwinupRoots = darwinupRoots
                self.featureFlags = featureFlags
                self.nvram = nvram
                self.operatingSystem = operatingSystem
            }
        }

        public struct AttributeProperties: Codable, Hashable, Sendable {
            public var hardwareModel: String?
            public var marketingName: String?
            public var productType: String?
            public var reality: Reality?
            public var virtualProduct: VirtualProduct?
            public init(hardwareModel: String? = nil, marketingName: String? = nil, productType: String? = nil,
                        reality: Reality? = nil, virtualProduct: VirtualProduct? = nil) {
                self.hardwareModel = hardwareModel
                self.marketingName = marketingName
                self.productType = productType
                self.reality = reality
                self.virtualProduct = virtualProduct
            }
        }

        public struct IdentifierProperties: Codable, Hashable, Sendable {
            public var deviceName: String?
            public var ecid: String?
            public var udid: String?
            public init(deviceName: String? = nil, ecid: String? = nil, udid: String? = nil) {
                self.deviceName = deviceName
                self.ecid = ecid
                self.udid = udid
            }
        }

        public struct DeviceSpec: Codable, Hashable, Sendable {
            public var version: DeviceSpecTypes.SchemaVersion
            public var identity: IdentityProperties?
            public var setup: SetupProperties?
            public var attributes: AttributeProperties?
            public var identifiers: IdentifierProperties?
            public var providers: ProviderProperties?
            public var software: SoftwareProperties?

            public init(version: DeviceSpecTypes.SchemaVersion, identity: IdentityProperties? = nil, setup: SetupProperties? = nil,
                        attributes: AttributeProperties? = nil, identifiers: IdentifierProperties? = nil,
                        providers: ProviderProperties? = nil, software: SoftwareProperties? = nil) {
                self.version = version
                self.identity = identity
                self.setup = setup
                self.attributes = attributes
                self.identifiers = identifiers
                self.providers = providers
                self.software = software
            }

            /// Reads a specification from a JSON file.
            public static func load(from url: URL) throws -> DeviceSpec {
                return try JSONDecoder().decode(DeviceSpec.self, from: Data(contentsOf: url))
            }
        }
    }
}
