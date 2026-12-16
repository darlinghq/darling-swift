import Foundation

let archiver = NSKeyedArchiver(requiringSecureCoding: true)
archiver.encode(NSDate(timeIntervalSinceReferenceDate: 123), forKey: "date")
archiver.encode(nil as Any?, forKey: "null")
archiver.finishEncoding()
let archive = archiver.encodedData

func decoder(secure: Bool) throws -> NSKeyedUnarchiver {
  let decoder = try NSKeyedUnarchiver(forReadingFrom: archive)
  decoder.requiresSecureCoding = secure
  decoder.decodingFailurePolicy = .setErrorAndReturn
  return decoder
}

let allowedClasses: [AnyClass] = [NSArray.self, NSDate.self]
let secureDecoder = try decoder(secure: true)
let date = try secureDecoder.decodeTopLevelObject(of: allowedClasses, forKey: "date") as? NSDate
precondition(date?.timeIntervalSinceReferenceDate == 123)
let null = try secureDecoder.decodeTopLevelObject(of: allowedClasses, forKey: "null")
precondition(null == nil)
let missing = try secureDecoder.decodeTopLevelObject(of: allowedClasses, forKey: "missing")
precondition(missing == nil)

let unrestrictedDecoder = try decoder(secure: false)
let unrestrictedDate = try unrestrictedDecoder.decodeTopLevelObject(of: nil, forKey: "date") as? NSDate
precondition(unrestrictedDate?.timeIntervalSinceReferenceDate == 123)

let mismatchedDecoder = try decoder(secure: true)
do {
  _ = try mismatchedDecoder.decodeTopLevelObject(of: [NSArray.self], forKey: "date")
  preconditionFailure("An unexpected secure class should throw")
} catch {
  let error = error as NSError
  precondition(error._domain == NSCocoaErrorDomain)
  precondition(error._code == CocoaError.coderReadCorrupt.rawValue)
}

print("NSCoder top-level object decoding PASS")
