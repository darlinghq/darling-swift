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
    public struct StoreType: Hashable, Sendable, RawRepresentable {
        public var rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static var sqlite: StoreType { StoreType(rawValue: NSSQLiteStoreType) }
        public static var binary: StoreType { StoreType(rawValue: NSBinaryStoreType) }
        public static var inMemory: StoreType { StoreType(rawValue: NSInMemoryStoreType) }
    }
}

extension NSAttributeDescription {
    public struct AttributeType: Hashable, Sendable, RawRepresentable {
        public var rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static var undefined: AttributeType { AttributeType(rawValue: 0) }
        public static var integer16: AttributeType { AttributeType(rawValue: 100) }
        public static var integer32: AttributeType { AttributeType(rawValue: 200) }
        public static var integer64: AttributeType { AttributeType(rawValue: 300) }
        public static var decimal: AttributeType { AttributeType(rawValue: 400) }
        public static var double: AttributeType { AttributeType(rawValue: 500) }
        public static var float: AttributeType { AttributeType(rawValue: 600) }
        public static var string: AttributeType { AttributeType(rawValue: 700) }
        public static var boolean: AttributeType { AttributeType(rawValue: 800) }
        public static var date: AttributeType { AttributeType(rawValue: 900) }
        public static var binaryData: AttributeType { AttributeType(rawValue: 1000) }
        public static var uuid: AttributeType { AttributeType(rawValue: 1100) }
        public static var uri: AttributeType { AttributeType(rawValue: 1200) }
        public static var transformable: AttributeType { AttributeType(rawValue: 1800) }
        public static var objectID: AttributeType { AttributeType(rawValue: 2000) }
    }
}

extension NSExpressionDescription {
    public var resultType: NSAttributeDescription.AttributeType {
        get { NSAttributeDescription.AttributeType(rawValue: UInt(expressionResultType.rawValue)) }
        set { expressionResultType = NSAttributeType(rawValue: UInt32(newValue.rawValue)) }
    }
}

// MARK: context notifications

extension NSManagedObjectContext {
    public enum NotificationKey: String {
        case insertedObjects = "inserted"
        case updatedObjects = "updated"
        case deletedObjects = "deleted"
        case insertedObjectIDs = "inserted_objectIDs"
        case updatedObjectIDs = "updated_objectIDs"
        case deletedObjectIDs = "deleted_objectIDs"
    }

    public static var didSaveObjectsNotification: Notification.Name { .NSManagedObjectContextDidSave }
    public static var didSaveObjectIDsNotification: Notification.Name {
        .NSManagedObjectContextDidSaveObjectIDs
    }
    public static var didMergeChangesObjectIDsNotification: Notification.Name {
        .NSManagedObjectContextDidMergeChangesObjectIDs
    }
}

// MARK: containers

extension NSPersistentContainer {
    public static var defaultDirectoryURL: URL { return defaultDirectoryURL() }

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
                if !handler(manager, stage, &error), let error { throw error }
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
                if !handler(manager, stage, &error), let error { throw error }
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
        if !DarlingCoreDataDestroyStore(self, url, type.rawValue, options, &error), let error { throw error }
    }

    public func replacePersistentStore(
        at destinationURL: URL, destinationOptions: [AnyHashable: Any]? = nil, withPersistentStoreFrom sourceURL: URL,
        sourceOptions: [AnyHashable: Any]? = nil, type: NSPersistentStore.StoreType
    ) throws {
        var error: NSError?
        if !DarlingCoreDataReplaceStore(self, destinationURL, destinationOptions, sourceURL, sourceOptions, type.rawValue, &error),
            let error { throw error }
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
