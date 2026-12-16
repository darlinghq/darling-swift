// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Dispatch
import Foundation
import Mercury
import XPC

struct TransferRequest: Codable { let file: XPCFileTransfer }

var template = Array("/tmp/darling-mercury-transfer-XXXXXX".utf8CString)
let scratch = template.withUnsafeMutableBufferPointer { path -> String? in
    mkdtemp(path.baseAddress).map { String(cString: $0) }
}
guard let scratch else { fatalError("Could not create a transfer test directory") }
let directory = URL(fileURLWithPath: scratch, isDirectory: true)
let input = directory.appendingPathComponent("source")
let output = directory.appendingPathComponent("destination")
let payload = Data((0..<50_000).map { UInt8(truncatingIfNeeded: $0) })
try payload.write(to: input)
defer {
    unlink(input.path)
    unlink(output.path)
    rmdir(directory.path)
}

let transfer = try XPCFileTransfer(forFileAt: input)
precondition(transfer.expectedLength == UInt64(payload.count))
do {
    _ = try XPCObjectEncoder().encode(TransferRequest(file: transfer))
    fatalError("File transfer encoding should require an XPC connection")
} catch let error as Mercury.XPCError {
    precondition(error.errorCode == 1005)
}

let queue = DispatchQueue(label: "org.darling.mercury.transfer")
let listenerObject: xpc_connection_t? = xpc_connection_create(nil, queue)
guard let listener = listenerObject else { fatalError("Could not create a listener") }
let done = DispatchSemaphore(value: 0)
var peers: [xpc_connection_t] = []
#if DARLING_MERCURY
import _SwiftXPCOverlayShims
let connectionType = _swift_xpc_type_CONNECTION()
let dictionaryType = _swift_xpc_type_DICTIONARY()
#else
let connectionType = XPC_TYPE_CONNECTION
let dictionaryType = XPC_TYPE_DICTIONARY
#endif

xpc_connection_set_event_handler(listener) { rawPeer in
    let received: xpc_object_t? = rawPeer
    guard let received, xpc_get_type(received) == connectionType else { return }
    let peer = received as! xpc_connection_t
    peers.append(peer)
    xpc_connection_set_event_handler(peer) { rawMessage in
        let message: xpc_object_t? = rawMessage
        guard let message, xpc_get_type(message) == dictionaryType,
              let value = xpc_dictionary_get_dictionary(message, "value") else { return }
        do {
            let request = try XPCObjectDecoder().decode(TransferRequest.self, from: value)
            precondition(request.file.expectedLength == UInt64(payload.count))
            request.file.write(to: output, options: .init(), reportingProgressUsing: { fraction in
                precondition(fraction >= 0 && fraction <= 1)
                return true
            }, completion: { error in
                precondition(error == nil)
                precondition((try? Data(contentsOf: output)) == payload)
                done.signal()
            })
        } catch {
            fatalError("Could not decode the file transfer: \(error)")
        }
    }
    xpc_connection_activate(peer)
}
xpc_connection_activate(listener)
defer { xpc_connection_cancel(listener) }
let endpoint: xpc_endpoint_t? = xpc_endpoint_create(listener)
guard let endpoint else { fatalError("Could not create an endpoint") }
let connection: xpc_connection_t? = xpc_connection_create_from_endpoint(endpoint)
guard let connection else { fatalError("Could not connect") }
let peer = SystemXPCConnection.unsafePeer(from: connection) as! XPCConnection
peer.activate()
defer { peer.cancel() }
try peer.send(value: TransferRequest(file: transfer))
precondition(done.wait(timeout: .now() + 5) == .success)

let cancelled = DispatchSemaphore(value: 0)
try XPCFileTransfer(forFileAt: input).write(to: output, options: .init(), reportingProgressUsing: { _ in
    false
}, completion: { error in
    #if DARLING_MERCURY
    precondition((error as NSError?)?.code() == Int(ECANCELED))
    #else
    precondition((error as NSError?)?.code == Int(ECANCELED))
    #endif
    precondition((try? Data(contentsOf: output)) == Data())
    cancelled.signal()
})
precondition(cancelled.wait(timeout: .now() + 5) == .success)
print("PASS Mercury local XPC file transfer, byte-for-byte output and cancellation")
