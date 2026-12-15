// The Swift side of CoreData additions that macOS CoreData has and Darling lacked: the typed store and attribute
// types, the context notification keys, the async performBackgroundTask, the staged-migration initialisers and handler
// properties, and a few coordinator methods. Written from Apple's public documentation of these APIs (no Apple code);
// the mangled names are the ones the cache's clients import (libfix census of CoreData). Where the stores cannot do
// what is asked (a migration, a store without files) the methods throw instead of pretending.
@_exported import CoreData
import Foundation
import _SwiftCoreDataOverlayShims

// MARK: store and attribute types

extension NSPersistentStore {
    public struct StoreType: Hashable, Equatable, RawRepresentable {
        public var rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public typealias RawValue = String
    }
}

extension NSPersistentStore.StoreType {
    public static let sqlite = NSPersistentStore.StoreType(rawValue: NSSQLiteStoreType)
    public static let binary = NSPersistentStore.StoreType(rawValue: NSBinaryStoreType)
    public static let inMemory = NSPersistentStore.StoreType(rawValue: NSInMemoryStoreType)
    public static let xml = NSPersistentStore.StoreType(rawValue: NSXMLStoreType)
}

extension NSAttributeDescription {
    public struct AttributeType: Hashable, Equatable, RawRepresentable {
        public var rawValue: NSAttributeType
        public init(rawValue: NSAttributeType) { self.rawValue = rawValue }
        public typealias RawValue = NSAttributeType
    }

    public var type: AttributeType {
        get { AttributeType(rawValue: attributeType()) }
        set { setAttributeType(newValue.rawValue) }
    }
}

extension NSAttributeDescription.AttributeType {
    public static let undefined = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 0))
    public static let integer16 = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 100))
    public static let integer32 = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 200))
    public static let integer64 = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 300))
    public static let decimal = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 400))
    public static let double = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 500))
    public static let float = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 600))
    public static let string = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 700))
    public static let boolean = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 800))
    public static let date = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 900))
    public static let binaryData = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 1000))
    public static let uuid = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 1100))
    public static let uri = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 1200))
    public static let transformable = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 1800))
    public static let objectID = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 2000))
    public static let composite = NSAttributeDescription.AttributeType(rawValue: NSAttributeType(rawValue: 2100))
}

extension NSExpressionDescription {
    public var resultType: NSAttributeDescription.AttributeType {
        get { NSAttributeDescription.AttributeType(rawValue: expressionResultType) }
        set { expressionResultType = newValue.rawValue }
    }
}

// MARK: context notifications

extension NSManagedObjectContext {
    // The raw values are the keys of the userInfo of the notifications. INFERRED for queryGeneration and the
    // refreshed/invalidated cases (the NS...Key constants' documented values); the others are the documented ones.
    public enum NotificationKey: String {
        case queryGeneration = "NSManagedObjectContextQueryGenerationKey"  // INFERRED raw value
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

    public static let willSaveObjectsNotification: Notification.Name = .NSManagedObjectContextWillSave
    public static let didChangeObjectsNotification: Notification.Name = .NSManagedObjectContextObjectsDidChange
    public static let didSaveObjectsNotification: Notification.Name = .NSManagedObjectContextDidSave
    public static let didSaveObjectIDsNotification: Notification.Name = .NSManagedObjectContextDidSaveObjectIDs
    public static let didMergeChangesObjectIDsNotification: Notification.Name = .NSManagedObjectContextDidMergeChangesObjectIDs
}

// MARK: containers

extension NSPersistentContainer {
    public class var defaultDirectoryURL: URL { return defaultDirectoryURL() }

    public func performBackgroundTask<T>(_ block: @escaping (NSManagedObjectContext) throws -> T) async rethrows -> T {
        return try await _backgroundHelper(execute: block, rescue: { throw $0 })
    }

