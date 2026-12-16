// Copyright (C) 2026 Lubos Dolezel

import XPC

extension XPCDictionary {
    public var underlyingConnection: (any XPCPeerConnection)? {
        withUnsafeUnderlyingConnection { connection in
            connection.map { SystemXPCPeerConnection(borrowing: $0) }
        }
    }

    public func withUnsafeUnderlyingConnection<T>(_ body: (xpc_object_t?) throws -> T) rethrows -> T {
        let connection: xpc_object_t? = xpc_get_type(object) == ObjectType.dictionary
            ? xpc_dictionary_get_remote_connection(object) : nil
        return try body(connection)
    }

    public func createReply() -> XPCDictionary? {
        guard xpc_get_type(object) == ObjectType.dictionary else { return nil }
        let reply: xpc_object_t? = xpc_dictionary_create_reply(object)
        return reply.map { XPCDictionary(object: $0, sideChannelKey: sideChannelKey) }
    }

    public func sendReply() -> Bool {
        withUnsafeUnderlyingConnection { connection in
            guard let connection else { return false }
            let message: xpc_object_t
            if let reply = createReply() {
                // QUIRK: Sending an incoming dictionary replies with its current fields.
                // Observed on macOS 26.7.3 in dictionary-replies.swift.
                xpc_dictionary_apply(object) { key, value in
                    xpc_dictionary_set_value(reply.object, key, value)
                    return true
                }
                message = reply.object
            } else {
                // QUIRK: Without a reply right, Mercury sends an ordinary peer message.
                // Observed on macOS 26.7.3 in dictionary-replies.swift.
                message = object
            }
            xpc_connection_send_message(connection, message)
            return true
        }
    }
}
