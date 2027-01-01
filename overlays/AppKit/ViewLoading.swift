// Copyright (C) 2026 Lubos Dolezel
//
// NSViewController.ViewLoading, the property wrapper that loads the view controller's view before the wrapped property
// is read or written.
//
// Provenance. Apple's public documentation (developer.apple.com/documentation/appkit/nsviewcontroller/viewloading):
// a generic struct with init() and init(wrappedValue:), macOS 13.3, loading the view before access. The enclosing-instance
// subscript is the Swift property wrapper mechanism (SE-0258), and its generic signature is the one the mangled names
// state. What is not documented and chosen here: an access made while the view is already being loaded by this wrapper
// does not load it again, and reading a property that was never given a value traps, as an implicitly unwrapped
// optional would.

@_exported import Foundation

@available(macOS 13.3, *)
extension NSViewController {
    /// Loads the view controller's view before the wrapped property is accessed.
    @propertyWrapper
    public struct ViewLoading<Value> {
        private var stored: Value?
        private var isLoading = false

        public init() {}

        public init(wrappedValue: Value) {
            stored = wrappedValue
        }

        @available(*, unavailable, message: "@ViewLoading can only be applied to properties of NSViewController subclasses")
        public var wrappedValue: Value {
            get { fatalError("unavailable") }
            set { fatalError("unavailable") }
        }

        public static subscript<EnclosingSelf: NSViewController>(
            _enclosingInstance object: EnclosingSelf,
            wrapped wrappedKeyPath: ReferenceWritableKeyPath<EnclosingSelf, Value>,
            storage storageKeyPath: ReferenceWritableKeyPath<EnclosingSelf, ViewLoading<Value>>
        ) -> Value {
            get {
                loadView(of: object, for: storageKeyPath)
                guard let value = object[keyPath: storageKeyPath].stored else {
                    preconditionFailure("A @ViewLoading property was read before it was given a value")
                }
                return value
            }
            set {
                loadView(of: object, for: storageKeyPath)
                object[keyPath: storageKeyPath].stored = newValue
            }
        }

        private static func loadView<EnclosingSelf: NSViewController>(
            of object: EnclosingSelf,
            for storageKeyPath: ReferenceWritableKeyPath<EnclosingSelf, ViewLoading<Value>>
        ) {
            guard !object.isViewLoaded, !object[keyPath: storageKeyPath].isLoading else { return }
            object[keyPath: storageKeyPath].isLoading = true
            defer { object[keyPath: storageKeyPath].isLoading = false }
            object.loadViewIfNeeded()
        }
    }
}
