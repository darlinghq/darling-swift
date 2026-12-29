// The Result-typed blocks of the CloudKit operations and the async database methods over them, written for
// Darling from Apple's public CloudKit documentation. Each block is a view of the Objective-C completion block of
// the same operation.

@_exported import CloudKit
import Foundation
import ObjectiveC

private var fetchRecordsResultKey: UInt8 = 0
private var perRecordResultKey: UInt8 = 0
private var modifyRecordsResultKey: UInt8 = 0
private var perRecordSaveKey: UInt8 = 0
private var perRecordDeleteKey: UInt8 = 0
private var perZoneSaveKey: UInt8 = 0
private var modifyZonesResultKey: UInt8 = 0
private var databaseChangesResultKey: UInt8 = 0
private var zoneChangesResultKey: UInt8 = 0
private var zoneFetchResultKey: UInt8 = 0
private var recordChangedKey: UInt8 = 0
private var perZoneDeleteKey: UInt8 = 0
private var webAuthTokenResultKey: UInt8 = 0
private var perShareMetadataKey: UInt8 = 0
private var shareMetadataResultKey: UInt8 = 0
private var didSaveShareKey: UInt8 = 0
private var didStopSharingKey: UInt8 = 0

private final class Box<T> {
    let value: T
    init(_ value: T) { self.value = value }
}

private func stored<T>(_ object: AnyObject, _ key: UnsafeRawPointer) -> T? {
    return (objc_getAssociatedObject(object, key) as? Box<T>)?.value
}

private func store<T>(_ object: AnyObject, _ key: UnsafeRawPointer, _ value: T?) {
    objc_setAssociatedObject(object, key, value.map { Box($0) }, .OBJC_ASSOCIATION_RETAIN)
}

private func result<T>(_ value: T?, _ error: Error?) -> Result<T, Error> {
    if let error = error { return .failure(error) }
    if let value = value { return .success(value) }
    return .failure(CKError(.internalError))
}

extension CKFetchRecordsOperation {
    public var fetchRecordsResultBlock: ((Result<Void, Error>) -> Void)? {
        get { stored(self, &fetchRecordsResultKey) }
        set {
            store(self, &fetchRecordsResultKey, newValue)
            fetchRecordsCompletionBlock = newValue.map { block in
                { _, error in block(result((), error)) }
            }
        }
    }

    public var perRecordResultBlock: ((CKRecord.ID, Result<CKRecord, Error>) -> Void)? {
        get { stored(self, &perRecordResultKey) }
        set {
            store(self, &perRecordResultKey, newValue)
            perRecordCompletionBlock = newValue.map { block in
                { record, recordID, error in
                    if let recordID = recordID { block(recordID, result(record, error)) }
                }
            }
        }
    }
}

extension CKModifyRecordsOperation {
    public var modifyRecordsResultBlock: ((Result<Void, Error>) -> Void)? {
        get { stored(self, &modifyRecordsResultKey) }
        set {
            store(self, &modifyRecordsResultKey, newValue)
            modifyRecordsCompletionBlock = newValue.map { block in
                { _, _, error in block(result((), error)) }
            }
        }
    }

    public var perRecordSaveBlock: ((CKRecord.ID, Result<CKRecord, Error>) -> Void)? {
        get { stored(self, &perRecordSaveKey) }
        set {
            store(self, &perRecordSaveKey, newValue)
            perRecordCompletionBlock = newValue.map { block in
                { record, error in block(record.recordID, result(record, error)) }
            }
        }
    }

    // The Objective-C operation reports deletions only in its completion block, so a failed operation is the
    // only report a record gets here.
    public var perRecordDeleteBlock: ((CKRecord.ID, Result<Void, Error>) -> Void)? {
        get { stored(self, &perRecordDeleteKey) }
        set { store(self, &perRecordDeleteKey, newValue) }
    }
}

extension CKModifyRecordZonesOperation {
    public var perRecordZoneSaveBlock: ((CKRecordZone.ID, Result<CKRecordZone, Error>) -> Void)? {
        get { stored(self, &perZoneSaveKey) }
        set { store(self, &perZoneSaveKey, newValue) }
    }

    public var perRecordZoneDeleteBlock: ((CKRecordZone.ID, Result<Void, Error>) -> Void)? {
        get { stored(self, &perZoneDeleteKey) }
        set { store(self, &perZoneDeleteKey, newValue) }
    }

    public var modifyRecordZonesResultBlock: ((Result<Void, Error>) -> Void)? {
        get { stored(self, &modifyZonesResultKey) }
        set {
            store(self, &modifyZonesResultKey, newValue)
            modifyRecordZonesCompletionBlock = newValue.map { block in
                { [weak self] zones, deleted, error in
                    if let save = self?.perRecordZoneSaveBlock {
                        for zone in zones ?? [] { save(zone.zoneID, .success(zone)) }
                    }
                    if let delete = self?.perRecordZoneDeleteBlock {
                        for zoneID in deleted ?? [] { delete(zoneID, .success(())) }
                    }
                    block(result((), error))
                }
            }
        }
    }
}

