// Copyright (C) 2026 Lubos Dolezel

import Dispatch
import Foundation
import Mercury
import XPC

struct Request: Codable { let channels: [XPCSideChannel] }

let queue = DispatchQueue(label: "org.darling.mercury.side-channel")
let listening: xpc_connection_t? = xpc_connection_create(nil, queue)
guard let listening else { fatalError("Could not create a listener") }
let ready = DispatchSemaphore(value: 0)
let replies = DispatchSemaphore(value: 0)
var peers: [XPCConnection] = []
var opened: [XPCSideChannel] = []

#if DARLING_MERCURY
import _SwiftXPCOverlayShims
let connectionType = _swift_xpc_type_CONNECTION()
#else
let connectionType = XPC_TYPE_CONNECTION
#endif

xpc_connection_set_event_handler(listening) { event in
    let received: xpc_object_t? = event
    guard let received, xpc_get_type(received) == connectionType else { return }
    let peer = SystemXPCConnection.unsafePeer(from: received)
    let connection = peer as! XPCConnection
    peers.append(connection)
    peer.setEventHandler { (result: Result<Request, Error>) in
        do {
            let request = try result.get()
            precondition(request.channels.count == 2)
            opened = request.channels
            for (index, channel) in opened.enumerated() {
                channel.setEventHandler { [weak channel] result, _ in
                    guard case let .success(message) = result else { return }
                    precondition(message["request"] == String(index))
                    precondition(message["XPCSideChannel.uniqueIdentifier"] != nil)
                    channel?.send(message: XPCDictionary(nsDictionary: ["reply": String(index)]))
                }
            }
            ready.signal()
        } catch { fatalError("Could not decode the side-channel request: \(error)") }
    }
    connection.activate()
}
xpc_connection_activate(listening)
defer { xpc_connection_cancel(listening) }
let endpoint: xpc_endpoint_t? = xpc_endpoint_create(listening)
guard let endpoint else { fatalError("Could not create a listener endpoint") }
let clientConnection: xpc_connection_t? = xpc_connection_create_from_endpoint(endpoint)
guard let clientConnection else { fatalError("Could not connect") }
let peer = SystemXPCConnection.unsafePeer(from: clientConnection)
let client = peer as! XPCConnection
client.activate()
defer { client.cancel() }
let channels = [XPCSideChannel(on: peer), XPCSideChannel(on: peer)]
for (index, channel) in channels.enumerated() {
    channel.setEventHandler { result, _ in
        guard case let .success(message) = result else { return }
        precondition(message["reply"] == String(index))
        replies.signal()
    }
}
do {
    _ = try XPCObjectEncoder().encode(channels[0])
    fatalError("A side channel unexpectedly encoded without a peer")
} catch let error as Mercury.XPCError {
    precondition(error.errorCode == 1005)
}
try client.send(value: Request(channels: channels))
precondition(ready.wait(timeout: .now() + 5) == .success)
var identifiers: [String] = []
for (index, channel) in channels.enumerated() {
    let message = XPCDictionary(nsDictionary: ["request": String(index)])
    channel.send(message: message)
    guard let tag = message["XPCSideChannel.uniqueIdentifier"] else {
        fatalError("The side channel did not annotate the message")
    }
    identifiers.append(tag)
}
precondition(identifiers[0] != identifiers[1])
for _ in channels {
    precondition(replies.wait(timeout: .now() + 5) == .success)
}
print("PASS Mercury local XPC side channels route two independent replies")
