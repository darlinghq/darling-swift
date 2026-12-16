// Copyright (C) 2026 Lubos Dolezel

import XPC

public struct XPCObjectContainer: Codable {
    public var wrappedValue: xpc_object_t

    public init(wrappedValue: xpc_object_t) {
        self.wrappedValue = wrappedValue
    }

    public init(from decoder: Decoder) throws {
        guard let decoder = decoder as? ObjectDecoder else {
            throw DecodingError.typeMismatch(xpc_object_t.self, .init(codingPath: decoder.codingPath,
                debugDescription: "An XPC object requires an XPC decoder."))
        }
        self.wrappedValue = decoder.object
    }

    public func encode(to encoder: Encoder) throws {
        guard let encoder = encoder as? ObjectEncoder else {
            throw EncodingError.invalidValue(wrappedValue, .init(codingPath: encoder.codingPath,
                debugDescription: "An XPC object requires an XPC encoder."))
        }
        encoder.encodeObject(wrappedValue)
    }
}
