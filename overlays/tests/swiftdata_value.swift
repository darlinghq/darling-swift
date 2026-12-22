// SPDX-License-Identifier: Apache-2.0
// SwiftData: the stored value codec (internal, so this uses the -enable-testing build). Marker: SWIFTOVL-SWIFTDATA-9A21
import Darwin
import Foundation
@testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-9A21"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func roundTrips<V: Codable & Equatable>(_ value: V, _ expected: StoredValue, _ label: String) {
    do {
        let stored = try StoredValue.encoded(value)
        let json = try JSONEncoder().encode(stored)
        let back = try JSONDecoder().decode(StoredValue.self, from: json)
        let read = try back.decoded(V.self)
        check(stored == expected && back == stored && read == value, label)
    } catch {
        check(false, "\(label): \(error)")
    }
}

enum Color: String, Codable, Equatable { case red, green }
struct Point: Codable, Equatable { var x: Int; var y: Double }

roundTrips(true, .bool(true), "Bool")
roundTrips(-7, .int(-7), "Int")
roundTrips(Int8(-8), .int(-8), "Int8")
roundTrips(Int16(1600), .int(1600), "Int16")
roundTrips(Int32.min, .int(Int64(Int32.min)), "Int32")
roundTrips(Int64.max, .int(Int64.max), "Int64 max")
roundTrips(UInt8(200), .int(200), "UInt8")
roundTrips(UInt32.max, .int(Int64(UInt32.max)), "UInt32")
roundTrips(Double(1.25), .double(1.25), "Double")
roundTrips(Float(0.5), .double(0.5), "Float")
roundTrips("héllo", .string("héllo"), "String")
roundTrips(Data([1, 2, 3]), .data(Data([1, 2, 3])), "Data")
roundTrips(Date(timeIntervalSinceReferenceDate: 12345.5), .date(12345.5), "Date")
let uuid = UUID()
roundTrips(uuid, .uuid(uuid.uuidString), "UUID")
roundTrips(URL(string: "https://example.com/a?b=c")!, .url("https://example.com/a?b=c"), "URL")

// Decimal keeps every digit: a value a Double cannot hold.
let precise = Decimal(string: "12345678901234567890.123456789", locale: Locale(identifier: "en_US_POSIX"))!
let preciseStored = try StoredValue.encoded(precise)
check(preciseStored == .decimal(precise.description), "Decimal is stored as its text")
check(try preciseStored.decoded(Decimal.self) == precise, "Decimal round trips exactly")
check(Decimal(Double(truncating: precise as NSNumber)) != precise, "the test value would not survive a Double")

// Everything without a scalar form is JSON, including fragments.
let colorStored = try StoredValue.encoded(Color.green)
check(colorStored == .json(Data("\"green\"".utf8)), "an enum is a JSON fragment")
check(try colorStored.decoded(Color.self) == .green, "an enum reads back")
roundTrips(Point(x: 3, y: 1.5), try StoredValue.encoded(Point(x: 3, y: 1.5)), "a Codable struct")
roundTrips([1, 2, 3], .json(Data("[1,2,3]".utf8)), "an array")
roundTrips(["a": 1], .json(Data("{\"a\":1}".utf8)), "a dictionary")
roundTrips(UInt64.max, try StoredValue.encoded(UInt64.max), "UInt64 above Int64.max goes to JSON")
check(try StoredValue.encoded(UInt64.max) == .json(Data("18446744073709551615".utf8)), "UInt64.max is JSON text")

// Optionals.
check(try StoredValue.encoded(Optional<Int>.none as Any) == .null, "a nil Int? is null")
check(try StoredValue.encoded(Optional(5) as Any) == .int(5), "a set Int? is the int")
check(try StoredValue.null.decoded(Int?.self) == nil, "null reads as a nil Int?")
check(try StoredValue.int(5).decoded(Int?.self) == 5, "an int reads as a set Int?")
check(try StoredValue.json(Data("\"red\"".utf8)).decoded(Color?.self) == .red, "an optional enum reads through")
check(try StoredValue.encoded(Optional<Color>.none as Any) == .null, "a nil enum is null")
let doubleOptional: Int?? = .some(nil)
check(try StoredValue.encoded(doubleOptional as Any) == .null, "an Int?? holding nil is null")

// Mismatches fail loudly.
do { _ = try StoredValue.string("x").decoded(Int.self); check(false, "string as Int throws") } catch { check(error is StoredValueError, "string as Int throws") }
do { _ = try StoredValue.null.decoded(Int.self); check(false, "null as Int throws") } catch { check(error is StoredValueError, "null as Int throws") }
do { _ = try StoredValue.int(300).decoded(Int8.self); check(false, "an out of range int throws") } catch { check(error is StoredValueError, "an out of range int throws") }
do { _ = try StoredValue.encoded(NSObject()); check(false, "a non-Encodable throws") } catch { check(error is StoredValueError, "a non-Encodable throws") }

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
