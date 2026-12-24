//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2019 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

// URLSessionWebSocketTask.Message, send(_:completionHandler:) and receive(completionHandler:) from swift
// release/5.4 stdlib/public/Darwin/Foundation/URLSession.swift. Apple's SDK refines the Objective-C methods
// for Swift (__send, __receiveMessage, __NSURLSessionWebSocketMessage) and names the class
// URLSessionWebSocketTask; Darling's header does neither, so the extension names the Objective-C class (the
// mangled names are the same) and the bodies call the methods by their plain imported names. Otherwise unchanged.

@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
extension NSURLSessionWebSocketTask {
    public enum Message {
        case data(Data)
        case string(String)
    }

    public func send(_ message: Message, completionHandler: @escaping (Error?) -> Void) {
        switch message {
        case .data(let data):
            send(NSURLSessionWebSocketMessage(data: data), completionHandler: completionHandler)
        case .string(let string):
            send(NSURLSessionWebSocketMessage(string: string), completionHandler: completionHandler)
        }
    }

    public func receive(completionHandler: @escaping (Result<Message, Error>) -> Void) {
        receiveMessage { message, error in
            switch (message, error) {
            case (.some(let message), nil):
                switch message.type {
                case .data:
                    completionHandler(.success(.data(message.data!)))
                case .string:
                    completionHandler(.success(.string(message.string!)))
                @unknown default:
                    break
                }
            case (nil, .some(let error)):
                completionHandler(.failure(error))
            case (_, _):
                fatalError("Only one of message or error should be nil")
            }
        }
    }
}
