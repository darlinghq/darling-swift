// Contacts overlay: the CNError userInfo accessors.
// Exits non-zero on failure.

import Contacts
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let error = CNError(.authorizationDenied, userInfo: [
	CNErrorUserInfoAffectedRecordsKey: ["record" as NSString],
	CNErrorUserInfoAffectedRecordIdentifiersKey: ["id-1"],
	CNErrorUserInfoKeyPathsKey: ["givenName"],
])
check(error.affectedRecords?.count == 1, "affectedRecords")
check(error.affectedRecordIdentifiers == ["id-1"], "affectedRecordIdentifiers")
check(error.keyPaths == ["givenName"], "keyPaths")
check(CNError(.recordDoesNotExist).keyPaths == nil, "keyPaths without userInfo")

exit(failures == 0 ? 0 : 1)
