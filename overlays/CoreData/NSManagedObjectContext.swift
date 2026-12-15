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

// performAndWait(_:) and perform(schedule:_:) are written from Apple's public documentation of
// NSManagedObjectContext (not from Apple code); the mangled names of the symbols come from the importers of the
// macOS CoreData framework. The sync helper follows the pattern of Dispatch/Queue.swift.
extension NSManagedObjectContext {
    public enum ScheduledTaskType {
        // runs at once when called on the context's queue, otherwise as enqueued; the async perform has no
        // caller on the queue, so both cases enqueue (INFERRED)
        case immediate
        case enqueued
    }

    public func performAndWait<T>(_ block: () throws -> T) rethrows -> T {
        return try _performAndWaitHelper(execute: block, rescue: { throw $0 })
    }

    private func _performAndWaitHelper<T>(
        execute work: () throws -> T, rescue: (Error) throws -> T
    ) rethrows -> T {
        var result: T?
        var error: Error?
        withoutActuallyEscaping(work) { escapable in
            DarlingCoreDataPerformAndWait(self) {
                do { result = try escapable() } catch let e { error = e }
            }
        }
        if let e = error {
            return try rescue(e)
        }
        return result!
    }

    public func perform<T>(
        schedule: ScheduledTaskType = .immediate, _ block: @escaping () throws -> T
    ) async rethrows -> T {
        return try await _performHelper(execute: block, rescue: { throw $0 })
    }

    private func _performHelper<T>(
        execute work: @escaping () throws -> T, rescue: (Error) throws -> T
    ) async rethrows -> T {
        let outcome: Result<T, Error> = await withCheckedContinuation { continuation in
            DarlingCoreDataPerform(self) {
                continuation.resume(returning: Result { try work() })
            }
        }
        switch outcome {
        case .success(let value): return value
        case .failure(let e): return try rescue(e)
        }
    }
}
