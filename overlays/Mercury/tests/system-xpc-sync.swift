import Darwin
import Dispatch
import Foundation
import Mercury
import XPC

struct Request: Codable { let action: String }

struct InvalidRequest: Codable {
    init() {}
    init(from decoder: Decoder) throws { fatalError("The invalid request is never decoded") }
    func encode(to encoder: Encoder) throws {
        throw EncodingError.invalidValue(self, .init(codingPath: [], debugDescription: "Fixture encoding failure"))
    }
}

let queue = DispatchQueue(label: "org.darling.fixture.mercury-system-xpc")
for privileged in [false, true] {
    let name = "org.darling.fixture.mercury-system-xpc." + UUID().uuidString
    let named = SystemXPCConnection.connectionToMachService(
        name: name, privilegedService: privileged, targetQueue: queue
    ) as! SystemXPCConnection
    let actualName = named.withUnsafeUnderlyingConnection {
        xpc_connection_get_name($0 as! xpc_connection_t).map { String(cString: $0) }
    }
    precondition(actualName == name)
    named.activate()
    named.cancel()
}

let listener: xpc_connection_t = xpc_connection_create(nil, queue)
let connectionType = xpc_get_type(listener)
let dictionaryType = xpc_get_type(xpc_dictionary_create(nil, nil, 0))
var retainedPeers: [xpc_connection_t] = []
xpc_connection_set_event_handler(listener) { object in
    guard xpc_get_type(object) == connectionType else { return }
    let peer = object as! xpc_connection_t
    retainedPeers.append(peer)
    xpc_connection_set_event_handler(peer) { message in
        guard xpc_get_type(message) == dictionaryType,
              let reply = xpc_dictionary_create_reply(message) else { return }

        let nested = xpc_dictionary_get_dictionary(message, "value")
        let action: UnsafePointer<CChar>? = nested == nil
            ? xpc_dictionary_get_string(message, "value")
            : xpc_dictionary_get_string(nested!, "action")
        let typeName = xpc_dictionary_get_string(message, "mangledTypeName").map { String(cString: $0) } ?? ""
        xpc_dictionary_set_string(reply, "action", action.map { String(cString: $0) } ?? "")
        xpc_dictionary_set_string(reply, "type", typeName)
        xpc_dictionary_set_string(reply, "error", "raw payload")
        xpc_connection_send_message(peer, reply)
    }
    xpc_connection_activate(peer)
}
xpc_connection_activate(listener)

let client: xpc_connection_t = xpc_connection_create_from_endpoint(xpc_endpoint_create(listener))
let system = SystemXPCConnection.unsafePeer(from: client) as! SystemXPCConnection
system.activate()
defer { xpc_connection_cancel(listener) }

alarm(8)
let reply = try system.sendSync(value: Request(action: "fixture"))
let action: String? = reply["action"]
let type: String? = reply["type"]
let rawError: String? = reply["error"]
precondition(action == "fixture" && type?.hasSuffix(".Request") == true && rawError == "raw payload")

let scalar = try system.sendSync(value: "scalar")
let scalarAction: String? = scalar["action"]
let scalarType: String? = scalar["type"]
precondition(scalarAction == "scalar" && scalarType == "Swift.String")

do {
    _ = try system.sendSync(value: InvalidRequest())
    preconditionFailure("An encoding failure should throw")
} catch EncodingError.invalidValue {
    // The failed request is never sent.
}

system.cancel()
do {
    _ = try system.sendSync(value: "canceled")
    preconditionFailure("A canceled connection should throw")
} catch {
    let xpcError = error as NSError
    precondition(xpcError._domain == "com.apple.Mercury.error" && xpcError._code == 1001)
    precondition((xpcError._userInfo as? [String: Any])?["XPCConnectionDescription"] is String)
}
alarm(0)

print("PASS Mercury Mach-service connection and synchronous Codable exchange")
