// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Dispatch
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

let token = try audit_token_t.current()
precondition(token.processIdentifier == getpid())
precondition(token.processIdentifierVersion == Int32(bitPattern: token.val.7))
let repeated = try audit_token_t.current()
precondition(token.val.7 == repeated.val.7)

var raw = audit_token_t()
raw.val.5 = 42
raw.val.7 = 0x80000001
precondition(raw.processIdentifier == 42)
precondition(raw.processIdentifierVersion == Int32.min + 1)

let local: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
guard let local else { fatalError("Could not create an XPC dictionary") }
precondition(XPCDictionary(local).auditToken == nil)

let queue = DispatchQueue(label: "org.darling.mercury.audit-token")
let listenerObject: xpc_connection_t? = xpc_connection_create(nil, queue)
guard let listener = listenerObject else { fatalError("Could not create a listener") }
var peers: [xpc_connection_t] = []
xpc_connection_set_event_handler(listener) { event in
    let event: xpc_object_t? = event
    guard let event, xpc_get_type(event) == connectionType else { return }
    let peer = event as! xpc_connection_t
    peers.append(peer)
    xpc_connection_set_event_handler(peer) { message in
        let message: xpc_object_t? = message
        guard let message, xpc_get_type(message) == dictionaryType else { return }
        guard let sender = XPCDictionary(message).auditToken else {
            fatalError("The received dictionary had no sender audit token")
        }
        precondition(sender.processIdentifier == token.processIdentifier)
        precondition(sender.processIdentifierVersion == token.processIdentifierVersion)
        guard let reply = xpc_dictionary_create_reply(message) else { fatalError("Could not create a reply") }
        xpc_connection_send_message(peer, reply)
    }
    xpc_connection_activate(peer)
}
xpc_connection_activate(listener)
defer { xpc_connection_cancel(listener) }

let endpointObject: xpc_endpoint_t? = xpc_endpoint_create(listener)
guard let endpoint = endpointObject else { fatalError("Could not create an endpoint") }
let clientObject: xpc_connection_t? = xpc_connection_create_from_endpoint(endpoint)
guard let client = clientObject else { fatalError("Could not connect to the endpoint") }
xpc_connection_set_event_handler(client) { _ in }
xpc_connection_activate(client)
defer { xpc_connection_cancel(client) }
let finished = DispatchSemaphore(value: 0)
xpc_connection_send_message_with_reply(client, local, queue) { reply in
    let reply: xpc_object_t? = reply
    guard let reply, xpc_get_type(reply) == dictionaryType else { return }
    finished.signal()
}
precondition(finished.wait(timeout: .now() + 3) == .success)

print("PASS Mercury self and received XPC audit tokens")
