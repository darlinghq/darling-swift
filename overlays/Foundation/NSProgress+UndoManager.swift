// Written for Darling from the public Foundation interface (Progress and UndoManager
// Swift API that the Objective-C headers do not give).

@_exported import Foundation // Clang module

@available(macOS 10.10, iOS 8.0, watchOS 2.0, tvOS 9.0, *)
extension Progress {
    /// Makes the progress current for the duration of `work`, then resigns it, also when `work` throws.
    public func performAsCurrent<ReturnType>(withPendingUnitCount unitCount: Int64, using work: () throws -> ReturnType) rethrows -> ReturnType {
        becomeCurrent(withPendingUnitCount: unitCount)
        defer { resignCurrent() }
        return try work()
    }
}

@available(macOS 10.11, iOS 9.0, watchOS 2.0, tvOS 9.0, *)
extension NSUndoManager {
    @preconcurrency @MainActor
    public func registerUndo<TargetType>(withTarget target: TargetType, handler: @escaping @MainActor (TargetType) -> Void) where TargetType : AnyObject {
        __registerUndo(withTarget: target) { object in
            handler(object as! TargetType)
        }
    }

    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    @_alwaysEmitIntoClient @MainActor @preconcurrency
    public func setActionName(_ actionNameResource: LocalizedStringResource?) {
        _setActionNameLocalizedStringResource(actionNameResource)
    }

    // The macOS 26 body of `setActionName(_: LocalizedStringResource?)`, which the SDK inlines into
    // callers and which therefore binds this name. It resolves the resource like the SDK's own
    // fallback for older systems: localize it and set the plain text, or an empty name for nil.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    @usableFromInline
    @MainActor @preconcurrency
    internal func _setActionNameLocalizedStringResource(_ actionName: LocalizedStringResource?) {
        if let actionName {
            setActionName(String(AttributedString(localized: actionName).characters))
        } else {
            setActionName("")
        }
    }
}