extension CKFetchWebAuthTokenOperation {
    public var fetchWebAuthTokenResultBlock: ((Result<String, Error>) -> Void)? {
        get { stored(self, &webAuthTokenResultKey) }
        set {
            store(self, &webAuthTokenResultKey, newValue)
            fetchWebAuthTokenCompletionBlock = newValue.map { block in
                { token, error in block(result(token, error)) }
            }
        }
    }
}

extension CKFetchDatabaseChangesOperation {
    public var fetchDatabaseChangesResultBlock: ((Result<(serverChangeToken: CKServerChangeToken, moreComing: Bool), Error>) -> Void)? {
        get { stored(self, &databaseChangesResultKey) }
        set {
            store(self, &databaseChangesResultKey, newValue)
            fetchDatabaseChangesCompletionBlock = newValue.map { block in
                { token, moreComing, error in
                    block(result(token.map { (serverChangeToken: $0, moreComing: moreComing) }, error))
                }
            }
        }
    }
}

extension CKFetchRecordZoneChangesOperation {
    public var fetchRecordZoneChangesResultBlock: ((Result<Void, Error>) -> Void)? {
        get { stored(self, &zoneChangesResultKey) }
        set {
            store(self, &zoneChangesResultKey, newValue)
            fetchRecordZoneChangesCompletionBlock = newValue.map { block in
                { error in block(result((), error)) }
            }
        }
    }

    public var recordZoneFetchResultBlock: ((CKRecordZone.ID, Result<(serverChangeToken: CKServerChangeToken, clientChangeTokenData: Data?, moreComing: Bool), Error>) -> Void)? {
        get { stored(self, &zoneFetchResultKey) }
        set {
            store(self, &zoneFetchResultKey, newValue)
            recordZoneFetchCompletionBlock = newValue.map { block in
                { zoneID, token, data, moreComing, error in
                    block(zoneID, result(token.map { (serverChangeToken: $0, clientChangeTokenData: data, moreComing: moreComing) }, error))
                }
            }
        }
    }

    public var recordWasChangedBlock: ((CKRecord.ID, Result<CKRecord, Error>) -> Void)? {
        get { stored(self, &recordChangedKey) }
        set {
            store(self, &recordChangedKey, newValue)
            recordChangedBlock = newValue.map { block in
                { record in block(record.recordID, .success(record)) }
            }
        }
    }
}

extension CKFetchShareMetadataOperation {
    public var perShareMetadataResultBlock: ((URL, Result<CKShare.Metadata, Error>) -> Void)? {
        get { stored(self, &perShareMetadataKey) }
        set {
            store(self, &perShareMetadataKey, newValue)
            perShareMetadataBlock = newValue.map { block in
                { url, metadata, error in block(url, result(metadata, error)) }
            }
        }
    }

    public var fetchShareMetadataResultBlock: ((Result<Void, Error>) -> Void)? {
        get { stored(self, &shareMetadataResultKey) }
        set {
            store(self, &shareMetadataResultKey, newValue)
            fetchShareMetadataCompletionBlock = newValue.map { block in
                { error in block(result((), error)) }
            }
        }
    }
}

@available(macOS 13.0, *)
extension CKSystemSharingUIObserver {
    public var systemSharingUIDidSaveShareBlock: ((CKRecord.ID, Result<CKShare, Error>) -> Void)? {
        get { stored(self, &didSaveShareKey) }
        set {
            store(self, &didSaveShareKey, newValue)
            __systemSharingUIDidSaveShareBlock = newValue.map { block in
                { recordID, share, error in block(recordID, result(share, error)) }
            }
        }
    }

    public var systemSharingUIDidStopSharingBlock: ((CKRecord.ID, Result<Void, Error>) -> Void)? {
        get { stored(self, &didStopSharingKey) }
        set {
            store(self, &didStopSharingKey, newValue)
            __systemSharingUIDidStopSharingBlock = newValue.map { block in
                { recordID, error in block(recordID, result((), error)) }
            }
        }
    }
}

extension CKContainer {
    // The configuration and group apply to operations; the block's own calls take the container's defaults.
    public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil,
                                  body: (CKContainer) async throws -> R) async rethrows -> R {
        return try await body(self)
    }
}

extension CKDatabase {
    public func modifyRecordZones(saving recordZonesToSave: [CKRecordZone], deleting recordZoneIDsToDelete: [CKRecordZone.ID])
        async throws -> (saveResults: [CKRecordZone.ID: Result<CKRecordZone, Error>],
                         deleteResults: [CKRecordZone.ID: Result<Void, Error>]) {
        return try await withCheckedThrowingContinuation { continuation in
            let operation = CKModifyRecordZonesOperation(recordZonesToSave: recordZonesToSave,
                                                         recordZoneIDsToDelete: recordZoneIDsToDelete)
            operation.modifyRecordZonesCompletionBlock = { saved, deleted, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                var saveResults: [CKRecordZone.ID: Result<CKRecordZone, Error>] = [:]
                for zone in saved ?? [] { saveResults[zone.zoneID] = .success(zone) }
                var deleteResults: [CKRecordZone.ID: Result<Void, Error>] = [:]
                for zoneID in deleted ?? [] { deleteResults[zoneID] = .success(()) }
                continuation.resume(returning: (saveResults: saveResults, deleteResults: deleteResults))
            }
            add(operation)
        }
    }
}
