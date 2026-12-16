// CoreData overlay: NSManagedObjectContext.performAndWait(_:) and the async perform(schedule:_:) for a queue-based
// context, with ScheduledTaskType. Both return the block's result and rethrow its error; performAndWait takes a
// block that cannot throw without `try` at the call (rethrows). Exits non-zero on failure.
//
// Build as tests/coredata_fetch.swift (same helper: coredata_fetch_helper.h and .m, which make the model and store).

import Foundation
import CoreData

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	fflush(nil)
	if !ok { failures += 1 }
}

struct Boom: Error {}

let seed = DCMakeContext()
DCInsertPerson(seed, "Alice", 31)
DCInsertPerson(seed, "Bob", 25)
check(DCSave(seed), "two objects saved")

let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)!
context.setPersistentStoreCoordinator(seed.persistentStoreCoordinator())

// performAndWait returns the result of its block, which runs on the context's queue
let count = context.performAndWait { () -> Int in
	let request = DCPersonRequest(nil, nil, true, 0)
	return (try? context.fetch(request).count) ?? -1
}
check(count == 2, "performAndWait returns the block's result (fetched \(count))")

// the generic result is the block's own type, an optional one too
let none: Int? = context.performAndWait { nil }
check(none == nil, "performAndWait with an optional result")

// a throwing block rethrows its error
var caught = false
do {
	let _: Int = try context.performAndWait { throw Boom() }
} catch is Boom {
	caught = true
} catch {}
check(caught, "performAndWait rethrows the block's error")

// perform(schedule:_:) is async: both schedules return the result, off the calling thread's turn
let done = DispatchSemaphore(value: 0)
Task {
	let a = await context.perform { 40 + 2 }
	check(a == 42, "perform returns the block's result")
	let b = await context.perform(schedule: .enqueued) { () -> String in "enqueued" }
	check(b == "enqueued", "perform(schedule: .enqueued)")
	let c = await context.perform(schedule: .immediate) { try? context.fetch(DCPersonRequest(nil, nil, true, 0)).count }
	check(c == 2, "perform(schedule: .immediate) runs on the context's queue")
	var thrown = false
	do {
		let _: Int = try await context.perform { throw Boom() }
	} catch is Boom {
		thrown = true
	} catch {}
	check(thrown, "perform rethrows the block's error")
	done.signal()
}
check(done.wait(timeout: .now() + 20) == .success, "the async performs finish")

// Raw values of the notification keys as observed on macOS 26.7.3 (public API).
check(NSManagedObjectContext.NotificationKey.queryGeneration.rawValue == "newQueryGeneration", "queryGeneration raw value")
check(NSManagedObjectContext.NotificationKey.insertedObjectIDs.rawValue == "inserted_objectIDs", "insertedObjectIDs raw value")

exit(failures == 0 ? 0 : 1)
