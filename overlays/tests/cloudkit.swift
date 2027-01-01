// The CloudKit overlay under Darling: record values, errors, identifiers and completion blocks. Nothing here talks to
// a server or needs an account.
import CloudKit
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let record = CKRecord(recordType: "Probe", recordID: CKRecord.ID(recordName: "one"))
check(record.recordType == "Probe", "init(recordType:recordID:) and recordType")
check(record.recordID.recordName == "one", "CKRecord.ID(recordName:)")
check(record.recordID.zoneID.zoneName == CKRecordZone.ID.defaultZoneName, "default zone name")
check(record.recordID.zoneID == CKRecordZone.ID.default, "CKRecordZone.ID.default")

func roundTrip<T: CKRecordValueProtocol & Equatable>(_ value: T, _ label: String) {
    record["v"] = value
    let back: T? = record["v"]
    check(back == value, "typed subscript \(label)")
}
roundTrip("text", "String")
roundTrip(true, "Bool")
roundTrip(Int.min, "Int.min")
roundTrip(UInt.max, "UInt.max")
roundTrip(Int8.min, "Int8.min")
roundTrip(UInt8.max, "UInt8.max")
roundTrip(Int16.min, "Int16.min")
roundTrip(UInt16.max, "UInt16.max")
roundTrip(Int32.min, "Int32.min")
roundTrip(UInt32.max, "UInt32.max")
roundTrip(Int64.min, "Int64.min")
roundTrip(UInt64.max, "UInt64.max")
roundTrip(Float(1.5), "Float")
roundTrip(Double.pi, "Double")
roundTrip(Date(timeIntervalSinceReferenceDate: 100), "Date")
roundTrip(Data([0, 1, 255]), "Data")
roundTrip([1, 2, 3], "[Int]")
roundTrip(["a", "b"], "[String]")

// Without a requested type, numbers come back as Int64 or Double and arrays element by element.
record["n"] = Int16(-7)
let integer: CKRecordValueProtocol? = record["n"]
check(integer as? Int64 == -7, "untyped integer is Int64")
record["n"] = 2.5
let floating: CKRecordValueProtocol? = record["n"]
check(floating as? Double == 2.5, "untyped floating point number is Double")
for limit in [Int64.min, Int64.max] {
    record["n"] = limit
    let wide: CKRecordValueProtocol? = record["n"]
    check(wide as? Int64 == limit, "untyped \(limit) keeps 64 bits")
}
record["n"] = [4, 5]
let array: CKRecordValueProtocol? = record["n"]
check((array as? [CKRecordValueProtocol])?.compactMap { $0 as? Int64 } == [4, 5], "untyped array")
check(Set(record.allKeys()) == ["v", "n"], "allKeys")
check(Set(record.map { $0.0 }) == ["v", "n"], "CKRecord is a Sequence of its keys and values")
record["n"] = nil as Int?
check(record.allKeys() == ["v"], "setting nil removes the key")

let reference = CKRecord.Reference(recordID: record.recordID, action: .deleteSelf)
let other = CKRecord(recordType: "Probe")
other["ref"] = reference
let storedReference: CKRecord.Reference? = other["ref"]
check(storedReference == reference, "CKRecord.Reference value")

// CKError accessors over the userInfo keys.
let error = CKError(.partialFailure, userInfo: [
    CKPartialErrorsByItemIDKey: ["one": NSError(domain: CKErrorDomain, code: CKError.Code.unknownItem.rawValue)],
    CKRecordChangedErrorAncestorRecordKey: record,
    CKRecordChangedErrorServerRecordKey: other,
    CKRecordChangedErrorClientRecordKey: record,
    CKErrorRetryAfterKey: 1.5,
])
check(error.partialErrorsByItemID?.count == 1, "partialErrorsByItemID")
check(error.ancestorRecord === record, "ancestorRecord")
check(error.serverRecord === other, "serverRecord")
check(error.clientRecord === record, "clientRecord")
check(error.retryAfterSeconds == 1.5, "retryAfterSeconds")

// The two completion blocks whose Objective-C type has NSError: set from Swift, read back and called.
var received: [Error?] = []
let subscription = CKDatabaseSubscription(subscriptionID: "s")
var fetched: [CKSubscription.ID: CKSubscription]?
var saved: [CKSubscription]?
var deleted: [CKSubscription.ID]?
let fetch = CKFetchSubscriptionsOperation(subscriptionIDs: ["s"])
check(fetch.subscriptionIDs == ["s"], "CKFetchSubscriptionsOperation(subscriptionIDs:)")
check(fetch.fetchSubscriptionCompletionBlock == nil, "no fetch completion block at first")
fetch.fetchSubscriptionCompletionBlock = { subscriptions, error in
    fetched = subscriptions
    received.append(error)
}
fetch.fetchSubscriptionCompletionBlock?(["s": subscription], error)
check(fetched?.count == 1 && fetched?["s"] === subscription, "fetch completion block passes the dictionary")
let modify = CKModifySubscriptionsOperation(subscriptionsToSave: nil, subscriptionIDsToDelete: ["s"])
check(modify.subscriptionIDsToDelete == ["s"], "subscriptionIDsToDelete")
check(modify.modifySubscriptionsCompletionBlock == nil, "no modify completion block at first")
modify.modifySubscriptionsCompletionBlock = { subscriptions, ids, error in
    saved = subscriptions
    deleted = ids
    received.append(error)
}
modify.modifySubscriptionsCompletionBlock?([subscription], ["gone"], error)
check(saved?.count == 1 && saved?.first === subscription, "modify completion block passes the subscriptions")
check(deleted == ["gone"], "modify completion block passes the deleted IDs")
modify.modifySubscriptionsCompletionBlock?(nil, nil, nil)
check(received.count == 3, "completion blocks were called")
check(received.prefix(2).allSatisfy { ($0 as? CKError)?.code == .partialFailure }, "completion blocks pass the error")
check(received.last.map { $0 == nil } == true, "completion block passes a nil error")

