// Copyright (C) 2026 Darling developers
//
// NWActivity: a label for a piece of network work, with its start and outcome. It is not in the public SDK; the names
// come from the imports of Weather, which has no initializer among them. macOS uses it for reporting, which Darling does
// not have, so nothing here creates one: the class lets such an application bind its imports.

import Foundation

public final class NWActivity {
    public enum CompletionReason {
        case success
        case failure
        case cancelled
    }

    public let domain: Int
    public let label: Int
    public let token = UUID()
    public var parentActivity: NWActivity?

    init(domain: Int, label: Int) {
        self.domain = domain
        self.label = label
    }

    public func activate() {}

    public func complete(reason: CompletionReason) {}
}
