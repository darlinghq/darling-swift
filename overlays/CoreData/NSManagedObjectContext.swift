//===----------------------------------------------------------------------===//
// This source file is part of the Swift.org open source project
// Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
// See https://swift.org/LICENSE.txt and https://swift.org/CONTRIBUTORS.txt
// Adapted fetch-only from swiftlang/swift ba33f9e0b772015326bdecc0d597b2ac9fc61717
// stdlib/public/SDK/CoreData/NSManagedObjectContext.swift.
//===----------------------------------------------------------------------===//
@_exported import CoreData
import Foundation
import _SwiftCoreDataOverlayShims

extension NSManagedObjectContext {
    public func fetch<T>(_ request: NSFetchRequest<T>) throws -> [T]
        where T: NSFetchRequestResult {
        var error: NSError?
        let values = DarlingCoreDataExecuteFetch(self, request, &error)
        guard let values else {
            if let error { throw error }
            preconditionFailure("CoreData fetch returned neither results nor an error")
        }
        return values as! [T]
    }

    public func count<T>(for request: NSFetchRequest<T>) throws -> Int
        where T: NSFetchRequestResult {
        var error: NSError?
        let count = DarlingCoreDataCount(self, request, &error)
        if let error { throw error }
        return Int(count)
    }
}

// The block-based and notification-key API of NSManagedObjectContext, written for Darling from Apple's public
// CoreData documentation.
extension NSManagedObjectContext {
    public enum NotificationKey: String {
        case sourceContext = "NSManagedObjectContext"
        case queryGeneration = "newQueryGeneration"
        case invalidatedAllObjects = "invalidatedAll"
        case insertedObjects = "inserted"
        case updatedObjects = "updated"
        case deletedObjects = "deleted"
        case refreshedObjects = "refreshed"
        case invalidatedObjects = "invalidated"
        case insertedObjectIDs = "inserted_objectIDs"
        case updatedObjectIDs = "updated_objectIDs"
        case deletedObjectIDs = "deleted_objectIDs"
        case refreshedObjectIDs = "refreshed_objectIDs"
        case invalidatedObjectIDs = "invalidated_objectIDs"
    }

    public enum ScheduledTaskType {
        case immediate
        case enqueued
    }

    public func performAndWait<T>(_ block: () throws -> T) rethrows -> T {
        return try performAndWaitRescuing(block, { try _rethrow($0) })
    }

    // Result cannot be unwrapped in a rethrows function; the rethrows of this one lets it pass the error on.
    private func performAndWaitRescuing<T>(_ block: () throws -> T,
                                           _ rescue: (Error) throws -> T) rethrows -> T {
        var result: Result<T, Error>?
        DarlingCoreDataPerformAndWait(self, { result = Result(catching: block) })
        switch result! {
        case .success(let value): return value
        case .failure(let error): return try rescue(error)
        }
    }

    public func perform<T>(schedule: ScheduledTaskType = .immediate, _ block: @escaping () throws -> T) async rethrows -> T {
        return try await performRescuing(block, { try _rethrow($0) })
    }

    private func performRescuing<T>(_ block: @escaping () throws -> T,
                                    _ rescue: (Error) throws -> T) async rethrows -> T {
        // .immediate would run at once when the caller is already on the context's queue; both schedules go
        // through -performBlock: here, which is correct for either.
        let result: Result<T, Error> = await withCheckedContinuation { continuation in
            DarlingCoreDataPerform(self, { continuation.resume(returning: Result(catching: block)) })
        }
        switch result {
        case .success(let value): return value
        case .failure(let error): return try rescue(error)
        }
    }
}

private func _rethrow(_ error: Error) throws -> Never {
    throw error
}
