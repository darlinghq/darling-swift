// Copyright (C) 2026 Lubos Dolezel
//
// The record zone calls of the CloudKit overlay without an iCloud account: the call fails with
// CKError.notAuthenticated, and no per-zone block is called.
import CloudKit
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func notAuthenticated(_ error: Error) -> Bool {
    return (error as? CKError)?.code == .notAuthenticated
}

let database = CKContainer(identifier: "iCloud.org.darlinghq.test").privateCloudDatabase
let zoneID = CKRecordZone.ID(zoneName: "zone", ownerName: CKCurrentUserDefaultName)
let queue = OperationQueue()

let modify = CKModifyRecordZonesOperation(recordZonesToSave: nil, recordZoneIDsToDelete: [zoneID])
var deletedZones = 0
var modifyError: Error?
modify.perRecordZoneDeleteBlock = { _, _ in deletedZones += 1 }
modify.modifyRecordZonesResultBlock = { if case .failure(let error) = $0 { modifyError = error } }
check(modify.perRecordZoneDeleteBlock != nil, "the delete block is kept")
queue.addOperations([modify], waitUntilFinished: true)
check(modifyError.map(notAuthenticated) == true && deletedZones == 0, "deleting zones needs an account")

let token = CKFetchWebAuthTokenOperation(apiToken: "token")
check(token.apiToken == "token", "the API token is kept")
var tokenError: Error?
token.fetchWebAuthTokenResultBlock = { if case .failure(let error) = $0 { tokenError = error } }
queue.addOperations([token], waitUntilFinished: true)
check(tokenError.map(notAuthenticated) == true, "a web token needs an account")

let done = DispatchSemaphore(value: 0)
Task.detached {
    do {
        _ = try await database.recordZones(for: [zoneID])
        check(false, "fetching zones should fail")
    } catch {
        check(notAuthenticated(error), "fetching zones needs an account")
    }
    done.signal()
}
check(done.wait(timeout: .now() + 30) == .success, "the async call returns")

print(failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
