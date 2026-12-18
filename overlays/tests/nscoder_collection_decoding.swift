import Foundation

@objc(BaseBox)
class BaseBox: NSObject, NSSecureCoding {
  class var supportsSecureCoding: Bool { true }
  let tag: String

  init(tag: String) {
    self.tag = tag
    super.init()
  }

  required init?(coder: NSCoder) {
    guard let decoded = coder.decodeObject(of: NSString.self, forKey: "tag") as String? else {
      return nil
    }
    self.tag = decoded
    super.init()
  }

  func encode(with coder: NSCoder) {
    coder.encode(tag as NSString, forKey: "tag")
  }
}

@objc(SecureBox)
final class SecureBox: BaseBox {
  override class var supportsSecureCoding: Bool { true }
}

var failures = 0
func check(_ condition: Bool, _ name: String) {
  if !condition {
    fputs("FAIL: \(name)\n", stderr)
    failures += 1
  }
}

func makeDecoder(from data: Data, secure: Bool) throws -> NSKeyedUnarchiver {
  let decoder = try NSKeyedUnarchiver(forReadingFrom: data)
  decoder.requiresSecureCoding = secure
  decoder.decodingFailurePolicy = .setErrorAndReturn
  return decoder
}

let boxA = SecureBox(tag: "alpha")
let boxB = SecureBox(tag: "beta")
let date1 = Date(timeIntervalSinceReferenceDate: 42) as NSDate
let date2 = Date(timeIntervalSinceReferenceDate: 99) as NSDate

let archiver = NSKeyedArchiver(requiringSecureCoding: true)
archiver.encode(date1, forKey: "topDate")
archiver.encode(boxA, forKey: "topSubBox")
archiver.encode(nil as Any?, forKey: "nullKey")
archiver.encode("plainString" as NSString, forKey: "notCollection")
archiver.encode(["one" as NSString, "two" as NSString] as NSArray, forKey: "stringArray")
archiver.encode([boxA, boxB] as NSArray, forKey: "boxArray")
archiver.encode(["hello" as NSString, date2, boxA] as NSArray, forKey: "mixedArray")
archiver.encode([] as NSArray, forKey: "emptyArray")
archiver.encode(["k1" as NSString: date1, "k2" as NSString: date2] as NSDictionary, forKey: "dateDict")
archiver.encode(["a" as NSString: boxA] as NSDictionary, forKey: "boxDict")
archiver.encode(["bad" as NSString: "value" as NSString] as NSDictionary, forKey: "stringStringDict")
archiver.encode(NSDictionary(object: date2, forKey: date1), forKey: "dateDateDict")
archiver.encode(
  NSDictionary(objects: [date1, boxB], forKeys: ["s" as NSString, NSNumber(value: 7)]),
  forKey: "mixedDict"
)
archiver.encode([:] as NSDictionary, forKey: "emptyDict")
archiver.finishEncoding()
let data: Data = archiver.encodedData

// Each check uses a fresh decoder so neither _refObjMap caching nor sticky decoder.error masks a result.

// 1. decodeTopLevelObject(of cls:forKey:)
do {
  let top = try makeDecoder(from: data, secure: true).decodeTopLevelObject(of: NSDate.self, forKey: "topDate")
  check(top?.isEqual(date1) == true, "1a.topDate")

  let topBase = try makeDecoder(from: data, secure: true).decodeTopLevelObject(of: BaseBox.self, forKey: "topSubBox")
  check((topBase as? SecureBox)?.tag == "alpha", "1a.superclass")

  let missing = try makeDecoder(from: data, secure: true).decodeTopLevelObject(of: NSDate.self, forKey: "missingTop")
  check(missing == nil, "1b.missingTop")

  let explicitNull = try makeDecoder(from: data, secure: true).decodeTopLevelObject(of: NSDate.self, forKey: "nullKey")
  check(explicitNull == nil, "1b.explicitNull")

  do {
    _ = try makeDecoder(from: data, secure: true).decodeTopLevelObject(of: NSString.self, forKey: "topDate")
    check(false, "1c.disallowedThrow")
  } catch {
    let nsError = error as NSError
    check(nsError._domain == NSCocoaErrorDomain, "1c.errorDomain")
  }

  let wrongCast = try makeDecoder(from: data, secure: false).decodeTopLevelObject(of: NSString.self, forKey: "topDate")
  check(wrongCast == nil, "1d.wrongCast")

  let classesDate = try makeDecoder(from: data, secure: true).decodeTopLevelObject(
    of: [NSArray.self, NSDate.self],
    forKey: "topDate"
  ) as? NSDate
  check(classesDate?.isEqual(date1) == true, "1e.classesDate")

  let missingClasses = try makeDecoder(from: data, secure: true).decodeTopLevelObject(
    of: [NSDate.self],
    forKey: "missingTop"
  )
  check(missingClasses == nil, "1f.missingClasses")
}

