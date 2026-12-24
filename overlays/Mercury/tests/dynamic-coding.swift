// Copyright (C) 2026 Lubos Dolezel

import Foundation
import Mercury

struct Value: DynamicCodable {
    let wrappedValue: Any
    static let supportedTypes: [any Codable.Type] = [String.self, Int.self]

    static func defaultEncodingValue(forUnencodableValue value: Any) -> Any? {
        value is Bool ? 42 : nil
    }
}

let encoder = XPCObjectEncoder()
let decoder = XPCObjectDecoder()
let original = Value(wrappedValue: "text")
let decoded = try decoder.decode(Value.self, from: encoder.encode(original))
precondition(decoded.wrappedValue as? String == "text")
let fallback = try decoder.decode(Value.self, from: encoder.encode(Value(wrappedValue: true)))
precondition(fallback.wrappedValue as? Int == 42)
do {
    _ = try encoder.encode(Value(wrappedValue: [1, 2]))
    preconditionFailure("An unregistered type encoded successfully")
} catch DynamicCodableError.unsupportedType(let name) {
    precondition(name == "Swift.Array<Swift.Int>")
}

guard let child = NSError(domain: "child", code: 17, userInfo: nil) as NSError?,
      let sample = NSError(domain: "sample", code: -10, userInfo: [
        NSLocalizedDescriptionKey: "text",
        NSUnderlyingErrorKey: child,
        "data": Data([1, 2]),
      ]) as NSError? else {
    fatalError("Could not construct NSError fixtures")
}
let nsError = try decoder.decode(NSErrorContainer.self, from: encoder.encode(NSErrorContainer(rawValue: sample))).rawValue
#if DARLING_MERCURY
precondition(nsError._domain == sample._domain && nsError._code == sample._code)
let info = nsError._userInfo as? [AnyHashable: Any] ?? [:]
precondition((info[NSUnderlyingErrorKey] as? NSError)?._domain == "child")
#else
precondition(nsError.domain == sample.domain && nsError.code == sample.code)
let info = nsError.userInfo
precondition((info[NSUnderlyingErrorKey] as? NSError)?.domain == "child")
#endif
precondition(info[NSLocalizedDescriptionKey] as? String == "text")
precondition(info["data"] as? Data == Data([1, 2]))

let fallbackError = Data("""
    {"domain":"outer","code":7,"userInfo":{"NSUnderlyingError":{"domain":"inner","code":8}},
     "userInfoWithNSSecureCoding":"ZXJyb3Jz"}
    """.utf8)
let recovered = try JSONDecoder().decode(NSErrorContainer.self, from: fallbackError).rawValue
#if DARLING_MERCURY
precondition(((recovered._userInfo as? [String: Any])?[NSUnderlyingErrorKey] as? NSError)?._domain == "inner")
#else
precondition((recovered.userInfo[NSUnderlyingErrorKey] as? NSError)?.domain == "inner")
#endif
print("PASS Mercury dynamic Codable and NSError transport")

struct UnstoredError: CustomNSError {
    static let errorDomain = "org.darling.mercury.fixture"
    var errorCode: Int { 42 }
    var errorUserInfo: [String: Any] { ["sentinel": "kept"] }
}

let cause = POSIXError(.ENOENT)
let first = CocoaError(.fileNoSuchFile, userInfo: ["sentinel": "kept"])
let withCause = first.wrapping(cause)
precondition(withCause.code == first.code && withCause.userInfo["sentinel"] as? String == "kept")
precondition((withCause.userInfo[NSUnderlyingErrorKey] as? POSIXError)?.code == .ENOENT)
let secondCause = POSIXError(.EIO)
let multiple = withCause.wrapping(secondCause)
let causes = multiple.userInfo["NSMultipleUnderlyingErrorsKey"] as? [Error]
precondition(causes?.count == 2 && multiple.userInfo[NSUnderlyingErrorKey] == nil)
precondition((causes?.first as? POSIXError)?.code == .ENOENT)
precondition((causes?.last as? POSIXError)?.code == .EIO)
precondition(withCause.wrapping(nil) == withCause)
let unstored = UnstoredError().wrapping(cause)
precondition(unstored.errorCode == 42 && unstored.errorUserInfo[NSUnderlyingErrorKey] == nil)
print("PASS Mercury wrapping retains existing underlying errors")
