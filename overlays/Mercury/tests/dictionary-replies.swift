// Copyright (C) 2026 Lubos Dolezel

import Dispatch
import Mercury
import XPC
#if DARLING_MERCURY
import _SwiftXPCOverlayShims
#endif

enum CallbackError: Error { case expected }

let local = Mercury.XPCDictionary()
precondition(local.underlyingConnection == nil)
precondition(local.createReply() == nil && !local.sendReply())
var calls = 0
do {
    try local.withUnsafeUnderlyingConnection { connection in
        precondition(connection == nil)
        calls += 1
        throw CallbackError.expected
    }
    fatalError("Expected the closure error to propagate")
} catch CallbackError.expected {
    precondition(calls == 1)
}

func isConnection(_ object: xpc_object_t) -> Bool {
    #if DARLING_MERCURY
    return xpc_get_type(object) == _swift_xpc_type_CONNECTION()
    #else
    return xpc_get_type(object) == XPC_TYPE_CONNECTION
    #endif
}

func isDictionary(_ object: xpc_object_t) -> Bool {
    #if DARLING_MERCURY
    return xpc_get_type(object) == _swift_xpc_type_DICTIONARY()
    #else
    return xpc_get_type(object) == XPC_TYPE_DICTIONARY
    #endif
}

func checkConnection(_ message: Mercury.XPCDictionary, _ accepted: xpc_connection_t) {
    precondition(message.withUnsafeUnderlyingConnection { $0 === accepted })
    guard let peer = message.underlyingConnection as? Mercury.XPCConnection else {
        fatalError("Expected a Mercury peer wrapper")
    }
    precondition(peer.withUnsafeUnderlyingConnection { $0 === accepted })
    precondition(peer !== message.underlyingConnection)
}

let listener: xpc_connection_t? = xpc_connection_create(nil, nil)
guard let listener else { fatalError("Could not create an anonymous listener") }
xpc_connection_set_event_handler(listener) { accepted in
    guard isConnection(accepted) else { return }
    xpc_connection_set_event_handler(accepted) { event in
        guard isDictionary(event) else { return }
        let request = Mercury.XPCDictionary(event)
        checkConnection(request, accepted)

        if (request["mode"] as String?) == "incoming" {
            request["answer"] = "in-place"
            precondition(request.sendReply())
            precondition(request.createReply() == nil)
        } else {
            guard let reply = request.createReply() else { fatalError("Missing reply right") }
            precondition(reply.keys.isEmpty && request.createReply() == nil)
            checkConnection(reply, accepted)
            reply["answer"] = "prepared"
            precondition(reply.sendReply())
            reply["answer"] = "unsolicited"
            precondition(reply.sendReply())
            checkConnection(reply, accepted)
        }
    }
    xpc_connection_activate(accepted)
}
xpc_connection_activate(listener)
defer { xpc_connection_cancel(listener) }
let endpoint: xpc_endpoint_t? = xpc_endpoint_create(listener)
guard let endpoint else { fatalError("Could not create the listener endpoint") }
let client: xpc_connection_t? = xpc_connection_create_from_endpoint(endpoint)
guard let client else { fatalError("Could not reach the listener") }
defer { xpc_connection_cancel(client) }

let unsolicited = DispatchSemaphore(value: 0)
xpc_connection_set_event_handler(client) { event in
    guard isDictionary(event) else { return }
    let message = Mercury.XPCDictionary(event)
    precondition((message["answer"] as String?) == "unsolicited")
    unsolicited.signal()
}
xpc_connection_activate(client)

func sendRequest(mode: String, expected: String, expectedKeys: Set<String>) {
    let outgoing: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
    guard let outgoing else { fatalError("Could not create a request dictionary") }
    xpc_dictionary_set_string(outgoing, "mode", mode)
    xpc_dictionary_set_string(outgoing, "request", "payload")

    let replied = DispatchSemaphore(value: 0)
    xpc_connection_send_message_with_reply(client, outgoing, DispatchQueue.global()) { event in
        precondition(isDictionary(event))
        let reply = Mercury.XPCDictionary(event)
        precondition((reply["answer"] as String?) == expected)
        precondition(Set(reply.keys) == expectedKeys)
        if expectedKeys.contains("request") {
            precondition((reply["request"] as String?) == "payload")
        }
        replied.signal()
    }
    precondition(replied.wait(timeout: .now() + 5) == .success, "Missing XPC reply")
}

sendRequest(mode: "prepared", expected: "prepared", expectedKeys: ["answer"])
precondition(unsolicited.wait(timeout: .now() + 5) == .success, "Missing ordinary peer message")
sendRequest(mode: "incoming", expected: "in-place", expectedKeys: ["answer", "mode", "request"])
print("Mercury dictionary reply tests passed")
