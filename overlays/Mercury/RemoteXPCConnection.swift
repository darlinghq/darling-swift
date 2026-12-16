// Copyright (C) 2026 Lubos Dolezel

#if DARLING_MERCURY_REMOTEXPC
import Dispatch
import Foundation
public import _MercuryRemoteXPC
import XPC

public final class RemoteXPCConnection {
    public static func unsafePeer(from connection: OS_xpc_remote_connection) -> any XPCPeerConnection {
        RemoteXPCPeerConnection(remote: connection)
    }
}

open class RemoteXPCPeerConnection: XPCConnection, XPCPeerConnection {
    private let remote: OS_xpc_remote_connection
    private let handlerLock = NSLock()
    private var handler: ((Result<XPCDictionary, XPCError>) -> Void)?

    init(remote: OS_xpc_remote_connection) {
        self.remote = remote
        super.init(connection: remote, targetQueue: nil)
        xpc_remote_connection_set_event_handler(remote) { [weak self] event in
            guard let self else { return }
            let result = Self.dictionary(from: event)
            if self.dispatchSideChannelEvent(result) { return }
            let handler = self.handlerLock.withLock(perform: { self.handler })
            handler?(result)
        }
    }

    open func setEventHandler(_ handler: @escaping (Result<XPCDictionary, XPCError>) -> Void) {
        handlerLock.withLock(perform: { self.handler = handler })
    }

    open override func activate() {
        xpc_remote_connection_activate(remote)
    }

    open override func cancel() {
        xpc_remote_connection_cancel(remote)
    }

    open override func send(message: XPCDictionary) {
        xpc_remote_connection_send_message(remote, message.object)
    }

    open override func send(
        message: XPCDictionary, replyQueue: DispatchQueue?,
        replyHandler: @escaping (Result<XPCDictionary, XPCError>) -> Void
    ) {
        xpc_remote_connection_send_message_with_reply(remote, message.object, replyQueue) { reply in
            replyHandler(Self.dictionary(from: reply))
        }
    }
}
extension remote_device_state_t {
    public static var connected: Self { .init(rawValue: 2) }
}
#endif
