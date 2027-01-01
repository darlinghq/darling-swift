// Written for Darling from Apple's public documentation of UndoManager's notification messages.

@_exported import Foundation // Clang module

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, *)
extension UndoManager {
    public struct DidUndoChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UndoManager
        public static var name: Notification.Name { .NSUndoManagerDidUndoChange }
        public static func makeMessage(_ notification: Notification) -> Self? { Self() }
    }

    public struct DidRedoChangeMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UndoManager
        public static var name: Notification.Name { .NSUndoManagerDidRedoChange }
        public static func makeMessage(_ notification: Notification) -> Self? { Self() }
    }

    public struct DidOpenUndoGroupMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UndoManager
        public static var name: Notification.Name { .NSUndoManagerDidOpenUndoGroup }
        public static func makeMessage(_ notification: Notification) -> Self? { Self() }
    }

    public struct DidCloseUndoGroupMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UndoManager
        public static var name: Notification.Name { .NSUndoManagerDidCloseUndoGroup }
        public static func makeMessage(_ notification: Notification) -> Self? { Self() }
    }

    public struct WillCloseUndoGroupMessage: NotificationCenter.MainActorMessage {
        public typealias Subject = UndoManager
        public static var name: Notification.Name { .NSUndoManagerWillCloseUndoGroup }
        public static func makeMessage(_ notification: Notification) -> Self? { Self() }
    }
}
