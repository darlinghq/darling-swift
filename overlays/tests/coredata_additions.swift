// CoreData overlay: the raw values of NSPersistentStore.StoreType, NSAttributeDescription.AttributeType and
// NSManagedObjectContext.NotificationKey. Needs no store or helper. Exits non-zero on failure.

import Foundation
import CoreData

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	fflush(nil)
	if !ok { failures += 1 }
}

check(NSPersistentStore.StoreType.sqlite.rawValue == NSSQLiteStoreType, "StoreType.sqlite")
check(NSPersistentStore.StoreType.binary.rawValue == NSBinaryStoreType, "StoreType.binary")
check(NSPersistentStore.StoreType.inMemory.rawValue == NSInMemoryStoreType, "StoreType.inMemory")
check(NSPersistentStore.StoreType.xml.rawValue == NSXMLStoreType, "StoreType.xml")
check(NSPersistentStore.StoreType(rawValue: "x") == NSPersistentStore.StoreType(rawValue: "x"), "StoreType equality")

let types: [(NSAttributeDescription.AttributeType, UInt)] = [
	(.undefined, 0), (.integer16, 100), (.integer32, 200), (.integer64, 300), (.decimal, 400), (.double, 500),
	(.float, 600), (.string, 700), (.boolean, 800), (.date, 900), (.binaryData, 1000), (.uuid, 1100), (.uri, 1200),
	(.transformable, 1800), (.objectID, 2000), (.composite, 2100),
]
for (type, raw) in types { check(type.rawValue.rawValue == raw, "AttributeType raw value \(raw)") }

let attribute = NSAttributeDescription()
attribute.type = .string
check(attribute.attributeType() == NSAttributeType(rawValue: 700), "AttributeType setter reaches attributeType")
check(attribute.type == .string, "AttributeType getter")

let keys: [(NSManagedObjectContext.NotificationKey, String)] = [
	(.invalidatedAllObjects, "invalidatedAll"), (.insertedObjects, "inserted"), (.updatedObjects, "updated"),
	(.deletedObjects, "deleted"), (.refreshedObjects, "refreshed"), (.invalidatedObjects, "invalidated"),
	(.insertedObjectIDs, "inserted_objectIDs"), (.updatedObjectIDs, "updated_objectIDs"),
	(.deletedObjectIDs, "deleted_objectIDs"), (.refreshedObjectIDs, "refreshed_objectIDs"),
	(.invalidatedObjectIDs, "invalidated_objectIDs"),
]
for (key, raw) in keys { check(key.rawValue == raw, "NotificationKey \(raw)") }

exit(failures == 0 ? 0 : 1)
