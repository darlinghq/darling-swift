import Foundation
import Mercury

struct Failure: Codable, Equatable {
    let code: Int
}

typealias Reply = DispatcherResponse<Int?, Failure>

let decoder = JSONDecoder()
let encoder = JSONEncoder()

func decode(_ json: String) throws -> Reply {
    try decoder.decode(Reply.self, from: Data(json.utf8))
}

let response = try decode(#"{"response":5}"#)
guard case .success(5?) = response else { fatalError("Expected success with response 5") }
let responseWire = String(decoding: try encoder.encode(response), as: UTF8.self)
precondition(responseWire == #"{"response":5}"#)

let error = try decode(#"{"error":{"code":3},"response":5}"#)
guard case .error(Failure(code: 3)) = error else { fatalError("Expected the error to take precedence") }
let errorWire = String(decoding: try encoder.encode(error), as: UTF8.self)
precondition(errorWire == #"{"error":{"code":3}}"#)

let absentError = try decode(#"{"error":null,"response":5}"#)
guard case .success(5?) = absentError else { fatalError("Expected a null error to be absent") }

let absentResponse = try decode(#"{"response":null}"#)
guard case .success(nil) = absentResponse else { fatalError("Expected the optional response to be nil") }
let absentResponseWire = String(decoding: try encoder.encode(absentResponse), as: UTF8.self)
precondition(absentResponseWire == #"{"response":null}"#)

do {
    _ = try decode(#"{"error":"bad","response":5}"#)
    preconditionFailure("An invalid error payload should fail")
} catch DecodingError.typeMismatch(_, let context) {
    precondition(context.codingPath.map { $0.stringValue } == ["error"])
}

do {
    _ = try decode(#"{"error":null}"#)
    preconditionFailure("A missing response should fail")
} catch DecodingError.keyNotFound(let key, _) {
    precondition(key.stringValue == "response")
}

print("PASS Mercury dispatcher responses preserve both wire cases and error precedence")
