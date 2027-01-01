// NSManagedObject's ObservableObject conformance, written for Darling from behaviour measured on macOS 26.7.3 with the
// public API: the publisher is made once per object, does not retain it, and fires when the context processes the
// object's changes, not at -willChangeValueForKey:.

import Combine
@_exported import CoreData
import Foundation
import ObjectiveC

private var publisherKey: UInt8 = 0

private let observeContextChanges: Void = {
    _ = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: nil,
                                               queue: nil) { notification in
        for key in [NSInsertedObjectsKey, NSUpdatedObjectsKey, NSDeletedObjectsKey, NSRefreshedObjectsKey] {
            for case let object as NSManagedObject in notification.userInfo?[key] as? NSSet ?? NSSet() {
                object.sendObjectWillChange()
            }
        }
    }
}()

extension NSManagedObject: ObservableObject {
    public var objectWillChange: ObservableObjectPublisher {
        _ = observeContextChanges
        objc_sync_enter(self)
        defer { objc_sync_exit(self) }
        if let publisher = objc_getAssociatedObject(self, &publisherKey) as? ObservableObjectPublisher {
            return publisher
        }
        let publisher = ObservableObjectPublisher()
        objc_setAssociatedObject(self, &publisherKey, publisher, .OBJC_ASSOCIATION_RETAIN)
        return publisher
    }

    // Also called by -[NSManagedObjectContext rollback], which posts no change notification in Darling.
    @objc(_darlingSendObjectWillChange) fileprivate func sendObjectWillChange() {
        (objc_getAssociatedObject(self, &publisherKey) as? ObservableObjectPublisher)?.send()
    }
}
