// Copyright (C) 2026 Lubos Dolezel

import CoreFoundation
import Foundation

public struct NSErrorContainer: RawRepresentable, Codable {
    public var rawValue: NSError

    public init(rawValue: NSError) {
        self.rawValue = rawValue
    }

    private enum CodingKeys: String, CodingKey {
        case code
        case domain
        case userInfo
        case userInfoWithNSSecureCoding
    }

    public init(from decoder: Decoder) throws {
        let fields = try Self.decodeFields(from: decoder)
        rawValue = NSError(domain: fields.domain, code: fields.code, userInfo: fields.userInfo)
    }

    fileprivate static func decodeFields(from decoder: Decoder) throws -> (domain: String, code: Int, userInfo: [String: Any]) {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let domain = try container.decode(String.self, forKey: .domain)
        let code = try container.decode(Int.self, forKey: .code)
        let allowedClasses: [AnyClass] = [
            NSDictionary.self, NSArray.self, NSString.self, NSNumber.self, NSData.self, NSDate.self,
            NSError.self, NSURL.self, NSUUID.self, NSNull.self,
        ]
        let decodedInfo: [String: Any]
        if let archive = try? container.decode(Data.self, forKey: .userInfoWithNSSecureCoding),
           let unarchived = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: allowedClasses, from: archive),
           let dictionary = unarchived as? [String: Any] {
            decodedInfo = dictionary
        } else {
            let properties = (try? container.decode([String: ErrorProperty].self, forKey: .userInfo)) ?? [:]
            decodedInfo = properties.mapValues { $0.value }
        }
        return (domain, code, decodedInfo)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        #if DARLING_MERCURY
        let code = rawValue._code
        let domain = rawValue._domain
        let pairs = (rawValue._userInfo as? [AnyHashable: Any] ?? [:]).compactMap { key, value in
            (key as? String).map { ($0, value) }
        }
        let info = Dictionary(uniqueKeysWithValues: pairs)
        #else
        let code = rawValue.code
        let domain = rawValue.domain
        let info = rawValue.userInfo
        #endif
        try container.encode(code, forKey: .code)
        try container.encode(domain, forKey: .domain)
        guard !info.isEmpty else { return }
        try container.encode(info.mapValues(ErrorProperty.init), forKey: .userInfo)
        if let archive = try? NSKeyedArchiver.archivedData(withRootObject: info, requiringSecureCoding: true) {
            try container.encode(archive, forKey: .userInfoWithNSSecureCoding)
        }
    }
}

public extension NSError {
    convenience init(from decoder: Decoder) throws {
        let fields = try NSErrorContainer.decodeFields(from: decoder)
        #if DARLING_MERCURY
        self.init(domain: fields.domain, code: fields.code, userInfo: fields.userInfo)!
        #else
        self.init(domain: fields.domain, code: fields.code, userInfo: fields.userInfo)
        #endif
    }

    func encode(to encoder: Encoder) throws {
        try NSErrorContainer(rawValue: self).encode(to: encoder)
    }
}

private enum ErrorProperty: Codable {
    case bool(Bool)
    case string(String)
    case signed(Int64)
    case unsigned(UInt64)
    case double(Double)
    case null
    case error(NSErrorContainer)
    case array([ErrorProperty])
    case dictionary([String: ErrorProperty])

    init(_ object: Any) {
        switch object {
        case let object as NSNumber:
            if CFGetTypeID(object) == CFBooleanGetTypeID() {
                self = .bool(object.boolValue)
            } else {
                #if DARLING_MERCURY
                let unsigned = object.unsignedLongLongValue
                let signed = object.longLongValue
                #else
                let unsigned = object.uint64Value
                let signed = object.int64Value
                #endif
                switch UnicodeScalar(UInt8(bitPattern: object.objCType.pointee)) {
                case "f", "d": self = .double(object.doubleValue)
                case "C", "S", "I", "L", "Q": self = .unsigned(unsigned)
                default:
                    let integer = signed
                    self = integer < 0 ? .signed(integer) : .unsigned(UInt64(integer))
                }
            }
        case let object as String: self = .string(object)
        case let object as NSError: self = .error(NSErrorContainer(rawValue: object))
        case let object as [Any]: self = .array(object.map(ErrorProperty.init))
        case let object as [String: Any]: self = .dictionary(object.mapValues(ErrorProperty.init))
        case is NSNull: self = .null
        case let object as Data: self = .string(object.description)
        default: self = .string(String(describing: object))
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(UInt64.self) {
            self = .unsigned(value)
        } else if let value = try? container.decode(Int64.self) {
            self = .signed(value)
        } else if let value = try? container.decode(Double.self) {
            self = .double(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([ErrorProperty].self) {
            self = .array(value)
        } else {
            let key = decoder.codingPath.last?.stringValue
            if key == NSUnderlyingErrorKey, let nested = try? container.decode(NSErrorContainer.self) {
                self = .error(nested)
            } else {
                self = .dictionary(try container.decode([String: ErrorProperty].self))
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .bool(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .signed(let value): try container.encode(value)
        case .unsigned(let value): try container.encode(value)
        case .double(let value): try container.encode(value)
        case .null: try container.encodeNil()
        case .error(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .dictionary(let value): try container.encode(value)
        }
    }

    var value: Any {
        switch self {
        case .bool(let value): value
        case .string(let value): value
        case .signed(let value): value
        case .unsigned(let value): value
        case .double(let value): value
        case .null: NSNull()
        case .error(let value): value.rawValue
        case .array(let value): value.map { $0.value }
        case .dictionary(let value): value.mapValues { $0.value }
        }
    }
}

extension KeyedEncodingContainerProtocol {
    public mutating func encode(_ value: NSError, forKey key: Key) throws {
        try encode(NSErrorContainer(rawValue: value), forKey: key)
    }
}

extension KeyedDecodingContainerProtocol {
    public func decode(_ type: NSError.Type, forKey key: Key) throws -> NSError {
        try decode(NSErrorContainer.self, forKey: key).rawValue
    }
}