// 2. decodeArrayOfObjects(ofClass:forKey:)
do {
  let strings = try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClass: NSString.self, forKey: "stringArray")
  check(strings?.map { $0 as String } == ["one", "two"], "2a.strings")

  let boxes = try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClass: SecureBox.self, forKey: "boxArray")
  check(boxes?.map(\.tag) == ["alpha", "beta"], "2b.boxes")

  let empty = try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClass: NSString.self, forKey: "emptyArray")
  check(empty?.isEmpty == true, "2c.empty")

  check(try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClass: NSString.self, forKey: "missingKey") == nil, "2d.missing")
  check(try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClass: NSString.self, forKey: "boxArray") == nil, "2e.disallowedBox")
  check(try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClass: NSString.self, forKey: "mixedArray") == nil, "2f.disallowedMixed")

  let nonColl = try makeDecoder(from: data, secure: true)
  check(nonColl.decodeArrayOfObjects(ofClass: NSString.self, forKey: "notCollection") == nil, "2g.notCollection")
  check(nonColl.error != nil, "2g.notCollectionError")

  check(try makeDecoder(from: data, secure: false).decodeArrayOfObjects(ofClass: NSString.self, forKey: "boxArray") == nil, "2h.wrongCastInsecure")
}

// 3. decodeArrayOfObjects(ofClasses:forKey:)
do {
  let mixed = try makeDecoder(from: data, secure: true).decodeArrayOfObjects(
    ofClasses: [NSString.self, NSDate.self, SecureBox.self],
    forKey: "mixedArray"
  )
  check(mixed?.count == 3, "3a.count")
  check((mixed?[0] as? String) == "hello", "3a.0")
  check((mixed?[1] as? NSDate)?.isEqual(date2) == true, "3a.1")
  check((mixed?[2] as? SecureBox)?.tag == "alpha", "3a.2")

  let emptyAllowed = try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClasses: [], forKey: "emptyArray")
  check(emptyAllowed?.isEmpty == true, "3b.emptyAllowed")
  check(try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClasses: [], forKey: "boxArray") == nil, "3c.emptyDisallows")
  check(try makeDecoder(from: data, secure: true).decodeArrayOfObjects(ofClasses: [NSString.self], forKey: "notCollection") == nil, "3d.notCollection")

  let nonCollDate = try makeDecoder(from: data, secure: true)
  check(nonCollDate.decodeArrayOfObjects(ofClasses: [NSDate.self], forKey: "topDate") == nil, "3e.allowedNonCollectionRoot")
  check(nonCollDate.error != nil, "3e.allowedNonCollectionRootError")

  check(try makeDecoder(from: data, secure: false).decodeArrayOfObjects(ofClasses: [NSString.self], forKey: "boxArray") == nil, "3f.disallowedInsecure")
}

