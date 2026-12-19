// Swift classes of a CoreData model are named "Module.Class" in the model (as XcodeCloudKit.BuildEntity). On macOS the
// Swift runtime resolves such a name for NSClassFromString through its class-lookup hook; this test prints what each
// lookup gives for a class of module LibfixMod and checks that a model entity naming a Swift NSManagedObject subclass
// makes instances of it. Exits non-zero on failure.
//
// Build with the module name LibfixMod: MODNAME=LibfixMod build-swtest.sh coredata_swift_class

import Foundation
import CoreData
import ObjectiveC

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	fflush(nil)
	if !ok { failures += 1 }
}

@objc class Probe: NSObject {}
class Item: NSManagedObject {}

let qualified = "LibfixMod.Probe"
let fromString: AnyClass? = NSClassFromString(qualified)
let fromGet: AnyClass? = objc_getClass(qualified) as? AnyClass
let fromLookUp: AnyClass? = objc_lookUpClass(qualified) 
print("runtime name of Probe: \(String(cString: class_getName(Probe.self)))")
print("NSClassFromString(\(qualified)) = \(String(describing: fromString))")
print("objc_getClass(\(qualified)) = \(String(describing: fromGet))")
print("objc_lookUpClass(\(qualified)) = \(String(describing: fromLookUp))")
check(fromString == Probe.self, "NSClassFromString resolves Module.Class")
check(fromGet == Probe.self, "objc_getClass resolves Module.Class")
check(fromLookUp == Probe.self, "objc_lookUpClass resolves Module.Class")

let entity = NSEntityDescription()
entity.setName("Thing")
entity.setManagedObjectClassName("LibfixMod.Item")
let model = NSManagedObjectModel()
model.setEntities([entity])
let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)!
do {
	_ = try coordinator.addPersistentStore(withType: NSInMemoryStoreType, configuration: nil, url: nil, options: nil)
} catch {
	check(false, "in-memory store added: \(error)")
}
let context = NSManagedObjectContext()
context.setPersistentStoreCoordinator(coordinator)
let object = NSEntityDescription.insertNewObjectForEntity(forName: "Thing", in: context)!
print("insertNewObject gave \(type(of: object))")
check(object is Item, "insertNewObject returns an instance of the Swift subclass")

exit(failures == 0 ? 0 : 1)
