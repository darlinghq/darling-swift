// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Dispatch
import Foundation
import Mercury
import _MercuryRemoteXPC
import XPC

struct Request: Codable { let command: String }
struct Reply: Codable { let accepted: Bool }

precondition(remote_device_state_t.connected.rawValue == 2)

var sockets: [Int32] = [-1, -1]
precondition(socketpair(AF_UNIX, SOCK_STREAM, 0, &sockets) == 0)
let queue = DispatchQueue(label: "org.darling.mercury.remote")
let version: UInt64 = 0x0100000000000006
let serverObject: OS_xpc_remote_connection? = xpc_remote_connection_create_with_connected_fd(sockets[0], queue, version, 1)
let clientObject: OS_xpc_remote_connection? = xpc_remote_connection_create_with_connected_fd(sockets[1], queue, version, 0)
guard let server = serverObject, let client = clientObject else { fatalError("Could not create RemoteXPC peers") }
defer { xpc_remote_connection_cancel(server) }

#if DARLING_MERCURY
import _SwiftXPCOverlayShims
let dictionaryType = _swift_xpc_type_DICTIONARY()
#else
let dictionaryType = XPC_TYPE_DICTIONARY
#endif

xpc_remote_connection_set_event_handler(server) { raw in
    let received: xpc_object_t? = raw
    guard let received, xpc_get_type(received) == dictionaryType else { return }
    guard let value = xpc_dictionary_get_dictionary(received, "value") else {
        fatalError("The typed request envelope is missing")
    }
    precondition(try! XPCObjectDecoder().decode(Request.self, from: value).command == "probe")
    guard let reply = xpc_dictionary_create_reply(received) else { fatalError("The RemoteXPC reply token is missing") }
    xpc_dictionary_set_value(reply, "response", try! XPCObjectEncoder().encode(Reply(accepted: true)))
    xpc_remote_connection_send_message(server, reply)
}
xpc_remote_connection_activate(server)

guard let peer = RemoteXPCConnection.unsafePeer(from: client) as? XPCConnection else {
    fatalError("Mercury returned an invalid peer")
}
precondition(peer.withUnsafeUnderlyingConnection { $0 === client })
peer.activate()
defer { peer.cancel() }

let done = DispatchSemaphore(value: 0)
try peer.send(value: Request(command: "probe"), replyQueue: nil) { (result: Result<Reply, Error>) in
    precondition((try? result.get().accepted) == true)
    done.signal()
}
precondition(done.wait(timeout: .now()+5) == .success)
print("PASS Mercury remote peer sent and received a typed reply over RemoteXPC")
