// Guest test: XPCDictionary/XPCArray keys, forEach, subscript(_:as:) and init(_:).
import Foundation
import XPC

struct Boom: Error {}
func check(_ ok: Bool, _ what: String) {
	if !ok { print("FAIL xpc-gaps-b8: \(what)"); exit(1) }
}

let raw = xpc_dictionary_create(nil, nil, 0)
xpc_dictionary_set_string(raw, "alpha", "one")
xpc_dictionary_set_int64(raw, "beta", 2)
let dict = XPCDictionary(raw!)
check(dict.keys.sorted() == ["alpha", "beta"], "keys")
var seen: [String: Bool] = [:]
dict.forEach { key, value in seen[key] = (xpc_get_type(value) == XPC_TYPE_STRING) }
check(seen == ["alpha": true, "beta": false], "forEach visits every entry with its value")
check(dict["alpha", as: String.self] == "one", "subscript(as:) string")
check(dict["beta", as: String.self] == nil, "subscript(as:) non-string is nil")
check(dict["missing", as: String.self] == nil, "subscript(as:) missing key is nil")
do { try dict.forEach { _, _ in throw Boom() }; check(false, "forEach rethrows") } catch is Boom {}

let rawArray = xpc_array_create(nil, 0)
xpc_array_append_value(rawArray, xpc_string_create("zero"))
xpc_array_append_value(rawArray, xpc_int64_create(1))
let array = XPCArray(rawArray!)
var indices: [Int] = []
array.forEach { index, _ in indices.append(index) }
check(indices == [0, 1], "array forEach order")
check(array[0, as: String.self] == "zero", "array subscript(as:) string")
check(array[1, as: String.self] == nil, "array subscript(as:) non-string is nil")
check(array[2, as: String.self] == nil && array[-1, as: String.self] == nil, "array subscript(as:) out of range is nil")
do { try array.forEach { _, _ in throw Boom() }; check(false, "array forEach rethrows") } catch is Boom {}
// Documents behaviour: libxpc already returns NULL for non-strings, the overlay type check is defensive.
xpc_dictionary_set_bool(raw, "flag", true)
check(dict["flag", as: String.self] == nil, "subscript(as:) bool is nil")
xpc_array_append_value(rawArray, xpc_bool_create(true))
check(array[2, as: String.self] == nil, "array subscript(as:) bool is nil")
check(dict["alpha", as: String.self] == "one" && array[0, as: String.self] == "zero", "explicit as: argument")
print("PASS xpc-gaps-b8")
