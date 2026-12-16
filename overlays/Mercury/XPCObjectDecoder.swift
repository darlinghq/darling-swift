// Copyright (C) 2026 Lubos Dolezel

import Foundation
import XPC
#if DARLING_MERCURY
@_implementationOnly import _SwiftXPCOverlayShims
#endif

open class XPCObjectDecoder {
    private let underlyingConnection: XPCConnection?

    public init() {
        underlyingConnection = nil
    }

    public init(underlyingConnection: xpc_object_t) {
        self.underlyingConnection = SystemXPCPeerConnection(borrowing: underlyingConnection)
    }

    public init(underlyingConnection: XPCConnection) {
        self.underlyingConnection = underlyingConnection
    }

    public final func decode<T: Decodable>(_ type: T.Type, from object: xpc_object_t) throws -> T {
        try decode(type, from: object, peer: underlyingConnection as? any XPCPeerConnection)
    }

    public final func decode<T: Decodable>(_ type: T.Type, from dictionary: XPCDictionary) throws -> T {
        try decode(type, from: dictionary.object)
    }

    final func decode<T: Decodable>(
        _ type: T.Type, from object: xpc_object_t, peer: (any XPCPeerConnection)?
    ) throws -> T {
        try ObjectDecoder(object: object, codingPath: [], peer: peer).decode(type)
    }
}

enum ObjectType {
    #if DARLING_MERCURY
    static let dictionary = _swift_xpc_type_DICTIONARY()
    static let array = _swift_xpc_type_ARRAY()
    static let null = _swift_xpc_type_NULL()
    static let bool = _swift_xpc_type_BOOL()
    static let string = _swift_xpc_type_STRING()
    static let int64 = _swift_xpc_type_INT64()
    static let uint64 = _swift_xpc_type_UINT64()
    static let double = _swift_xpc_type_DOUBLE()
    static let data = _swift_xpc_type_DATA()
    static let date = _swift_xpc_type_DATE()
    static let uuid = _swift_xpc_type_UUID()
    static let fileDescriptor = _swift_xpc_type_FD()
    #else
    static let dictionary = XPC_TYPE_DICTIONARY
    static let array = XPC_TYPE_ARRAY
    static let null = XPC_TYPE_NULL
    static let bool = XPC_TYPE_BOOL
    static let string = XPC_TYPE_STRING
    static let int64 = XPC_TYPE_INT64
    static let uint64 = XPC_TYPE_UINT64
    static let double = XPC_TYPE_DOUBLE
    static let data = XPC_TYPE_DATA
    static let date = XPC_TYPE_DATE
    static let uuid = XPC_TYPE_UUID
    static let fileDescriptor = XPC_TYPE_FD
    #endif
}

struct ObjectDecoder: Decoder, SingleValueDecodingContainer {
    let object: xpc_object_t
    let codingPath: [CodingKey]
    let peer: (any XPCPeerConnection)?
    var userInfo: [CodingUserInfoKey: Any] { [:] }

    func container<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key> {
        guard xpc_get_type(object) == ObjectType.dictionary else {
            throw DecodingError.typeMismatch(type, .init(codingPath: codingPath, debugDescription: "dictionary required here"))
        }
        return KeyedDecodingContainer(KeyedObjectDecoder<Key>(decoder: self))
    }

    func unkeyedContainer() throws -> UnkeyedDecodingContainer {
        guard xpc_get_type(object) == ObjectType.array else {
            throw DecodingError.typeMismatch([xpc_object_t].self, .init(codingPath: codingPath, debugDescription: "array required here"))
        }
        return UnkeyedObjectDecoder(decoder: self)
    }

    func singleValueContainer() -> SingleValueDecodingContainer { self }

    func decodeNil() -> Bool { xpc_get_type(object) == ObjectType.null }

    func decode<T: Decodable>(_ type: T.Type) throws -> T {
        let value: Any
        switch type {
        case is Bool.Type:
            try require(ObjectType.bool, for: type)
            value = xpc_bool_get_value(object)
        case is String.Type:
            try require(ObjectType.string, for: type)
            guard let string = xpc_string_get_string_ptr(object) else { throw corrupt("XPC string has no storage.") }
            value = String(cString: string)
        case let signed as any SignedInteger.Type:
            try require(ObjectType.int64, for: type)
            guard let integer = signed.init(exactly: xpc_int64_get_value(object)) else {
                throw corrupt("value doesn't fit in \(type)")
            }
            value = integer
        case let unsigned as any UnsignedInteger.Type:
            try require(ObjectType.uint64, for: type)
            guard let integer = unsigned.init(exactly: xpc_uint64_get_value(object)) else {
                throw corrupt("value doesn't fit in \(type)")
            }
            value = integer
        case is Double.Type:
            try require(ObjectType.double, for: type)
            value = xpc_double_get_value(object)
        case is Float.Type:
            try require(ObjectType.double, for: type)
            value = Float(xpc_double_get_value(object))
        case is Data.Type:
            try require(ObjectType.data, for: type)
            let count = xpc_data_get_length(object)
            if count == 0 {
                value = Data()
            } else {
                guard let bytes = xpc_data_get_bytes_ptr(object) else { throw corrupt("XPC data has no storage.") }
                value = Data(bytes: bytes, count: count)
            }
        case is Date.Type:
            try require(ObjectType.date, for: type)
            value = Date(timeIntervalSince1970: Double(xpc_date_get_value(object)) / 1_000_000_000)
        case is UUID.Type:
            try require(ObjectType.uuid, for: type)
            guard let bytes = xpc_uuid_get_bytes(object) else { throw corrupt("XPC UUID has no storage.") }
            let uuid = UnsafeRawPointer(bytes).loadUnaligned(as: uuid_t.self)
            value = UUID(uuid: uuid)
        default:
            return try T(from: self)
        }
        guard let decoded = value as? T else { throw corrupt("XPC value could not be represented as \(type)") }
        return decoded
    }

