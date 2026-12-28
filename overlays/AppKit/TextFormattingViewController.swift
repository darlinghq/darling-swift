// Copyright (C) 2026 Darling Developers
//
// The delegate of the private class _NSTextFormattingViewController. The names and signatures are those in the symbols
// that programs import. The protocol is for classes only: on macOS 26.7.3 the size of its existential is 16 bytes.
// GUESS: the isolation, which is that of UIKit's documented UITextFormattingViewController.Delegate, and that the
// delegate is held weakly.

@_exported import AppKit
@_exported import Foundation
import ObjectiveC

private final class DelegateBox {
    weak var delegate: _NSTextFormattingViewController.Delegate?

    init(_ delegate: _NSTextFormattingViewController.Delegate) { self.delegate = delegate }
}

private let delegateKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))

extension _NSTextFormattingViewController {
    @MainActor @preconcurrency
    public protocol Delegate: AnyObject {
        func _textFormattingViewController(_ controller: _NSTextFormattingViewController,
                                           controlFor key: _NSTextFormattingViewControllerComponentKey) -> NSControl?
        func _disabledComponentsForTextFormattingViewController(_ controller: _NSTextFormattingViewController)
            -> Set<_NSTextFormattingViewControllerComponentKey>
    }

    // GUESS: nothing asks the delegate, because Darling's controller is a stub without components. It is only kept.
    public var delegate: Delegate? {
        get { (objc_getAssociatedObject(self, delegateKey) as? DelegateBox)?.delegate }
        set {
            objc_setAssociatedObject(self, delegateKey, newValue.map { DelegateBox($0) },
                                     .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }
}
