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

    // The documented behaviour of `setActionName(_:)` is to name the current undo or redo action with a
    // string. The public docs do not say more for a LocalizedStringResource, so this is the simplest form:
    // localize the resource with `String(localized:)` and set that text, or clear the name for nil.
    @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
    @usableFromInline
    @MainActor @preconcurrency
    internal func _setActionNameLocalizedStringResource(_ actionName: LocalizedStringResource?) {
        setActionName(actionName.map { String(localized: $0) } ?? "")
    }
}
