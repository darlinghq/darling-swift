// Copyright (C) 2026 Lubos Dolezel

import Foundation
import Mercury

enum Key: String, CodingKey {
    case outer, value
}

func check(_ error: DecodingError, type: Any.Type, path: [String], description: String) {
    guard case .typeMismatch(let decodedType, let context) = error else {
        fatalError("Expected a type mismatch")
    }
    precondition(decodedType == type)
    precondition(context.codingPath.map(\.stringValue) == path)
    precondition(context.debugDescription == description)
    precondition(context.underlyingError == nil)
}

check(.typeMismatchError(expecting: Int.self, butFound: "text", atCodingPath: [Key.outer, Key.value]),
      type: Int.self, path: ["outer", "value"], description: "Expected to decode Int but found a String instead.")
check(.typeMismatchError(expecting: [Int].self, butFound: "text", atCodingPath: [], debugDescription: "custom text"),
      type: [Int].self, path: [], description: "custom text")
check(.typeMismatchError(expecting: Int.self, butFound: false, atCodingPath: [], debugDescription: ""),
      type: Int.self, path: [], description: "")

let absent: Int? = nil
check(.typeMismatchError(expecting: UInt.self, butFound: absent as Any, atCodingPath: []),
      type: UInt.self, path: [], description: "Expected to decode UInt but found a Optional<Int> instead.")
check(.typeMismatchError(expecting: UInt.self, butFound: Int.self, atCodingPath: []),
      type: UInt.self, path: [], description: "Expected to decode UInt but found a Int.Type instead.")

struct Nested: Decodable {
    init(from decoder: Decoder) throws {
        let root = try decoder.container(keyedBy: Key.self)
        let child = try root.nestedContainer(keyedBy: Key.self, forKey: .outer)
        check(.typeMismatchError(expecting: Int.self, butFound: "text", forKey: .value, in: child),
              type: Int.self, path: ["outer", "value"], description: "Expected to decode Int but found a String instead.")
        check(.typeMismatchError(expecting: Int.self, butFound: "text", forKey: .value, in: child,
                                 debugDescription: "custom keyed"),
              type: Int.self, path: ["outer", "value"], description: "custom keyed")
        check(.typeMismatchError(expecting: [Int].self, butFound: ["hi"], forKey: .value, in: root),
              type: [Int].self, path: ["value"], description: "Expected to decode Array<Int> but found a Array<String> instead.")
    }
}

_ = try JSONDecoder().decode(Nested.self, from: Data(#"{"outer":{}}"#.utf8))
print("PASS Mercury decoding error type, coding path, and description")
