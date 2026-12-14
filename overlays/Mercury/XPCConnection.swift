// Copyright (C) 2026 Lubos Dolezel

import Dispatch
import Foundation
import XPC
#if DARLING_MERCURY
@_implementationOnly import _SwiftXPCOverlayShims
#endif

open class XPCConnection: Hashable {
    let connection: xpc_connection_t
    private let targetQueue: DispatchQueue?
    private let sideChannelLock = NSLock()
    private var sideChannels: [UUID: WeakSideChannel] = [:]

    private struct WeakSideChannel {
        weak var value: XPCSideChannel?
        let identity: ObjectIdentifier

        init(_ value: XPCSideChannel) {
            self.value = value
            identity = ObjectIdentifier(value)
        }
    }

    init(connection: xpc_connection_t, targetQueue: DispatchQueue?) {
        self.connection = connection
        self.targetQueue = targetQueue
    }

    open func withUnsafeUnderlyingConnection<T>(_ body: (xpc_object_t) throws -> T) rethrows -> T {
        try body(connection)
    }

    public static func == (left: XPCConnection, right: XPCConnection) -> Bool {
        left.connection === right.connection
    }

    open func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(connection))
    }

    open func activate() {
        xpc_connection_activate(connection)
    }

    open func cancel() {
        xpc_connection_cancel(connection)
    }

    open func send(message: XPCDictionary) {
        xpc_connection_send_message(connection, message.object)
    }

    open func send(message: XPCDictionary, replyQueue: DispatchQueue?, replyHandler: @escaping (Result<XPCDictionary, XPCError>) -> Void) {
        // Darling's libxpc requires an explicit queue for replies.
        xpc_connection_send_message_with_reply(connection, message.object, replyQueue ?? targetQueue ?? DispatchQueue.global()) { reply in
            replyHandler(Self.dictionary(from: reply))
        }
    }

    public final func send<Value: Codable>(value: Value) throws {
        let message = try XPCObjectEncoder().encode(TypedMessage(value: value), connection: self)
        send(message: XPCDictionary(object: message))
    }

    public final func send<Value: Codable, Reply: Codable>(
        value: Value, replyQueue: DispatchQueue?, replyHandler: @escaping (Result<Reply, Error>) -> Void
    ) throws {
        try send(value: value, replyQueue: replyQueue, errorWrapperType: MessageError.self, replyHandler: replyHandler)
    }

    public final func send<Value: Codable, Reply: Codable, ErrorWrapper: DynamicCodable>(
        value: Value, replyQueue: DispatchQueue?, errorWrapperType: ErrorWrapper.Type,
        replyHandler: @escaping (Result<Reply, Error>) -> Void
    ) throws where ErrorWrapper.Wrapped == any Error {
        let message = try XPCObjectEncoder().encode(TypedMessage(value: value), connection: self)
        send(message: XPCDictionary(object: message), replyQueue: replyQueue) { result in
            switch result {
            case let .failure(error): replyHandler(.failure(error))
            case let .success(dictionary):
                do {
                    let reply = try XPCObjectDecoder().decode(
                        TypedReply<Reply, ErrorWrapper>.self, from: dictionary.object, peer: self as? any XPCPeerConnection
                    )
                    replyHandler(reply.result)
                } catch {
                    replyHandler(.failure(XPCError.unexpected("Decode error: \(error)")))
                }
            }
        }
    }

    func registerSideChannel(_ channel: XPCSideChannel) -> Bool {
        let conflictingChannel: XPCSideChannel? = sideChannelLock.withLock(perform: {
            let identifier = channel.identifier
            let currentEntry = sideChannels[identifier]
            if let current = currentEntry?.value, current !== channel {
                return current
            }
            sideChannels[identifier] = WeakSideChannel(channel)
            return nil
        })
        return conflictingChannel == nil
    }

    func unregisterSideChannel(_ channel: XPCSideChannel) {
        sideChannelLock.withLock(perform: {
            guard sideChannels[channel.identifier]?.identity == ObjectIdentifier(channel) else { return }
            sideChannels.removeValue(forKey: channel.identifier)
        })
    }

    func dispatchSideChannelEvent(_ result: Result<XPCDictionary, XPCError>) -> Bool {
        guard let peer = self as? any XPCPeerConnection else { return false }
        switch result {
        case let .success(message):
            guard let tag = message[XPCSideChannel.routingKey], let identifier = UUID(uuidString: tag) else {
                return false
            }
            let channel = sideChannelLock.withLock(perform: {
                let entry = sideChannels[identifier]
                return entry?.value
            })
            guard let channel else { return false }
            channel.receive(result, on: peer)
            return true
        case .failure:
            let channels = sideChannelLock.withLock(perform: { sideChannels.values.compactMap(\.value) })
            for channel in channels { channel.receive(result, on: peer) }
            return false
        }
    }

    static func dictionary(from object: xpc_object_t?) -> Result<XPCDictionary, XPCError> {
        guard let object else { return .failure(.connectionInvalid) }
        guard xpc_get_type(object) == ObjectType.dictionary else { return .failure(.received(object)) }
        return .success(XPCDictionary(object: object))
    }
}

private struct TypedMessage<Value: Codable>: Codable {
    let mangledTypeName: String
    let value: Value

    init(value: Value) {
        mangledTypeName = String(reflecting: Swift.type(of: value as Any))
        self.value = value
    }
}

private struct TypedReply<Value: Decodable, ErrorWrapper: DynamicCodable>: Decodable where ErrorWrapper.Wrapped == any Error {
    let result: Result<Value, Error>

    private enum CodingKeys: String, CodingKey {
        case response
        case error
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if container.contains(.error) {
            result = .failure(try container.decode(ErrorWrapper.self, forKey: .error).wrappedValue)
        } else {
            result = .success(try container.decode(Value.self, forKey: .response))
        }
    }
}

private struct MessageError: DynamicCodable {
    let wrappedValue: any Error
    static var supportedTypes: [any Codable.Type] { [NSErrorContainer.self] }

    init(wrappedValue: any Error) {
        self.wrappedValue = wrappedValue
    }

    private enum CodingKeys: String, CodingKey {
        case mangledTypeName
        case value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .mangledTypeName)
        guard type == String(reflecting: NSErrorContainer.self) else {
            throw DynamicCodableError.unsupportedType(name: type)
        }
        wrappedValue = try container.decode(NSErrorContainer.self, forKey: .value).rawValue
    }
}
