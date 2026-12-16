// Copyright (C) 2026 Lubos Dolezel

import Foundation
import XPC

public final class XPCSideChannel: Codable {
    static let routingKey = "XPCSideChannel.uniqueIdentifier"

    let identifier: UUID
    private let peer: any XPCPeerConnection
    private let connection: XPCConnection
    private let handlerLock = NSLock()
    private var handler: ((Result<XPCDictionary, XPCError>, any XPCPeerConnection) -> Void)?

    public convenience init(on peer: any XPCPeerConnection) {
        self.init(on: peer, identifier: UUID())
    }

    private init(on peer: any XPCPeerConnection, identifier: UUID) {
        guard let connection = peer as? XPCConnection else {
            preconditionFailure("An XPC side channel must be attached to a Mercury connection")
        }
        self.peer = peer
        self.connection = connection
        self.identifier = identifier
        connection.registerSideChannel(self)
    }

    deinit {
        connection.unregisterSideChannel(self)
    }

    public func setEventHandler(_ handler: @escaping (Result<XPCDictionary, XPCError>, any XPCPeerConnection) -> Void) {
        handlerLock.withLock(perform: { self.handler = handler })
    }

    public func send(message: XPCDictionary) {
        xpc_dictionary_set_string(message.object, Self.routingKey, identifier.uuidString)
        connection.send(message: message)
    }

    func receive(_ result: Result<XPCDictionary, XPCError>) {
        let callback = handlerLock.withLock(perform: { handler })
        callback?(result, peer)
    }

    public convenience init(from decoder: Decoder) throws {
        guard let peer = (decoder as? ObjectDecoder)?.peer else {
            throw XPCError(code: 1005, userInfo: [
                NSLocalizedDescriptionKey: "When decoding an XPCSideChannel, you must specify an underlying XPC peer connection for the decoder.",
            ])
        }
        let identifier = try decoder.singleValueContainer().decode(UUID.self)
        self.init(on: peer, identifier: identifier)
    }

    public func encode(to encoder: Encoder) throws {
        guard let encodingConnection = (encoder as? ObjectEncoder)?.connection, encodingConnection == connection else {
            throw XPCError(code: 1005, userInfo: [
                NSLocalizedDescriptionKey: "When encoding an XPCSideChannel, you must specify an underlying XPC peer connection for the encoder.",
            ])
        }
        var container = encoder.singleValueContainer()
        try container.encode(identifier)
    }
}
