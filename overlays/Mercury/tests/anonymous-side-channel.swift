import Darwin
import Dispatch
import Foundation
import Mercury
import XPC

struct Request: Codable {
    let channel: XPCSideChannel
    let text: String
}

let routingKey = "XPCSideChannel.uniqueIdentifier"
let targetQueue = DispatchQueue(label: "org.darling.mercury.side-channel.carriers")
let replyQueue = DispatchQueue(label: "org.darling.mercury.side-channel.replies")
let replyQueueKey = DispatchSpecificKey<Int>()
replyQueue.setSpecific(key: replyQueueKey, value: 1)

let incoming = DispatchSemaphore(value: 0)
let answered = DispatchSemaphore(value: 0)
let rejected = DispatchSemaphore(value: 0)
let listener = XPCSideChannel.anonymousListener()
precondition(listener.isAnonymousListener)
listener.setEventHandler { result, _ in
    guard case .success(let message) = result else { return }
    let request: String? = message["request"]
    let route: String? = message[routingKey]
    precondition(route.flatMap(UUID.init(uuidString:)) != nil)
    message["echo"] = request
    let replied = message.sendReply()
    precondition(replied)
    incoming.signal()
}

do {
    _ = try XPCObjectEncoder().encode(Request(channel: listener, text: "unbound"))
    preconditionFailure("An anonymous side channel requires a carrier encoder")
} catch let error as Mercury.XPCError {
    precondition((error as NSError)._code == 1005)
}

let rawListener: xpc_connection_t = xpc_connection_create(nil, targetQueue)
let connectionType = xpc_get_type(rawListener)
var serverPeers: [XPCConnection] = []
var remoteChannels: [XPCSideChannel] = []
xpc_connection_set_event_handler(rawListener) { object in
    guard xpc_get_type(object) == connectionType else { return }
    let peer = SystemXPCConnection.unsafePeer(from: object)
    let connection = peer as! XPCConnection
    serverPeers.append(connection)
    peer.setEventHandler { (result: Result<Request, Error>) in
        switch result {
        case .success(let request):
            let channel = request.channel
            precondition(!channel.isAnonymousListener)
            remoteChannels.append(channel)
            let message = Mercury.XPCDictionary(nsDictionary: ["request": request.text])
            channel.send(message: message, replyQueue: replyQueue) { result in
                guard case .success(let reply) = result else { preconditionFailure("The side channel did not reply") }
                let echo: String? = reply["echo"]
                precondition(echo == request.text)
                precondition(DispatchQueue.getSpecific(key: replyQueueKey) == 1)
                answered.signal()
            }
            let route: String? = message[routingKey]
            precondition(route.flatMap(UUID.init(uuidString:)) != nil)
        case .failure(let error):
            let info = (error as NSError)._userInfo as? [String: Any]
            let detail: String?
            if let decodingError = error as? DecodingError,
               case .dataCorrupted(let context) = decodingError {
                detail = context.debugDescription
            } else {
                detail = info?[NSLocalizedDescriptionKey] as? String
            }
            if detail?.contains("already exists") == true {
                rejected.signal()
            }
        }
    }
    connection.activate()
}
xpc_connection_activate(rawListener)
defer { xpc_connection_cancel(rawListener) }

let carriers = (0..<2).map { _ -> XPCConnection in
    let raw: xpc_connection_t = xpc_connection_create_from_endpoint(xpc_endpoint_create(rawListener))
    let connection = SystemXPCConnection.unsafePeer(from: raw) as! XPCConnection
    connection.activate()
    return connection
}
defer { carriers.forEach { $0.cancel() } }

let request = Request(channel: listener, text: "carrier")
let wires = try carriers.map { try XPCObjectEncoder(underlyingConnection: $0).encode(request) }
let identifiers = wires.compactMap { xpc_dictionary_get_value($0, "channel") }
precondition(identifiers.count == 2 && xpc_equal(identifiers[0], identifiers[1]))
for carrier in carriers {
    try carrier.send(value: request)
    precondition(incoming.wait(timeout: .now() + 5) == .success)
    precondition(answered.wait(timeout: .now() + 5) == .success)
}

try carriers[0].send(value: request)
precondition(rejected.wait(timeout: .now() + 5) == .success)
print("PASS Mercury anonymous side channel receives replies from two carriers")
