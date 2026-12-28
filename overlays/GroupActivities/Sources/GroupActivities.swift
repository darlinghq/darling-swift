// GroupActivities: the public API surface Apple's closed framework exports, declared so that the
// mangled symbol names match what apps bind. The shape here was recovered from the mangled names
// an app imports, not from Apple sources. See overlays/README.md.

import CloudKit
import Combine
import Foundation

// SharePlay needs a coordination service that Darling does not have, so this framework answers as a device that is
// not in a FaceTime call: nothing is eligible, no activity can be activated, and no session is ever delivered. A
// GroupSession cannot be created by clients (its initializer is private), so the calls that need one never run;
// the members still behave sensibly instead of trapping should that change.
private let notAvailable = CocoaError(.featureUnsupported)

public struct GroupActivityMetadata: Codable {
    public struct ActivityType {
        private init() {}
        public static var generic: ActivityType { ActivityType() }
    }

    public var type: ActivityType = .generic
    public var title: String?

    // QUIRK: the title is not coded, so a decoded copy has none. Evidence: black-box observation on macOS 26.7.3
    // (tier 2). Test: overlays/tests/group_activities.swift
    private enum CodingKeys: CodingKey {}

    public init() {
        self.title = nil
    }
}

public struct Participant: Hashable, Identifiable {
    public let id: UUID
    public let handle: String
}

public enum Participants {
    case all
    case only(Set<Participant>)
}

public protocol GroupActivity: Encodable, Decodable {
    static var activityIdentifier: String { get }
    var metadata: GroupActivityMetadata { get }
    static func _identifiable(by: String) -> Bool
    static func _identifiable(by: String, staticIdentifier: String?) -> Bool
}

public extension GroupActivity {
    // macOS stops a program outside an application bundle here (black-box observation on macOS 26.7.3 (tier 2)).
    static var activityIdentifier: String { String(reflecting: Self.self) }

    static func _identifiable(by identifier: String) -> Bool {
        identifier == activityIdentifier
    }

    static func _identifiable(by identifier: String, staticIdentifier: String?) -> Bool {
        identifier == (staticIdentifier ?? activityIdentifier)
    }

    // Returns false rather than throwing: "not activated" is this API's own way of saying no, and
    // a caller that checked isEligibleForGroupSession first already expects it.
    func activate() async throws -> Bool { false }

    static func sessions() -> GroupSession<Self>.Sessions { GroupSession<Self>.Sessions() }
}

public protocol IdentifiableGroupActivity: GroupActivity, Identifiable where ID: Codable {}

// Apps bind the direct symbols of these classes' members, which only a final member has: a non-final one is reached
// through a Tj dispatch thunk, so dropping final still builds but leaves the app with names missing at load.
public final class GroupSession<A: GroupActivity> {
    public enum State: Equatable {
        case waiting
        case joined
        case invalidated(reason: Error)

        // GUESS: two invalidated states are equal when their reasons are equal as NSError values.
        public static func == (lhs: State, rhs: State) -> Bool {
            switch (lhs, rhs) {
            case (.waiting, .waiting), (.joined, .joined): return true
            case let (.invalidated(left), .invalidated(right)): return (left as NSError) == (right as NSError)
            default: return false
            }
        }
    }

    public struct Sessions: AsyncSequence {
        public typealias Element = GroupSession<A>

        public struct Iterator: AsyncIteratorProtocol {
            // Apple's sessions() never terminates, it just never yields. Returning nil would report
            // a completion the real framework cannot emit, letting a caller run post-loop teardown
            // that is unreachable on macOS. Cancellation is the only real exit, so honour that only.
            public mutating func next() async -> GroupSession<A>? {
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 60 * 1_000_000_000)
                }
                return nil
            }
        }

        public func makeAsyncIterator() -> Iterator { Iterator() }
    }

    public let id: UUID
    public let localParticipant: Participant
    @Published public var activity: A
    @Published public var state: State
    @Published public var activeParticipants: Set<Participant>

    // No session can be created, so this exists only to give the properties valid values: a session that has
    // already been invalidated and has no participants.
    private init(activity: A, localParticipant: Participant) {
        id = UUID()
        self.localParticipant = localParticipant
        self.activity = activity
        state = .invalidated(reason: notAvailable)
        activeParticipants = []
    }

    // There is no group to join, leave or end.
    public func join() {}
    public func leave() {}
    public func end() {}
}

public final class GroupStateObserver {
    public init() {}
    public var isEligibleForGroupSession: Bool { false }
}

public final class GroupSessionMessenger {
    public struct MessageContext {
        public let source: Participant
    }

    public struct Messages<M: Codable>: AsyncSequence {
        public typealias Element = (M, MessageContext)

        public struct Iterator: AsyncIteratorProtocol {
            // No messages ever arrive: the sequence is empty and finishes at once.
            public mutating func next() async -> (M, MessageContext)? { nil }
        }

        public func makeAsyncIterator() -> Iterator { Iterator() }
    }

    public enum DeliveryMode {
        case reliable
        case unreliable
    }

    // A messenger needs a session, and none can exist; it keeps nothing.
    public init<A: GroupActivity>(session: GroupSession<A>) {}
    public init<A: GroupActivity>(session: GroupSession<A>, deliveryMode: DeliveryMode) {}

    // Nobody is in the session to receive the message.
    public func send<M: Codable>(_ message: M, to participants: Participants) async throws {
        throw notAvailable
    }

    public func send(_ value: Data, to participants: Participants = .all) async throws {
        throw notAvailable
    }

    public func messages<M: Codable>(of type: M.Type) -> Messages<M> { Messages<M>() }
    public func messages(of type: Data.Type) -> Messages<Data> { Messages<Data>() }
}

// Providers hand out sessions from a CloudKit share or a personal group. With no SharePlay service a provider
// waits for good: joining fails, leaving does nothing and no session is delivered.
public enum GroupSessionProviderState {
    case waiting
    case joined
    // The backticked label is how to get Apple's mangling, a one-element tuple (`Error_p_t`).
    case invalidated(`_`: Error)
}

public protocol GroupSessionProvider {
    associatedtype ActivityType: GroupActivity

    var state: CurrentValueSubject<GroupSessionProviderState, Never> { get }
    var activity: ActivityType { get }
}

public extension GroupSessionProvider {
    var sessions: GroupSession<ActivityType>.Sessions { GroupSession<ActivityType>.Sessions() }

    var session: GroupSession<ActivityType>? {
        get async { nil }
    }

    func join() async throws { throw notAvailable }
    // Nothing was joined, so there is nothing to leave.
    func leave() async throws {}
}

// Not final: apps bind the dispatch thunks of the initializers and of id.
public class CKShareGroupSessionProvider<ActivityType: GroupActivity>: GroupSessionProvider {
    public final let state = CurrentValueSubject<GroupSessionProviderState, Never>(.waiting)
    public final let activity: ActivityType
    public private(set) var id: String

    // GUESS: making a provider succeeds without the service; join() is where it fails.
    public init(id: String, activity: ActivityType, share: CKShare, container: CKContainer) throws {
        self.id = id
        self.activity = activity
    }
}

public class PersonalGroupSessionProvider<ActivityType: GroupActivity>: GroupSessionProvider {
    public final let state = CurrentValueSubject<GroupSessionProviderState, Never>(.waiting)
    public final let activity: ActivityType
    public private(set) var id: String

    public init(id: String, activity: ActivityType) {
        self.id = id
        self.activity = activity
    }
}
