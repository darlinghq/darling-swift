// Copyright (C) 2026 Lubos Dolezel

import CoreFoundation
import Darwin
import Foundation
import XPC
#if DARLING_MERCURY
@_implementationOnly import _SwiftXPCOverlayShims
#endif

public struct XPCDictionary {
    internal let object: xpc_object_t
    internal let sideChannelKey: String

    public init() {
        let object: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
        guard let object else { preconditionFailure("Could not allocate an XPC dictionary") }
        self.init(object: object)
    }

    /// Wraps an existing dictionary without copying the underlying XPC object.
    public init(_ object: xpc_object_t) {
        self.init(object: object)
    }

    public init(nsDictionary: NSDictionary) {
        self.init(object: Self.convert(nsDictionary))
    }

    internal init(object: xpc_object_t, sideChannelKey: String = "XPCDictionary_sideChannel") {
        self.object = object
        self.sideChannelKey = sideChannelKey
    }

    public var auditToken: audit_token_t? {
        guard xpc_get_type(object) == ObjectType.dictionary else { return nil }
        let absent = UInt32.max
        var token = audit_token_t(val: (absent, absent, absent, absent, absent, absent, absent, absent))
        #if DARLING_MERCURY
        _swift_xpc_dictionary_get_audit_token(object, &token)
        #else
        xpc_dictionary_get_audit_token(object, &token)
        #endif
        // Local dictionaries have no sender. Providers can zero the whole token
        // or use the audit sentinel with a PID of zero or -1.
        let isZero = withUnsafeBytes(of: token) { $0.allSatisfy { $0 == 0 } }
        let isSentinel = (token.val.5 == 0 || token.val.5 == absent) &&
            token.val.0 == absent && token.val.1 == absent && token.val.2 == absent &&
            token.val.3 == absent && token.val.4 == absent && token.val.6 == absent &&
            token.val.7 == absent
        return isZero || isSentinel ? nil : token
    }

    public var keys: [String] {
        var result: [String] = []
        forEach { result.append($0.key) }
        return result
    }

    public var values: [xpc_object_t] {
        var result: [xpc_object_t] = []
        forEach { result.append($0.value) }
        return result
    }

    public subscript(_ key: String) -> String? {
        get {
            guard let value = xpc_dictionary_get_value(object, key),
                  xpc_get_type(value) == ObjectType.string,
                  let string = xpc_string_get_string_ptr(value) else { return nil }
            return String(cString: string)
        }
        nonmutating set {
            if let newValue {
                xpc_dictionary_set_string(object, key, newValue)
            } else {
                xpc_dictionary_set_value(object, key, nil)
            }
        }
    }

    @_disfavoredOverload
    public subscript(_ key: String) -> xpc_object_t? {
        get { xpc_dictionary_get_value(object, key) }
        nonmutating set { xpc_dictionary_set_value(object, key, newValue) }
    }

    @_disfavoredOverload
    public subscript(_ key: String) -> Error? {
        get {
            guard let value = xpc_dictionary_get_value(object, key),
                  xpc_get_type(value) == ObjectType.dictionary else { return nil }
            do {
                return try XPCObjectDecoder().decode(NSErrorContainer.self, from: value).rawValue
            } catch {
                return error
            }
        }
        nonmutating set {
            guard let newValue else {
                xpc_dictionary_set_value(object, key, nil)
                return
            }
            let error = NSErrorContainer(rawValue: newValue as NSError)
            if let value = try? XPCObjectEncoder().encode(error) {
                xpc_dictionary_set_value(object, key, value)
            }
        }
    }

    public func forEach(_ body: ((key: String, value: xpc_object_t)) throws -> Void) rethrows {
        var entries: [(key: String, value: xpc_object_t)] = []
        xpc_dictionary_apply(object) { key, value in
            let name: UnsafePointer<CChar>? = key
            let object: xpc_object_t? = value
            if let name, let object {
                entries.append((String(cString: name), object))
            }
            return true
        }
        try entries.forEach(body)
    }

    private static func convert(_ dictionary: NSDictionary) -> xpc_object_t {
        let object = XPCDictionary().object
        for (key, value) in dictionary {
            guard let key = key as? String else { continue }
            xpc_dictionary_set_value(object, key, convert(value))
        }
        return object
    }

    private static func convert(_ value: Any) -> xpc_object_t? {
        switch value {
        case let value as NSString:
            return xpc_string_create(value as String)
        case let value as NSNumber:
            if CFGetTypeID(value) == CFBooleanGetTypeID() {
                return xpc_uint64_create(value.boolValue ? 1 : 0)
            }
            #if DARLING_MERCURY
            let unsigned = value.unsignedLongLongValue
            let signed = value.longLongValue
            #else
            let unsigned = value.uint64Value
            let signed = value.int64Value
            #endif
            switch UnicodeScalar(UInt8(bitPattern: value.objCType.pointee)) {
            case "f", "d":
                return xpc_double_create(value.doubleValue)
            case "C", "S", "I", "L", "Q":
                return xpc_uint64_create(unsigned)
            default:
                return xpc_int64_create(signed)
            }
        case let value as NSDictionary:
            return convert(value)
        case let value as NSArray:
            let array: xpc_object_t? = xpc_array_create(nil, 0)
            guard let array else { return nil }
            for item in value {
                if let converted = convert(item) {
                    xpc_array_append_value(array, converted)
                }
            }
            return array
        case let value as Date:
            guard let nanos = Int64(exactly: (value.timeIntervalSince1970 * 1_000_000_000).rounded()) else {
                return xpc_null_create()
            }
            return xpc_date_create(nanos)
        case let value as UUID:
            var bytes = value.uuid
            return withUnsafeBytes(of: &bytes) { bytes in
                xpc_uuid_create(bytes.bindMemory(to: UInt8.self).baseAddress!)
            }
        default:
            return xpc_null_create()
        }
    }
}
