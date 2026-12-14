// Copyright (C) 2026 Lubos Dolezel

import Foundation
import XPC

open class XPCObjectEncoder {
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

    public final func encode<T: Encodable>(_ value: T) throws -> xpc_object_t {
        try encode(value, connection: underlyingConnection)
    }

    final func encode<T: Encodable>(_ value: T, connection: XPCConnection?) throws -> xpc_object_t {
        let storage = EncodingStorage()
        try ObjectEncoder(storage: storage, codingPath: [], connection: connection).encode(value)
        return storage.object()
    }
}

final class EncodingStorage {
    private enum Contents {
        case empty
        case value(xpc_object_t)
        case dictionary([String: EncodingStorage])
        case array([EncodingStorage])
    }

    private var contents = Contents.empty

    func selectDictionary() {
        if case .empty = contents { contents = .dictionary([:]) }
        guard case .dictionary = contents else {
            preconditionFailure("An XPC encoder can use only one container at a coding path")
        }
    }

    func selectArray() {
        if case .empty = contents { contents = .array([]) }
        guard case .array = contents else {
            preconditionFailure("An XPC encoder can use only one container at a coding path")
        }
    }

    func setValue(_ value: xpc_object_t) {
        guard case .empty = contents else {
            preconditionFailure("An XPC encoder can encode only one value at a coding path")
        }
        contents = .value(value)
    }

    func setEntry(_ value: EncodingStorage, for key: String) {
        guard case .dictionary(var entries) = contents else {
            preconditionFailure("A keyed XPC encoder requires a dictionary")
        }
        contents = .empty
        entries[key] = value
        contents = .dictionary(entries)
    }

    func entry(for key: String) -> EncodingStorage {
        guard case .dictionary(let entries) = contents else {
            preconditionFailure("A keyed XPC encoder requires a dictionary")
        }
        if let value = entries[key] { return value }
        let value = EncodingStorage()
        setEntry(value, for: key)
        return value
    }

    var count: Int {
        guard case .array(let entries) = contents else {
            preconditionFailure("An unkeyed XPC encoder requires an array")
        }
        return entries.count
    }

    func append(_ value: EncodingStorage) {
        guard case .array(var entries) = contents else {
            preconditionFailure("An unkeyed XPC encoder requires an array")
        }
        contents = .empty
        entries.append(value)
        contents = .array(entries)
    }

    func object() -> xpc_object_t {
        switch contents {
        case .empty:
            let object: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
            guard let object else { preconditionFailure("Could not allocate an XPC dictionary") }
            return object
        case .value(let value):
            return value
        case .dictionary(let entries):
            let object: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
            guard let result = object else { preconditionFailure("Could not allocate an XPC dictionary") }
            for (key, entry) in entries {
                xpc_dictionary_set_value(result, key, entry.object())
            }
            return result
        case .array(let entries):
            let object: xpc_object_t? = xpc_array_create(nil, 0)
            guard let result = object else { preconditionFailure("Could not allocate an XPC array") }
            for entry in entries {
                xpc_array_append_value(result, entry.object())
            }
            return result
        }
    }
}

struct ObjectCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?

    init(stringValue: String) {
        self.stringValue = stringValue
        self.intValue = nil
    }

    init(intValue: Int) {
        self.stringValue = "Index \(intValue)"
        self.intValue = intValue
    }

    static let superclass = Self(stringValue: "super")
}

struct ObjectEncoder: Encoder, SingleValueEncodingContainer {
    let storage: EncodingStorage
    let codingPath: [CodingKey]
    let connection: XPCConnection?
    var userInfo: [CodingUserInfoKey: Any] { [:] }

    func container<Key: CodingKey>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key> {
        storage.selectDictionary()
        return KeyedEncodingContainer(KeyedObjectEncoder<Key>(encoder: self))
    }

    func unkeyedContainer() -> UnkeyedEncodingContainer {
        storage.selectArray()
        return UnkeyedObjectEncoder(encoder: self)
    }

    func singleValueContainer() -> SingleValueEncodingContainer { self }

    func encodeNil() {
        encodeObject(xpc_null_create())
    }

    func encodeObject(_ object: xpc_object_t?) {
        guard let object else { preconditionFailure("Could not allocate an XPC object") }
        storage.setValue(object)
    }

