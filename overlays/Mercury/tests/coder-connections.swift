// Copyright (C) 2026 Lubos Dolezel

import Dispatch
import Foundation
import Mercury
import XPC
#if DARLING_MERCURY
import _SwiftXPCOverlayShims
#endif

final class ConnectedEncoder: XPCObjectEncoder {
    init(raw: xpc_object_t) { super.init(underlyingConnection: raw) }
    init(wrapper: Mercury.XPCConnection) { super.init(underlyingConnection: wrapper) }
}

final class ConnectedDecoder: XPCObjectDecoder {
    init(raw: xpc_object_t) { super.init(underlyingConnection: raw) }
    init(wrapper: Mercury.XPCConnection) { super.init(underlyingConnection: wrapper) }
}

struct Record: Codable, Equatable {
    let name: String
    let count: Int
}

struct ChannelMessage: Codable {
    let channel: XPCSideChannel
}

func anonymousConnection() -> xpc_connection_t {
    let raw: xpc_connection_t? = xpc_connection_create(nil, nil)
    guard let raw else { fatalError("Could not allocate an anonymous XPC connection") }
    return raw
}

func emptyMessage() -> xpc_object_t {
    let message: xpc_object_t? = xpc_dictionary_create(nil, nil, 0)
    guard let message else { fatalError("Could not allocate an XPC dictionary") }
    return message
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

let connection = anonymousConnection()
defer { xpc_connection_cancel(connection) }
let peer = SystemXPCConnection.unsafePeer(from: connection)
guard let wrapper = peer as? Mercury.XPCConnection else { fatalError("Expected a Mercury wrapper") }

let value = Record(name: "stored", count: 8)
let rawEncoder = ConnectedEncoder(raw: connection)
let wrapperEncoder = ConnectedEncoder(wrapper: wrapper)
let rawDecoder = ConnectedDecoder(raw: connection)
let wrapperDecoder = ConnectedDecoder(wrapper: wrapper)
let rawRecord = try rawEncoder.encode(value)
let wrappedRecord = try wrapperEncoder.encode(value)
let decodedRaw = try rawDecoder.decode(Record.self, from: Mercury.XPCDictionary(rawRecord))
let decodedWrapped = try wrapperDecoder.decode(Record.self, from: wrappedRecord)
precondition(decodedRaw == value && decodedWrapped == value)
let decodedDefault = try XPCObjectDecoder().decode(Record.self, from: XPCObjectEncoder().encode(value))
precondition(decodedDefault == value)

let opaque: xpc_object_t? = xpc_null_create()
guard let opaque else { fatalError("Could not allocate XPC null") }
let opaqueRecord = try ConnectedEncoder(raw: opaque).encode(value)
let decodedOpaque = try ConnectedDecoder(raw: opaque).decode(Record.self, from: opaqueRecord)
precondition(decodedOpaque == value)

let message = ChannelMessage(channel: XPCSideChannel(on: peer))
let dictionaryWire = try rawEncoder.encode(message)
let objectWire = try wrapperEncoder.encode(message)
let listener = anonymousConnection()
defer { xpc_connection_cancel(listener) }

xpc_connection_set_event_handler(listener) { event in
    let accepted: xpc_connection_t? = event
    guard let accepted, isConnection(accepted) else { return }
    xpc_connection_set_event_handler(accepted) { event in
        let received: xpc_object_t? = event
        guard let received, isDictionary(received) else { return }
        let response = emptyMessage()
        xpc_dictionary_set_string(response, "observed", "yes")
        xpc_connection_send_message(accepted, response)
    }
    xpc_connection_activate(accepted)
}
xpc_connection_activate(listener)

let endpoint: xpc_endpoint_t? = xpc_endpoint_create(listener)
guard let endpoint else { fatalError("Could not make a local listener endpoint") }
let transport: xpc_connection_t? = xpc_connection_create_from_endpoint(endpoint)
guard let transport else { fatalError("Could not create an endpoint client") }
defer { xpc_connection_cancel(transport) }

let observed = DispatchSemaphore(value: 0)
xpc_connection_set_event_handler(transport) { event in
    let received: xpc_object_t? = event
    guard let received, isDictionary(received) else { return }
    if xpc_dictionary_get_string(received, "observed") != nil { observed.signal() }
}
let transportEncoder = ConnectedEncoder(raw: transport)
let transportDecoder = ConnectedDecoder(raw: transport)
xpc_connection_activate(transport)
let decodedChannel = try transportDecoder.decode(ChannelMessage.self, from: Mercury.XPCDictionary(dictionaryWire))
_ = try transportEncoder.encode(message)
xpc_connection_send_message(transport, emptyMessage())
precondition(observed.wait(timeout: .now() + 5) == .success, "A coder displaced the existing XPC handler")

let fresh = anonymousConnection()
defer { xpc_connection_cancel(fresh) }
let freshPeer = SystemXPCConnection.unsafePeer(from: fresh)
guard let freshWrapper = freshPeer as? Mercury.XPCConnection else { fatalError("Expected a fresh Mercury wrapper") }
let decodedWrapperChannel = try ConnectedDecoder(wrapper: freshWrapper).decode(ChannelMessage.self, from: objectWire)
withExtendedLifetime((decodedChannel, decodedWrapperChannel)) {}
print("PASS Mercury coder connection initializers and dictionary decoding")
