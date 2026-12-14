// Copyright (C) 2026 Lubos Dolezel

import Mercury
import XPC

func rawValue(_ dictionary: Mercury.XPCDictionary, _ key: String) -> xpc_object_t? {
    dictionary[key]
}

func setRaw(_ dictionary: Mercury.XPCDictionary, _ key: String, _ value: xpc_object_t?) {
    dictionary[key] = value
}

let empty = Mercury.XPCDictionary()
precondition(empty.keys.isEmpty)
precondition(rawValue(empty, "unset") == nil)

let rawDictionary: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
guard let rawDictionary else { fatalError("Could not allocate an XPC dictionary") }
xpc_dictionary_set_string(rawDictionary, "text", "initial")
let dictionary = Mercury.XPCDictionary(rawDictionary)
let alias = dictionary
precondition(alias["text"] == "initial")

dictionary["text"] = "unicode 👋"
let stored: UnsafePointer<CChar>? = xpc_dictionary_get_string(rawDictionary, "text")
precondition(stored.map { String(cString: $0) } == "unicode 👋")
precondition(alias["text"] == "unicode 👋")
dictionary["text"] = nil as String?
precondition(rawValue(alias, "text") == nil && !dictionary.keys.contains("text"))
dictionary["embedded"] = "a\0b"
precondition(alias["embedded"] == "a")
dictionary["embedded"] = nil as String?

func insertNumber(in dictionary: Mercury.XPCDictionary) {
    let number: xpc_object_t? = xpc_uint64_create(42)
    guard let number else { fatalError("Could not allocate an XPC number") }
    setRaw(dictionary, "number", number)
    precondition(rawValue(dictionary, "number") === number)
}

insertNumber(in: dictionary)
guard let number = rawValue(alias, "number") else { fatalError("Lost stored XPC object") }
precondition(number === xpc_dictionary_get_value(rawDictionary, "number"))
let asString: String? = dictionary["number"]
precondition(asString == nil)
setRaw(dictionary, "number", nil)
precondition(rawValue(alias, "number") == nil)
precondition(xpc_uint64_get_value(number) == 42)

let explicitNull: xpc_object_t? = xpc_null_create()
guard let explicitNull else { fatalError("Could not allocate an XPC null") }
setRaw(dictionary, "null", explicitNull)
precondition(rawValue(alias, "null") === explicitNull)
precondition(dictionary.keys == ["null"])

func makeTemporaryDictionary() -> Mercury.XPCDictionary {
    let raw: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
    guard let raw else { fatalError("Could not allocate an XPC dictionary") }
    xpc_dictionary_set_string(raw, "kept", "value")
    return Mercury.XPCDictionary(raw)
}

let kept = makeTemporaryDictionary()
precondition(kept["kept"] == "value")
print("PASS Mercury XPCDictionary construction, mutation, and ownership")
