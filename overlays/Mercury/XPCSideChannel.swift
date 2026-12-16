// Copyright (C) 2026 Lubos Dolezel

import Dispatch
import Foundation
import XPC

public final class XPCSideChannel: Codable {
    static let routingKey = "XPCSideChannel.uniqueIdentifier"

    let identifier: UUID
    private let connection: XPCConnection?
    private let stateLock = NSLock()
    private var handler: ((Result<XPCDictionary, XPCError>, any XPCPeerConnection) -> Void)?
    private var connections: [ObjectIdentifier: WeakConnection] = [:]

    private struct WeakConnection {
        weak var value: XPCConnection?
    }

    public static func anonymousListener() -> XPCSideChannel {
        XPCSideChannel(connection: nil, identifier: UUID())
    }

    public var isAnonymousListener: Bool { connection == nil }

    public convenience init(on peer: any XPCPeerConnection) {
        guard let connection = peer as? XPCConnection else {
            preconditionFailure("An XPC side channel must be attached to a Mercury connection")
        }
        self.init(connection: connection, identifier: UUID())
        let registered = register(on: connection)
        precondition(registered, "An XPC side channel already uses this identifier")
    }

    private init(connection: XPCConnection?, identifier: UUID) {
        self.connection = connection
        self.identifier = identifier
    }

    private func register(on connection: XPCConnection) -> Bool {
        guard connection.registerSideChannel(self) else { return false }
        stateLock.withLock(perform: {
            connections[ObjectIdentifier(connection)] = WeakConnection(value: connection)
        })
        return true
    }

    deinit {
        for connection in connections.values {
            connection.value?.unregisterSideChannel(self)
        }
    }

    public func setEventHandler(_ handler: @escaping (Result<XPCDictionary, XPCError>, any XPCPeerConnection) -> Void) {
        stateLock.withLock(perform: { self.handler = handler })
    }

    public func send(message: XPCDictionary) {
        prepareToSend(message).send(message: message)
    }

    public func send(
        message: XPCDictionary, replyQueue: DispatchQueue?,
        replyHandler: @escaping (Result<XPCDictionary, XPCError>) -> Void
    ) {
        prepareToSend(message).send(message: message, replyQueue: replyQueue, replyHandler: replyHandler)
    }

    private func prepareToSend(_ message: XPCDictionary) -> XPCConnection {
        guard let connection else { preconditionFailure("An anonymous XPC side channel only receives messages") }
        xpc_dictionary_set_string(message.object, Self.routingKey, identifier.uuidString)
        return connection
    }

    func receive(_ result: Result<XPCDictionary, XPCError>, on peer: any XPCPeerConnection) {
        let callback = stateLock.withLock(perform: { handler })
        callback?(result, peer)
    }

    public convenience init(from decoder: Decoder) throws {
        guard let connection = (decoder as? ObjectDecoder)?.peer as? XPCConnection else {
            throw XPCError(code: 1005, userInfo: [
                NSLocalizedDescriptionKey: "When decoding an XPCSideChannel, you must specify an underlying XPC peer connection for the decoder.",
            ])
        }
        let container = try decoder.singleValueContainer()
        let identifier = try container.decode(UUID.self)
        self.init(connection: connection, identifier: identifier)
        guard register(on: connection) else {
            throw DecodingError.dataCorruptedError(in: container,
                debugDescription: "An XPCSideChannel with identifier \(identifier) already exists on this peer connection.")
        }
    }

    public func encode(to encoder: Encoder) throws {
        guard let objectEncoder = encoder as? ObjectEncoder else {
            throw XPCError(code: 1005, userInfo: [
                NSLocalizedDescriptionKey: "XPCSideChannel can only be encoded using XPCObjectEncoder.",
            ])
        }
        guard let encodingConnection = objectEncoder.connection else {
            throw XPCError(code: 1005, userInfo: [
                NSLocalizedDescriptionKey: "When encoding an XPCSideChannel, you must specify an underlying XPC peer connection for the encoder.",
            ])
        }
        if isAnonymousListener && !register(on: encodingConnection) {
            throw EncodingError.invalidValue(self, .init(codingPath: encoder.codingPath,
                debugDescription: "An XPCSideChannel with identifier \(identifier) already exists on this peer connection."))
        }
        var container = encoder.singleValueContainer()
        try container.encode(identifier)
    }
}