    private func _backgroundHelper<T>(
        execute work: @escaping (NSManagedObjectContext) throws -> T, rescue: (Error) throws -> T
    ) async rethrows -> T {
        let context = newBackgroundContext()!
        let outcome: Result<T, Error> = await withCheckedContinuation { continuation in
            DarlingCoreDataPerform(context) {
                continuation.resume(returning: Result { try work(context) })
            }
        }
        switch outcome {
        case .success(let value): return value
        case .failure(let e): return try rescue(e)
        }
    }
}

// MARK: staged migration

extension NSStagedMigrationManager {
    public convenience init(_ stages: [NSMigrationStage]) {
        self.init(__migrationStages: stages)
    }
}

extension NSLightweightMigrationStage {
    public convenience init(_ versionChecksums: [String]) {
        self.init(__versionChecksums: versionChecksums)
    }
}

extension NSCustomMigrationStage {
    public convenience init(migratingFrom currentModel: NSManagedObjectModelReference, to nextModel: NSManagedObjectModelReference) {
        self.init(migratingFromModel: currentModel, toModel: nextModel)
    }

    public var willMigrateHandler: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)? {
        get {
            guard let handler = __willMigrateHandler else { return nil }
            return { manager, stage in
                var error: NSError?
                if !handler(manager, stage, &error) { throw error ?? CocoaError(.coreData) }
            }
        }
        set {
            guard let newValue else { __willMigrateHandler = nil; return }
            __willMigrateHandler = { manager, stage, errorPointer in
                do { try newValue(manager!, stage!); return true } catch let e {
                    errorPointer?.pointee = e as NSError
                    return false
                }
            }
        }
    }

    public var didMigrateHandler: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)? {
        get {
            guard let handler = __didMigrateHandler else { return nil }
            return { manager, stage in
                var error: NSError?
                if !handler(manager, stage, &error) { throw error ?? CocoaError(.coreData) }
            }
        }
        set {
            guard let newValue else { __didMigrateHandler = nil; return }
            __didMigrateHandler = { manager, stage, errorPointer in
                do { try newValue(manager!, stage!); return true } catch let e {
                    errorPointer?.pointee = e as NSError
                    return false
                }
            }
        }
    }
}

extension NSMigrationManager {
    public func migrateStore(
        from sourceURL: URL, type sStoreType: NSPersistentStore.StoreType, options sOptions: [AnyHashable: Any]?,
        mapping: NSMappingModel, to dURL: URL, type dStoreType: NSPersistentStore.StoreType, options dOptions: [AnyHashable: Any]?
    ) throws {
        try migrateStore(from: sourceURL, type: sStoreType.rawValue, options: sOptions, with: mapping,
                         toDestinationURL: dURL, destinationType: dStoreType.rawValue, destinationOptions: dOptions)
    }
}

// MARK: coordinator

extension NSPersistentStoreCoordinator {
    public func destroyPersistentStore(at url: URL, type: NSPersistentStore.StoreType, options: [AnyHashable: Any]? = nil) throws {
        var error: NSError?
        if !DarlingCoreDataDestroyStore(self, url, type.rawValue, options, &error) { throw error ?? CocoaError(.coreData) }
    }

    public func replacePersistentStore(
        at destinationURL: URL, destinationOptions: [AnyHashable: Any]? = nil, withPersistentStoreFrom sourceURL: URL,
        sourceOptions: [AnyHashable: Any]? = nil, type: NSPersistentStore.StoreType
    ) throws {
        var error: NSError?
        if !DarlingCoreDataReplaceStore(self, destinationURL, destinationOptions, sourceURL, sourceOptions, type.rawValue, &error) {
            throw error ?? CocoaError(.coreData)
        }
    }

    public class func metadataForPersistentStore(
        type: NSPersistentStore.StoreType, at url: URL, options: [AnyHashable: Any]? = nil
    ) throws -> [String: Any] {
        var error: NSError?
        guard let metadata = DarlingCoreDataStoreMetadata(type.rawValue, url, &error) else {
            throw error ?? CocoaError(.coreData)
        }
        return metadata as! [String: Any]
    }

    public func managedObjectID(for uriString: String) -> NSManagedObjectID? {
        guard let url = URL(string: uriString) else { return nil }
        return managedObjectID(forURIRepresentation: url)
    }

    public func register<T: Codable>(_ type: T.Type, forName name: String) {
        DarlingCoreDataRegisterTransformer(name, { value in
            guard let value = value as? T else { return nil }
            return try? JSONEncoder().encode(value) as NSData
        }, { value in
            guard let data = value as? Data else { return nil }
            return try? JSONDecoder().decode(T.self, from: data) as AnyObject
        })
    }
}
