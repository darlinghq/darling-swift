// Copyright (C) 2026 Lubos Dolezel

import Dispatch
import Foundation
import XPC
#if DARLING_MERCURY
@_implementationOnly import _SwiftXPCOverlayShims
#endif

public protocol XPCPeerConnection: AnyObject {
    func setEventHandler(_ handler: @escaping (Result<XPCDictionary, XPCError>) -> Void)
}

extension XPCPeerConnection {
    public func setEventHandler<Value: Codable>(_ handler: @escaping (Result<Value, Error>) -> Void) {
        setEventHandler { [weak self] (result: Result<XPCDictionary, XPCError>) in
            let decoded = Result<Value, Error> {
                let message = try result.get()
                return try XPCObjectDecoder().decode(ReceivedValue<Value>.self, from: message.object, peer: self).value
            }
            handler(decoded)
        }
    }
}

private struct ReceivedValue<Value: Decodable>: Decodable {
    let value: Value
}

public protocol XPCListenerConnection: AnyObject {
    func createEndpoint() -> XPCPeerEndpoint
}

public final class XPCPeerEndpoint {
    let object: xpc_endpoint_t

    init(object: xpc_endpoint_t) {
        self.object = object
    }
}

public final class SystemXPCConnection {
    public static func unsafePeer(from connection: xpc_object_t) -> any XPCPeerConnection {
        #if DARLING_MERCURY
        let type = _swift_xpc_type_CONNECTION()
        #else
        let type = XPC_TYPE_CONNECTION
        #endif
        precondition(xpc_get_type(connection) == type, "A system XPC peer requires an XPC connection")
        return SystemXPCPeerConnection(connection: connection as! xpc_connection_t, targetQueue: nil)
    }

    public static func anonymousListenerConnection(targetQueue: DispatchQueue?) -> any XPCListenerConnection {
        let connection: xpc_connection_t? = xpc_connection_create(nil, targetQueue)
        guard let connection else { preconditionFailure("Could not allocate an anonymous XPC listener") }
        return SystemXPCListenerConnection(connection: connection, targetQueue: targetQueue)
    }
}

open class SystemXPCPeerConnection: XPCConnection, XPCPeerConnection {
    private let handlerLock = NSLock()
    private var handler: ((Result<XPCDictionary, XPCError>) -> Void)?
    private var needsEventHandler = false

    override init(connection: xpc_connection_t, targetQueue: DispatchQueue?) {
        super.init(connection: connection, targetQueue: targetQueue)
        installEventHandler()
    }

    // A coder retains the transport without replacing its caller's event handler.
    init(borrowing connection: xpc_object_t) {
        super.init(connection: connection, targetQueue: nil)
        needsEventHandler = true
    }

    private func installEventHandler() {
        xpc_connection_set_event_handler(connection) { [weak self] event in
            guard let self else { return }
            let result = Self.dictionary(from: event)
            if self.dispatchSideChannelEvent(result) { return }
            let callback = self.handlerLock.withLock(perform: { self.handler })
            callback?(result)
        }
    }

    open func setEventHandler(_ handler: @escaping (Result<XPCDictionary, XPCError>) -> Void) {
        let install = handlerLock.withLock(perform: {
            self.handler = handler
            let install = needsEventHandler
            needsEventHandler = false
            return install
        })
        if install { installEventHandler() }
    }

    open var name: String? {
        guard let value = xpc_connection_get_name(connection) else { return nil }
        return String(cString: value)
    }
}

open class SystemXPCListenerConnection: XPCConnection, XPCListenerConnection {
    private let handlerLock = NSLock()
    private var handler: ((Result<any XPCPeerConnection, XPCError>) -> Void)?

    override init(connection: xpc_connection_t, targetQueue: DispatchQueue?) {
        super.init(connection: connection, targetQueue: targetQueue)
        xpc_connection_set_event_handler(connection) { [weak self] event in
            guard let self else { return }
            self.handlerLock.lock()
            let callback = self.handler
            self.handlerLock.unlock()
            guard let callback else { return }
            let object: xpc_object_t? = event
            guard let object else {
                callback(.failure(.connectionInvalid))
                return
            }
            #if DARLING_MERCURY
            let type = _swift_xpc_type_CONNECTION()
            #else
            let type = XPC_TYPE_CONNECTION
            #endif
            if xpc_get_type(object) == type {
                let peer = SystemXPCPeerConnection(connection: object as! xpc_connection_t, targetQueue: targetQueue)
                callback(.success(peer))
            } else {
                callback(.failure(.received(object)))
            }
        }
    }

    open func setPeerConnectionHandler(_ handler: @escaping (Result<any XPCPeerConnection, XPCError>) -> Void) {
        handlerLock.lock()
        self.handler = handler
        handlerLock.unlock()
    }

    public final func createEndpoint() -> XPCPeerEndpoint {
        let object: xpc_endpoint_t? = xpc_endpoint_create(connection)
        guard let object else { preconditionFailure("Could not allocate an XPC listener endpoint") }
        return XPCPeerEndpoint(object: object)
    }
}
