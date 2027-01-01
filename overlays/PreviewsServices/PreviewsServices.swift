// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

// PreviewsServices.framework (private), written for Darling: the names Xcode 26's Previews libraries import.
//
// Darling has no Previews service. A connection therefore never reaches a peer: activating it invalidates it, a
// message with a reply handler gets an error, and a message without one is dropped. Nothing reports success.
// GUESS: the String raw values, the payload label, the descriptions and the handlers' queue; no public source shows Apple's.

import Dispatch
@_exported import UVPropertyListShims
import XPC

/// A service a connection can ask for.
public enum PreviewsService: CustomStringConvertible {
    public enum Variant {
        case `default`
        case mac
    }

    case preview(variant: Variant)
    case agentPipe(variant: Variant)
    case shellPipe(variant: Variant)

    public var description: String {
        switch self {
        case .preview(let variant): return "preview(\(variant))"
        case .agentPipe(let variant): return "agentPipe(\(variant))"
        case .shellPipe(let variant): return "shellPipe(\(variant))"
        }
    }
}

/// What receives the messages a service sends. Darling never calls it.
public protocol PreviewsServiceMessageReceiver {
    func receive(message: UVPropertyList)
    func receive(message: UVPropertyList, replyHandler: @escaping (UVPropertyList?, Error?) -> Void)
}

private struct PreviewsServiceUnavailable: Error, CustomStringConvertible {
    var description: String { "Darling has no Previews service" }
}

public final class PreviewsServiceConnection {
    public enum Service: String {
        case processExit
        case crashListener
        case preview
        case agentPipe
    }

    private let queue = DispatchQueue(label: "PreviewsServices.PreviewsServiceConnection")
    private var onInterruption: (() -> Void)?
    private var onInvalidation: (() -> Void)?
    private var isInvalid = false

    public init(service: Service) {}

    public init(service: PreviewsService) {}

    public init(hostToSimConnection: xpc_object_t) {}

    public var interruptionHandler: (() -> Void)? {
        get { queue.sync { onInterruption } }
        set { queue.sync { onInterruption = newValue } }
    }

    public var invalidationHandler: (() -> Void)? {
        get { queue.sync { onInvalidation } }
        set { queue.sync { onInvalidation = newValue } }
    }

    public func activate(receiver: PreviewsServiceMessageReceiver?) {
        invalidate()
    }

    public func send(message: UVPropertyList) {}

    public func send(message: UVPropertyList, replyHandler: @escaping (UVPropertyList?, Error?) -> Void) {
        queue.async { replyHandler(nil, PreviewsServiceUnavailable()) }
    }

    /// The invalidation handler runs once, after the handlers already queued.
    public func invalidate() {
        queue.async {
            guard !self.isInvalid else { return }
            self.isInvalid = true
            let handler = self.onInvalidation
            self.onInvalidation = nil
            self.onInterruption = nil
            handler?()
        }
    }
}