    func appending(_ key: CodingKey, object: xpc_object_t) -> Self {
        Self(object: object, codingPath: codingPath + [key], peer: peer)
    }

    private func require(_ xpcType: xpc_type_t?, for type: Any.Type) throws {
        guard xpc_get_type(object) == xpcType else {
            throw DecodingError.typeMismatch(type, .init(codingPath: codingPath, debugDescription:
                "Expected to decode \(type) but found a \(Swift.type(of: object)) instead."))
        }
    }

    private func corrupt(_ description: String) -> DecodingError {
        .dataCorrupted(.init(codingPath: codingPath, debugDescription: description))
    }
}

private struct KeyedObjectDecoder<Key: CodingKey>: KeyedDecodingContainerProtocol {
    let decoder: ObjectDecoder
    var codingPath: [CodingKey] { decoder.codingPath }

    var allKeys: [Key] {
        var result: [Key] = []
        xpc_dictionary_apply(decoder.object) { key, _ in
            let name: UnsafePointer<CChar>? = key
            if let name, let key = Key(stringValue: String(cString: name)) {
                result.append(key)
            }
            return true
        }
        return result
    }

    func contains(_ key: Key) -> Bool {
        xpc_dictionary_get_value(decoder.object, key.stringValue) != nil
    }

    func decodeNil(forKey key: Key) throws -> Bool {
        try child(for: key).decodeNil()
    }

    func decode<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T {
        try child(for: key).decode(type)
    }

    func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type, forKey key: Key) throws -> KeyedDecodingContainer<NestedKey> {
        try child(for: key).container(keyedBy: type)
    }

    func nestedUnkeyedContainer(forKey key: Key) throws -> UnkeyedDecodingContainer {
        try child(for: key).unkeyedContainer()
    }

    func superDecoder() throws -> Decoder {
        try child(for: ObjectCodingKey.superclass)
    }

    func superDecoder(forKey key: Key) throws -> Decoder {
        try child(for: key)
    }

    private func child(for key: CodingKey) throws -> ObjectDecoder {
        guard let object = xpc_dictionary_get_value(decoder.object, key.stringValue) else {
            throw DecodingError.keyNotFound(key, .init(codingPath: codingPath, debugDescription: "Expected to find key \(key.stringValue)."))
        }
        return decoder.appending(key, object: object)
    }
}

private struct UnkeyedObjectDecoder: UnkeyedDecodingContainer {
    let decoder: ObjectDecoder
    var codingPath: [CodingKey] { decoder.codingPath }
    var count: Int? { xpc_array_get_count(decoder.object) }
    var currentIndex = 0
    var isAtEnd: Bool { currentIndex >= xpc_array_get_count(decoder.object) }

    mutating func decodeNil() throws -> Bool {
        guard try child().decodeNil() else { return false }
        currentIndex += 1
        return true
    }

    mutating func decode<T: Decodable>(_ type: T.Type) throws -> T {
        let value = try child().decode(type)
        currentIndex += 1
        return value
    }

    mutating func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type) throws -> KeyedDecodingContainer<NestedKey> {
        let container = try child().container(keyedBy: type)
        currentIndex += 1
        return container
    }

    mutating func nestedUnkeyedContainer() throws -> UnkeyedDecodingContainer {
        let container = try child().unkeyedContainer()
        currentIndex += 1
        return container
    }

    mutating func superDecoder() throws -> Decoder {
        let child = try child()
        currentIndex += 1
        return child
    }

    private func child() throws -> ObjectDecoder {
        let key = ObjectCodingKey(intValue: currentIndex)
        let context = DecodingError.Context(codingPath: codingPath + [key], debugDescription: "Unkeyed XPC container is at its end.")
        guard !isAtEnd else { throw DecodingError.valueNotFound(xpc_object_t.self, context) }
        let element: xpc_object_t? = xpc_array_get_value(decoder.object, currentIndex)
        guard let object = element else { throw DecodingError.valueNotFound(xpc_object_t.self, context) }
        return decoder.appending(key, object: object)
    }
}
