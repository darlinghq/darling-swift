// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Foundation
import Mercury
import XPC

let rawDictionary: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
guard let rawDictionary else { fatalError("Could not create an XPC dictionary") }
let dictionary = XPCDictionary(rawDictionary)
let alias = XPCDictionary(rawDictionary)

let absent: Error? = dictionary["first"]
precondition(absent == nil)

let cause: NSError? = NSError(domain: "underlying", code: 4, userInfo: nil)
let original: NSError? = NSError(domain: "fixture", code: -18, userInfo: [
    NSUnderlyingErrorKey: cause!,
    NSLocalizedDescriptionKey: "outer",
    "checkpoint": 17,
])
dictionary["first"] = original as Error?
let value: Error? = alias["first"]
guard let error = value as NSError? else { fatalError("The XPC dictionary lost its stored error") }
precondition(error._domain == "fixture" && error._code == -18)
#if DARLING_MERCURY
let info = error._userInfo as? [AnyHashable: Any] ?? [:]
#else
let info = error.userInfo
#endif
precondition((info[NSUnderlyingErrorKey] as? NSError)?._code == 4)
precondition(info["checkpoint"] as? Int == 17)

guard let wire = xpc_dictionary_get_value(rawDictionary, "first"),
      let domain = xpc_dictionary_get_string(wire, "domain") else {
    fatalError("The stored error did not contain its wire domain")
}
precondition(String(cString: domain) == "fixture")
precondition(xpc_dictionary_get_int64(wire, "code") == -18)
precondition(xpc_dictionary_get_value(wire, "userInfo") != nil)
precondition(xpc_dictionary_get_value(wire, "userInfoWithNSSecureCoding") != nil)

xpc_dictionary_set_string(rawDictionary, "malformed", "bad")
let wrongType: Error? = dictionary["malformed"]
precondition(wrongType == nil)
let incompleteDictionary: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
guard let incompleteDictionary else { fatalError("Could not create malformed XPC metadata") }
xpc_dictionary_set_value(rawDictionary, "malformed", incompleteDictionary)
let invalid: Error? = dictionary["malformed"]
guard let decodingError = invalid as? DecodingError,
      case let .keyNotFound(key, _) = decodingError else {
    fatalError("The malformed error did not preserve the decoding failure")
}
precondition(key.stringValue == "domain")

dictionary["first"] = nil as Error?
precondition(xpc_dictionary_get_value(rawDictionary, "first") == nil)
print("PASS Mercury XPC dictionary error storage and decoding failures")
