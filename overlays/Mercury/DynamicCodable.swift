// Copyright (C) 2026 Lubos Dolezel

public protocol DynamicCodable: Codable {
    associatedtype Wrapped

    var wrappedValue: Wrapped { get }
    init(wrappedValue: Wrapped)
    static var supportedTypes: [any Codable.Type] { get }
    static func defaultEncodingValue(forUnencodableValue value: Wrapped) -> Wrapped?
    static var defaultEncodingValue: Wrapped? { get }
}

public enum DynamicCodableError: Error {
    case typeMismatch(value: Any, type: Any.Type)
    case unsupportedType(name: String)
}

private enum DynamicCodingKey: String, CodingKey {
    case mangledTypeName
    case value
}

extension DynamicCodable {
    public static var defaultEncodingValue: Wrapped? { nil }

    public static func defaultEncodingValue(forUnencodableValue value: Wrapped) -> Wrapped? {
        defaultEncodingValue
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DynamicCodingKey.self)
        let name = try container.decode(String.self, forKey: .mangledTypeName)
        guard let type = Self.supportedTypes.first(where: { String(reflecting: $0) == name }) else {
            throw DynamicCodableError.unsupportedType(name: name)
        }
        let decoded = try container.decode(type, forKey: .value)
        guard let value = decoded as? Wrapped else {
            throw DynamicCodableError.typeMismatch(value: decoded, type: Wrapped.self)
        }
        self.init(wrappedValue: value)
    }

    public func encode(to encoder: Encoder) throws {
        let value: any Encodable
        if let supported = Self.supportedValue(wrappedValue) {
            value = supported
        } else if let fallback = Self.defaultEncodingValue(forUnencodableValue: wrappedValue),
                  let supported = Self.supportedValue(fallback) {
            value = supported
        } else {
            throw DynamicCodableError.unsupportedType(name: String(reflecting: Swift.type(of: wrappedValue as Any)))
        }

        var container = encoder.container(keyedBy: DynamicCodingKey.self)
        try container.encode(String(reflecting: Swift.type(of: value as Any)), forKey: .mangledTypeName)
        try container.encode(value, forKey: .value)
    }

    private static func supportedValue(_ value: Wrapped) -> (any Encodable)? {
        let type = Swift.type(of: value as Any)
        guard supportedTypes.contains(where: { $0 == type }) else { return nil }
        return value as? any Encodable
    }
}
