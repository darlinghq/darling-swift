// Copyright (C) 2026 Darling Developers
//
// The delegate of the private text formatting view controller: the symbols that programs import, under their exact
// names, and a delegate that is held weakly. The protocol is not in the macOS SDK, so this builds for Darling only.
import AppKit
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) { print("\(ok ? "PASS" : "FAIL"): \(what)"); if !ok { failures += 1 } }

final class Delegate: _NSTextFormattingViewController.Delegate {
    func _textFormattingViewController(_ controller: _NSTextFormattingViewController,
                                       controlFor key: _NSTextFormattingViewControllerComponentKey) -> NSControl? { nil }
    func _disabledComponentsForTextFormattingViewController(_ controller: _NSTextFormattingViewController)
        -> Set<_NSTextFormattingViewControllerComponentKey> { [] }
}

@MainActor func run() {
    let controller = _NSTextFormattingViewController()
    check(controller.delegate == nil, "a new controller has no delegate")
    autoreleasepool {
        let delegate = Delegate()
        controller.delegate = delegate
        check(controller.delegate === delegate, "the delegate is kept")
    }
    check(controller.delegate == nil, "it is not retained")

    let prefix = "$sSo31_NSTextFormattingViewControllerC6AppKitE"
    for suffix in ["8delegateAbCE8Delegate_pSgvs", "8DelegateMp",
            "8DelegateP05_textbcD0_10controlForSo9NSControlCSgAB_So01_abcD12ComponentKeyatFTq",
            "8DelegateP026_disabledComponentsForTextbcD0yShySo01_abcD12ComponentKeyaGABFTq"] {
        check(dlsym(UnsafeMutableRawPointer(bitPattern: -2), prefix + suffix) != nil, prefix + suffix)
    }
}

MainActor.assumeIsolated { run() }
exit(failures == 0 ? 0 : 1)
