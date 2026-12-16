// Copyright (C) 2026 Lubos Dolezel

import Foundation
import Mercury
import XPC

struct Envelope: Codable, Equatable {
    let count: UInt64
    let values: [String?]
    let data: Data
    let date: Date
    let uuid: UUID
}

let encoder = XPCObjectEncoder()
let decoder = XPCObjectDecoder()
let expected = Envelope(
    count: .max,
    values: ["first", nil, "last"],
    data: Data([0, 0xff]),
    date: Date(timeIntervalSince1970: 12),
    uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
)
let encoded = try encoder.encode(expected)
let decoded = try decoder.decode(Envelope.self, from: encoded)
precondition(decoded == expected)
let unsigned = try encoder.encode(UInt64(42))
do {
    _ = try decoder.decode(Int64.self, from: unsigned)
    preconditionFailure("An unsigned XPC integer decoded as signed")
} catch DecodingError.typeMismatch(let type, _) {
    precondition(type == Int64.self)
}
let wide = try encoder.encode(Int64(256))
do {
    _ = try decoder.decode(Int8.self, from: wide)
    preconditionFailure("An overflowing XPC integer decoded successfully")
} catch DecodingError.dataCorrupted {}

let dictionary = Mercury.XPCDictionary(nsDictionary: [
    "string": "text",
    "number": 17,
    "bool": true,
    "nested": ["s": "t"],
    "null": NSNull(),
    "data": Data([1, 2]),
    "date": Date(timeIntervalSince1970: 12),
])
precondition(Set(dictionary.keys) == Set(["string", "number", "bool", "nested", "null", "data", "date"]))
precondition(dictionary["string"] == "text" && dictionary["number"] == nil)
let carrier = XPCObjectContainer(wrappedValue: encoded)
let wrap = try encoder.encode(carrier)
let unwrap = try decoder.decode(XPCObjectContainer.self, from: wrap)
precondition(unwrap.wrappedValue === encoded)
print("PASS Mercury XPC coding, native primitive types and Foundation dictionary conversion")