// 4. decodeDictionary(withKeyClass:objectClass:forKey:)
do {
  let dates = try makeDecoder(from: data, secure: true).decodeDictionary(
    withKeyClass: NSString.self,
    objectClass: NSDate.self,
    forKey: "dateDict"
  )
  check(dates?.count == 2, "4a.count")
  check(dates?["k1" as NSString]?.isEqual(date1) == true, "4a.k1")
  check(dates?["k2" as NSString]?.isEqual(date2) == true, "4a.k2")

  let boxes = try makeDecoder(from: data, secure: true).decodeDictionary(
    withKeyClass: NSString.self,
    objectClass: SecureBox.self,
    forKey: "boxDict"
  )
  check(boxes?["a" as NSString]?.tag == "alpha", "4b.boxes")

  let empty = try makeDecoder(from: data, secure: true).decodeDictionary(
    withKeyClass: NSString.self,
    objectClass: NSDate.self,
    forKey: "emptyDict"
  )
  check(empty?.isEmpty == true, "4c.empty")

  check(try makeDecoder(from: data, secure: true).decodeDictionary(withKeyClass: NSString.self, objectClass: NSDate.self, forKey: "missingDict") == nil, "4d.missing")
  check(try makeDecoder(from: data, secure: true).decodeDictionary(withKeyClass: NSString.self, objectClass: NSString.self, forKey: "boxDict") == nil, "4e.disallowedVal")
  check(try makeDecoder(from: data, secure: true).decodeDictionary(withKeyClass: NSNumber.self, objectClass: NSDate.self, forKey: "dateDict") == nil, "4f.disallowedKey")

  let nonColl = try makeDecoder(from: data, secure: true)
  check(nonColl.decodeDictionary(withKeyClass: NSString.self, objectClass: NSString.self, forKey: "notCollection") == nil, "4g.notCollection")
  check(nonColl.error != nil, "4g.notCollectionError")

  check(try makeDecoder(from: data, secure: false).decodeDictionary(withKeyClass: NSString.self, objectClass: NSDate.self, forKey: "boxDict") == nil, "4h.wrongCastInsecure")
  check(try makeDecoder(from: data, secure: true).decodeDictionary(withKeyClass: NSString.self, objectClass: NSDate.self, forKey: "dateDateDict") == nil, "4i.roleSwapKeyUsesObjectClass")
}

// 5. decodeDictionary(withKeysOfClasses:objectsOfClasses:forKey:)
do {
  let mixed = try makeDecoder(from: data, secure: true).decodeDictionary(
    withKeysOfClasses: [NSString.self, NSNumber.self],
    objectsOfClasses: [NSDate.self, SecureBox.self],
    forKey: "mixedDict"
  )
  check(mixed?.count == 2, "5a.count")
  check((mixed?["s"] as? NSDate)?.isEqual(date1) == true, "5a.s.swiftString")
  check((mixed?["s" as NSString] as? NSDate)?.isEqual(date1) == true, "5a.s.nsString")
  check((mixed?[NSNumber(value: 7)] as? SecureBox)?.tag == "beta", "5a.7")

  let emptyAllowed = try makeDecoder(from: data, secure: true).decodeDictionary(
    withKeysOfClasses: [],
    objectsOfClasses: [],
    forKey: "emptyDict"
  )
  check(emptyAllowed?.isEmpty == true, "5b.emptyAllowed")
  check(try makeDecoder(from: data, secure: true).decodeDictionary(withKeysOfClasses: [NSString.self], objectsOfClasses: [NSDate.self], forKey: "mixedDict") == nil, "5c.disallowed")
  check(try makeDecoder(from: data, secure: true).decodeDictionary(withKeysOfClasses: [NSString.self], objectsOfClasses: [NSString.self], forKey: "notCollection") == nil, "5d.notCollection")

  // macOS 26.7.3 checks the decoded keys and values against the union of both class sets, so a value of a class
  // that is allowed only for keys, and a key of a class allowed only for values, are decoded.
  check(try makeDecoder(from: data, secure: true).decodeDictionary(withKeysOfClasses: [NSString.self], objectsOfClasses: [NSDate.self], forKey: "stringStringDict")?.count == 1, "5e.valueUsingKeyClass")
  check(try makeDecoder(from: data, secure: true).decodeDictionary(withKeysOfClasses: [NSString.self], objectsOfClasses: [NSDate.self], forKey: "dateDateDict")?.count == 1, "5f.keyUsingObjectClass")

  // On macOS the plural-class-set decodeDictionary raises an Objective-C exception on a coder that does not require
  // secure coding; a Swift test cannot catch it, so that case is not pinned here.
}

if failures > 0 {
  fputs("NSCoder collection decoding FAILED (\(failures) failures)\n", stderr)
  exit(1)
}
print("NSCoder collection decoding ALL PASSED")