// The Result forms of the blocks for share metadata and the sharing UI.
func code<T>(_ result: Result<T, Error>?) -> CKError.Code? {
    if case .failure(let error)? = result { return (error as? CKError)?.code }
    return nil
}
func succeeded<T>(_ result: Result<T, Error>?) -> Bool {
    if case .success? = result { return true }
    return false
}
let shareURL = URL(string: "https://example.org/share")!
let fetchMetadata = CKFetchShareMetadataOperation()
var oneMetadata: (URL, Result<CKShare.Metadata, Error>)?
var allMetadata: Result<Void, Error>?
fetchMetadata.perShareMetadataResultBlock = { oneMetadata = ($0, $1) }
fetchMetadata.fetchShareMetadataResultBlock = { allMetadata = $0 }
fetchMetadata.perShareMetadataBlock?(shareURL, nil, error as NSError)
check(oneMetadata?.0 == shareURL && code(oneMetadata?.1) == .partialFailure, "perShareMetadataResultBlock")
fetchMetadata.fetchShareMetadataCompletionBlock?(nil)
check(succeeded(allMetadata), "fetchShareMetadataResultBlock without an error")
fetchMetadata.fetchShareMetadataCompletionBlock?(error as NSError)
check(code(allMetadata) == .partialFailure, "fetchShareMetadataResultBlock with an error")
fetchMetadata.perShareMetadataResultBlock = nil
fetchMetadata.fetchShareMetadataResultBlock = nil
check(fetchMetadata.perShareMetadataBlock == nil && fetchMetadata.fetchShareMetadataCompletionBlock == nil,
      "the metadata blocks are removed")

let observer = CKSystemSharingUIObserver(container: CKContainer(identifier: "iCloud.org.example.probe"))
let share = CKShare(recordZoneID: CKRecordZone.ID(zoneName: "zone", ownerName: CKCurrentUserDefaultName))
var savedShare: (CKRecord.ID, Result<CKShare, Error>)?
var stoppedSharing: (CKRecord.ID, Result<Void, Error>)?
observer.systemSharingUIDidSaveShareBlock = { savedShare = ($0, $1) }
observer.systemSharingUIDidStopSharingBlock = { stoppedSharing = ($0, $1) }
check(observer.systemSharingUIDidSaveShareBlock != nil, "a sharing UI block is read back")
observer.__systemSharingUIDidSaveShareBlock?(share.recordID, share, nil)
check(savedShare?.0 == share.recordID && (try? savedShare?.1.get()) === share, "systemSharingUIDidSaveShareBlock")
observer.__systemSharingUIDidSaveShareBlock?(share.recordID, nil, error as NSError)
check(code(savedShare?.1) == .partialFailure, "systemSharingUIDidSaveShareBlock with an error")
observer.__systemSharingUIDidStopSharingBlock?(share.recordID, nil)
check(stoppedSharing?.0 == share.recordID && succeeded(stoppedSharing?.1), "systemSharingUIDidStopSharingBlock")
observer.__systemSharingUIDidStopSharingBlock?(share.recordID, error as NSError)
check(code(stoppedSharing?.1) == .partialFailure, "systemSharingUIDidStopSharingBlock with an error")
observer.systemSharingUIDidSaveShareBlock = nil
observer.systemSharingUIDidStopSharingBlock = nil
check(observer.__systemSharingUIDidSaveShareBlock == nil && observer.__systemSharingUIDidStopSharingBlock == nil,
      "the sharing UI blocks are removed")

// Default arguments and typealiases.
let info = CKSubscription.NotificationInfo(alertBody: "body", desiredKeys: ["v"], shouldBadge: true)
check(info.alertBody == "body" && info.desiredKeys == ["v"] && info.shouldBadge, "CKSubscription.NotificationInfo")
let query = CKQuery(recordType: "Probe", predicate: NSPredicate(value: true))
check(query.recordType == "Probe", "CKQuery(recordType:predicate:)")
let operation = CKModifyRecordsOperation(recordsToSave: [record])
check(operation.recordsToSave?.count == 1, "CKModifyRecordsOperation(recordsToSave:)")

print(failures == 0 ? "PASS: cloudkit" : "FAIL: cloudkit, \(failures) checks")
exit(failures == 0 ? 0 : 1)
