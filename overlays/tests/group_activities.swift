// Copyright (C) 2026 Lubos Dolezel
//
// GroupActivities answers as a device that is not in a FaceTime call: nothing is eligible, an activity cannot
// be activated, and sessions() never delivers a session (it ends only when the task consuming it is cancelled).
// No session or messenger can be created by clients, so those members are covered by the compiler only.
import Combine
import Darwin
import Dispatch
import Foundation
import GroupActivities

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

struct WatchTogether: GroupActivity {
    // Set here because macOS has no default for a program outside an application bundle.
    static let activityIdentifier = "org.darlinghq.watch-together"
    var metadata: GroupActivityMetadata {
        var metadata = GroupActivityMetadata()
        metadata.title = "Watch together"
        return metadata
    }
}

check(!GroupStateObserver().isEligibleForGroupSession, "a device outside a FaceTime call is not eligible")
check(GroupActivityMetadata().title == nil, "metadata starts without a title")
check(WatchTogether().metadata.title == "Watch together", "a conforming activity supplies its metadata")
check(WatchTogether.activityIdentifier == "org.darlinghq.watch-together", "an activity has its own identifier")
check(WatchTogether._identifiable(by: WatchTogether.activityIdentifier), "an activity is identifiable by its identifier")
check(!WatchTogether._identifiable(by: "another.activity"), "an activity is not identifiable by another identifier")

// activate() reports that the activity was not started instead of failing.
let activated = DispatchSemaphore(value: 0)
var activationResult: Bool?
var activationError: Error?
Task {
    do { activationResult = try await WatchTogether().activate() } catch { activationError = error }
    activated.signal()
}
check(activated.wait(timeout: .now() + 5) == .success, "activate() completes")
check(activationResult == false && activationError == nil, "activate() returns false")

// sessions() delivers nothing; cancelling the consuming task ends the loop.
var sessionsDelivered = 0
let loopEnded = DispatchSemaphore(value: 0)
let consumer = Task {
    for await _ in WatchTogether.sessions() { sessionsDelivered += 1 }
    loopEnded.signal()
}
usleep(200_000)
check(sessionsDelivered == 0, "no session is delivered")
consumer.cancel()
check(loopEnded.wait(timeout: .now() + 5) == .success, "the sessions() loop ends when its task is cancelled")
check(sessionsDelivered == 0, "no session is delivered after cancellation")

// Metadata can be coded, without its title.
var described = GroupActivityMetadata()
described.title = "Listen"
do {
    let copy = try JSONDecoder().decode(GroupActivityMetadata.self, from: JSONEncoder().encode(described))
    check(copy.title == nil && described.title == "Listen", "the title is not coded")
} catch {
    check(false, "metadata coding threw \(error)")
}

#if DARLING // the protocol is not in the public interface
struct SharedList: IdentifiableGroupActivity {
    var id: String
    var metadata: GroupActivityMetadata { GroupActivityMetadata() }
}
// The conformance is looked up at run time, as a client of the protocol would.
let erased: Any = SharedList(id: "list")
check((erased as? any IdentifiableGroupActivity).map { "\($0.id)" } == "list",
      "an identifiable activity is found with its own id")
#endif

typealias State = GroupSession<WatchTogether>.State
check(State.waiting == .waiting && State.joined == .joined, "a session state equals itself")
check(State.waiting != .joined, "different session states are unequal")
#if DARLING
let ended = State.invalidated(reason: CocoaError(.featureUnsupported))
check(ended == .invalidated(reason: CocoaError(.featureUnsupported)), "equal reasons make equal states")
check(ended != .invalidated(reason: CocoaError(.userCancelled)), "different reasons make unequal states")
check(ended != .waiting, "an invalidated state is not a waiting one")
#endif

// The participants type is usable.
let everyone: Participants = .all
let nobody: Participants = .only([])
switch (everyone, nobody) {
case (.all, .only(let set)): check(set.isEmpty, "Participants.only holds a set")
default: check(false, "Participants cases")
}

print(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