    func encode<T: Encodable>(_ value: T) throws {
        switch value {
        case let value as Bool:
            encodeObject(xpc_bool_create(value))
        case let value as String:
            encodeObject(xpc_string_create(value))
        case let value as any SignedInteger:
            guard let signed = Int64(exactly: value) else { throw invalid(value) }
            encodeObject(xpc_int64_create(signed))
        case let value as any UnsignedInteger:
            guard let unsigned = UInt64(exactly: value) else { throw invalid(value) }
            encodeObject(xpc_uint64_create(unsigned))
        case let value as Double:
            encodeObject(xpc_double_create(value))
        case let value as Float:
            encodeObject(xpc_double_create(Double(value)))
        case let value as Data:
            let object = value.withUnsafeBytes { bytes in
                xpc_data_create(bytes.baseAddress, bytes.count)
            }
            encodeObject(object)
        case let value as Date:
            guard let nanos = Int64(exactly: (value.timeIntervalSince1970 * 1_000_000_000).rounded()) else {
                throw invalid(value)
            }
            encodeObject(xpc_date_create(nanos))
        case let value as UUID:
            var bytes = value.uuid
            let object = withUnsafeBytes(of: &bytes) { bytes in
                xpc_uuid_create(bytes.bindMemory(to: UInt8.self).baseAddress!)
            }
            encodeObject(object)
        case let value as XPCObjectContainer:
            storage.setValue(value.wrappedValue)
        default:
            try value.encode(to: self)
        }
    }

    private func invalid(_ value: Any) -> EncodingError {
        .invalidValue(value, .init(codingPath: codingPath, debugDescription: "Value is outside the XPC type's range."))
    }

    func appending(_ key: CodingKey, storage child: EncodingStorage) -> Self {
        Self(storage: child, codingPath: codingPath + [key], connection: connection)
    }
}

private struct KeyedObjectEncoder<Key: CodingKey>: KeyedEncodingContainerProtocol {
    let encoder: ObjectEncoder
    var codingPath: [CodingKey] { encoder.codingPath }

    func encodeNil(forKey key: Key) {
        let storage = EncodingStorage()
        encoder.appending(key, storage: storage).encodeNil()
        encoder.storage.setEntry(storage, for: key.stringValue)
    }

    func encode<T: Encodable>(_ value: T, forKey key: Key) throws {
        let storage = EncodingStorage()
        try encoder.appending(key, storage: storage).encode(value)
        encoder.storage.setEntry(storage, for: key.stringValue)
    }

    func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type, forKey key: Key) -> KeyedEncodingContainer<NestedKey> {
        superEncoder(forKey: key).container(keyedBy: type)
    }

    func nestedUnkeyedContainer(forKey key: Key) -> UnkeyedEncodingContainer {
        superEncoder(forKey: key).unkeyedContainer()
    }

    func superEncoder() -> Encoder {
        child(for: ObjectCodingKey.superclass)
    }

    func superEncoder(forKey key: Key) -> Encoder {
        child(for: key)
    }

    private func child(for key: CodingKey) -> ObjectEncoder {
        encoder.appending(key, storage: encoder.storage.entry(for: key.stringValue))
    }
}

private struct UnkeyedObjectEncoder: UnkeyedEncodingContainer {
    let encoder: ObjectEncoder
    var codingPath: [CodingKey] { encoder.codingPath }
    var count: Int { encoder.storage.count }

    func encodeNil() {
        let storage = EncodingStorage()
        child(storage).encodeNil()
        encoder.storage.append(storage)
    }

    func encode<T: Encodable>(_ value: T) throws {
        let storage = EncodingStorage()
        try child(storage).encode(value)
        encoder.storage.append(storage)
    }

    func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type) -> KeyedEncodingContainer<NestedKey> {
        superEncoder().container(keyedBy: type)
    }

    func nestedUnkeyedContainer() -> UnkeyedEncodingContainer {
        superEncoder().unkeyedContainer()
    }

    func superEncoder() -> Encoder {
        let storage = EncodingStorage()
        let child = child(storage)
        encoder.storage.append(storage)
        return child
    }

    private func child(_ storage: EncodingStorage) -> ObjectEncoder {
        encoder.appending(ObjectCodingKey(intValue: count), storage: storage)
    }
}
