// NSManagedObject as a Combine ObservableObject: one publisher per object, which does not retain it, and a send when
// the context processes the object's update, deletion, refresh, rollback or undo. The expectations are what macOS
// 26.7.3 prints for the same calls, except that a rollback sends once here and twice on macOS. The rollback check
// needs cocotron's CoreData to call the overlay from -rollback. Exits non-zero on failure.
//
// Build as tests/coredata_fetch.swift (same helper: coredata_fetch_helper.h and .m, which make the model and store).

import Combine
import CoreData
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	fflush(nil)
	if !ok { failures += 1 }
}

// Not specialised, so that the test imports the conformance itself, as an application that uses it does.
@_optimize(none)
func publisher<T: ObservableObject>(of object: T) -> T.ObjectWillChangePublisher { object.objectWillChange }

let context = DCMakeContext()
DCInsertPerson(context, "Alice", 31)
try! context.save()
let person = try! context.fetch(DCPersonRequest(nil, nil, true, 0))[0]

let first: ObservableObjectPublisher = publisher(of: person)
check(first === person.objectWillChange, "the same publisher on every access")

var sends = 0
let subscription = first.sink { sends += 1 }
func expect(_ count: Int, _ what: String, _ body: () -> Void) {
	sends = 0
	body()
	check(sends == count, "\(what): \(sends) sends, expected \(count)")
}
func process() { context.processPendingChanges() }

expect(0, "setValue before the changes are processed") { person.setValue("Bob", forKey: "name") }
expect(1, "processPendingChanges after setValue") { process() }
expect(1, "setting the same value") { person.setValue("Bob", forKey: "name"); process() }
expect(0, "setPrimitiveValue alone") { person.setPrimitiveValue("Carol", forKey: "name"); process() }
expect(1, "willChange and didChange") {
	person.willChangeValue(forKey: "name")
	person.setPrimitiveValue("Dan", forKey: "name")
	person.didChangeValue(forKey: "name")
	process()
}
expect(0, "save") { try! context.save() }
expect(1, "refresh without merging") { context.refresh(person, mergeChanges: false); process() }
check(first === person.objectWillChange, "the same publisher after the object was refreshed")
expect(0, "firing the fault") { _ = person.value(forKey: "name"); process() }
person.setValue("Eve", forKey: "name")
process()
// macOS sends twice here
expect(1, "rollback of a change") { context.rollback(); process() }
expect(0, "rollback with nothing to undo") { context.rollback(); process() }
let manager = UndoManager()
manager.setGroupsByEvent(false)
context.setUndoManager(manager)
manager.beginUndoGrouping()
person.setValue("Fay", forKey: "name")
process()
manager.endUndoGrouping()
expect(1, "undo back to the saved value") { context.undo(); process() }
context.setUndoManager(nil)
expect(1, "delete") { context.delete(person); process() }
_ = subscription

weak var weakObject: NSManagedObject?
var kept: ObservableObjectPublisher?
autoreleasepool {
	let object = NSManagedObject(entity: person.entity(), insertInto: nil)!
	weakObject = object
	kept = object.objectWillChange
}
check(kept != nil && weakObject == nil, "the publisher does not retain its object")

exit(failures == 0 ? 0 : 1)
