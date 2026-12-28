// The GroupSessionProvider types of GroupActivities without a SharePlay service: a provider waits, has no session,
// join() throws, leave() does nothing and sessions delivers nothing. Apple does not document them, so build with
//   SWIFTC_FLAGS="-Xcc -I<darling>/src/frameworks/CoreServices/include" LINK_FLAGS="-framework Combine -framework CloudKit" \
//     overlays/build-testing.sh GroupActivities <out>
// (with TC, SDK, R, LD64 and SLOT set), compile this file with -I <out>/modules and link it against
// <out>/lib/GroupActivitiesTesting.dylib.
import CloudKit
import Combine
import Darwin
import Dispatch
import Foundation
@testable import GroupActivities

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

struct WatchTogether: GroupActivity {
    var metadata: GroupActivityMetadata { GroupActivityMetadata() }
}

func outcome(of operation: @escaping () async throws -> Void) -> (finished: Bool, error: Error?) {
    let done = DispatchSemaphore(value: 0)
    var error: Error?
    Task {
        do { try await operation() } catch let thrown { error = thrown }
        done.signal()
    }
    return (done.wait(timeout: .now() + 5) == .success, error)
}

func exercise<P: GroupSessionProvider>(_ provider: P, _ name: String) {
    var states: [GroupSessionProviderState] = []
    let observation = provider.state.sink { states.append($0) }

    var delivered = 0
    let loopEnded = DispatchSemaphore(value: 0)
    let consumer = Task {
        for await _ in provider.sessions { delivered += 1 }
        loopEnded.signal()
    }

    var session: GroupSession<P.ActivityType>?
    let asked = outcome { session = await provider.session }
    check(asked.finished && session == nil, "\(name): there is no session")

    let joined = outcome { try await provider.join() }
    check(joined.finished && (joined.error as? CocoaError)?.code == .featureUnsupported,
          "\(name): join() throws featureUnsupported")
    let left = outcome { try await provider.leave() }
    check(left.finished && left.error == nil, "\(name): leave() returns without an error")

    usleep(200_000)
    check(delivered == 0, "\(name): sessions delivers nothing")
    check(loopEnded.wait(timeout: .now()) == .timedOut, "\(name): the sessions loop is still waiting")
    consumer.cancel()
    check(loopEnded.wait(timeout: .now() + 5) == .success, "\(name): the sessions loop ends when cancelled")

    var onlyWaiting = false
    if states.count == 1, case .waiting = states[0] { onlyWaiting = true }
    check(onlyWaiting, "\(name): the state is waiting and never changes")
    observation.cancel()
}

let personal = PersonalGroupSessionProvider(id: "personal", activity: WatchTogether())
check(personal.id == "personal", "Personal: the provider keeps its id")
exercise(personal, "Personal")
do {
    let container = CKContainer(identifier: "iCloud.org.example.share")
    let share = CKShare(rootRecord: CKRecord(recordType: "List"))
    let shared = try CKShareGroupSessionProvider(id: "share", activity: WatchTogether(), share: share,
                                                 container: container)
    check(shared.id == "share", "CKShare: the provider keeps its id")
    exercise(shared, "CKShare")
} catch {
    check(false, "CKShare: the initializer threw \(error)")
}

print(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
