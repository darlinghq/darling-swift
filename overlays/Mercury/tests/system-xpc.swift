// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Dispatch
import Foundation
import Mercury
import XPC

#if DARLING_MERCURY
import _SwiftXPCOverlayShims
let connectionType = _swift_xpc_type_CONNECTION()
let dictionaryType = _swift_xpc_type_DICTIONARY()
#else
let connectionType = XPC_TYPE_CONNECTION
let dictionaryType = XPC_TYPE_DICTIONARY
#endif

struct Request: Codable { let command: String }
struct Reply: Codable { let accepted: Bool }

let queue = DispatchQueue(label: "org.darling.mercury.fixture")
let listenerObject: xpc_connection_t? = xpc_connection_create(nil, queue)
guard let listener = listenerObject else { fatalError("Could not create an anonymous listener") }
var peers: [xpc_connection_t] = []
xpc_connection_set_event_handler(listener) { value in
    let received: xpc_object_t? = value
    guard let received, xpc_get_type(received) == connectionType else { return }
    let peer = received as! xpc_connection_t
    peers.append(peer)
    xpc_connection_set_event_handler(peer) { event in
        let event: xpc_object_t? = event
        guard let event, xpc_get_type(event) == dictionaryType,
              let name = xpc_dictionary_get_string(event, "mangledTypeName"),
              let reply = xpc_dictionary_create_reply(event) else { return }
        precondition(String(cString: name).hasSuffix(".Request"))
        let response: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
        guard let response else { fatalError("Could not create a reply payload") }
        xpc_dictionary_set_bool(response, "accepted", true)
        xpc_dictionary_set_value(reply, "response", response)
        xpc_connection_send_message(peer, reply)
    }
    xpc_connection_activate(peer)
}
xpc_connection_activate(listener)
defer { xpc_connection_cancel(listener) }
let endpoint: xpc_endpoint_t? = xpc_endpoint_create(listener)
guard let endpoint else { fatalError("Could not create a listener endpoint") }
let connection: xpc_connection_t? = xpc_connection_create_from_endpoint(endpoint)
guard let connection else { fatalError("Could not connect to the listener") }
let peer = SystemXPCConnection.unsafePeer(from: connection) as! XPCConnection
let samePeer = SystemXPCConnection.unsafePeer(from: connection) as! XPCConnection
precondition(peer == samePeer)
precondition(peer.withUnsafeUnderlyingConnection { $0 === connection })
peer.activate()
defer { peer.cancel() }
let finished = DispatchSemaphore(value: 0)
try peer.send(value: Request(command: "probe"), replyQueue: queue) { (result: Result<Reply, Error>) in
    do { let answer = try result.get(); precondition(answer.accepted) }
    catch { fatalError("The typed reply failed: \(error)") }
    finished.signal()
}
precondition(finished.wait(timeout: .now()+3) == .success)
#if DARLING_MERCURY
precondition((Mercury.XPCError.connectionInvalid as NSError).code() == 1001)
#else
precondition((Mercury.XPCError.connectionInvalid as NSError).code == 1001)
#endif
precondition(connection.type == connectionType)
var token = audit_token_t()
token.val.5 = UInt32(getpid())
precondition(token.processIdentifier == getpid())

enum LockProbeError: Error { case expected }
let lock = NSLock()
precondition(lock.withLock(perform: { 17 }) == 17)
do {
    try lock.withLock(perform: { throw LockProbeError.expected })
    fatalError("The lock helper did not propagate its error")
} catch LockProbeError.expected {}
precondition(lock.try())
lock.unlock()
print("PASS Mercury local XPC peer, typed reply and C interoperability")
