import Foundation
import Mercury

struct DirectError: Codable {
    let value: NSError

    init(_ value: NSError) { self.value = value }

    init(from decoder: Decoder) throws {
        value = try NSError(from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        try value.encode(to: encoder)
    }
}

func info(_ error: NSError) -> [String: Any] {
    #if DARLING_MERCURY
    return error.userInfo() as? [String: Any] ?? [:]
    #else
    return error.userInfo
    #endif
}

let child: NSError = NSError(domain: "child", code: 17)
let error: NSError = NSError(domain: "fixture", code: -42, userInfo: [
    NSUnderlyingErrorKey: child,
    "data": Data([1, 2]),
])
let encoder = JSONEncoder()
let decoder = JSONDecoder()
let direct = try encoder.encode(DirectError(error))
let wrapped = try encoder.encode(NSErrorContainer(rawValue: error))

for data in [direct, wrapped] {
    let result = try decoder.decode(DirectError.self, from: data).value
    precondition(result._domain == "fixture" && result._code == -42)
    precondition(info(result)["data"] as? Data == Data([1, 2]))
    precondition((info(result)[NSUnderlyingErrorKey] as? NSError)?._code == 17)
}

let fromDirect = try decoder.decode(NSErrorContainer.self, from: direct).rawValue
precondition(info(fromDirect)["data"] as? Data == Data([1, 2]))
var fields = try JSONSerialization.jsonObject(with: direct) as! [String: Any]
precondition(Set(fields.keys) == ["domain", "code", "userInfo", "userInfoWithNSSecureCoding"])
fields["userInfoWithNSSecureCoding"] = "bm90IGFuIGFyY2hpdmU="
let corruptArchive = try JSONSerialization.data(withJSONObject: fields)
let fallback = try decoder.decode(DirectError.self, from: corruptArchive).value
let fallbackData = info(fallback)["data"]
precondition(fallbackData as? String == "2 bytes", "Unexpected keyed Data description: \(String(reflecting: fallbackData))")
precondition((info(fallback)[NSUnderlyingErrorKey] as? NSError)?._domain == "child")

let malformedInfo = Data(#"{"domain":"fixture","code":7,"userInfo":9}"#.utf8)
let emptyInfo = try decoder.decode(DirectError.self, from: malformedInfo).value
precondition(emptyInfo._code == 7 && info(emptyInfo).isEmpty)

do {
    _ = try decoder.decode(DirectError.self, from: Data("{}".utf8))
    preconditionFailure("A missing error domain should fail")
} catch DecodingError.keyNotFound(let key, _) {
    precondition(key.stringValue == "domain")
}

print("PASS Mercury direct NSError Codable and archived user info fallback")
