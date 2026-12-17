import Foundation

let archiver = NSKeyedArchiver(requiringSecureCoding: true)
let dates = [NSDate(timeIntervalSinceReferenceDate: 123), NSDate(timeIntervalSinceReferenceDate: 456)]
archiver.encode(dates, forKey: "dates")
archiver.encode([NSDate](), forKey: "empty")
archiver.encode(NSDictionary(object: dates[0], forKey: NSString(string: "date")), forKey: "dictionary")
archiver.finishEncoding()

func decoder() throws -> NSKeyedUnarchiver {
    try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
}

let valid = try decoder()
precondition(valid.decodeArrayOfObjects(ofClass: NSDate.self, forKey: "dates") == dates)
precondition(valid.decodeArrayOfObjects(ofClass: NSDate.self, forKey: "empty")?.isEmpty == true)
valid.finishDecoding()

let wrongCollection = try decoder()
precondition(wrongCollection.decodeArrayOfObjects(ofClass: NSDate.self, forKey: "dictionary") == nil)
wrongCollection.finishDecoding()

let missing = try decoder()
precondition(missing.decodeArrayOfObjects(ofClass: NSDate.self, forKey: "absent") == nil)
missing.finishDecoding()

let root = NSDictionary(object: dates[0], forKey: NSString(string: "date"))
let rootData = try NSKeyedArchiver.archivedData(withRootObject: root, requiringSecureCoding: false)
let result = try NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(rootData) as? NSDictionary
precondition(result?.isEqual(root) == true)

let otherKey = NSKeyedArchiver(requiringSecureCoding: false)
otherKey.encode(dates[0], forKey: "other")
otherKey.finishEncoding()
let ordinaryPlist = try PropertyListSerialization.data(fromPropertyList: ["key": "value"], format: .binary, options: 0)
for data in [Data(), Data([0, 1, 2]), ordinaryPlist, Data("bplist00".utf8), otherKey.encodedData] {
    let result: Any? = try NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data)
    precondition(result == nil)
}

print("PASS keyed decoding array, root and unreadable-archive controls")
