// SPDX-License-Identifier: GPL-3.0-or-later

import AppKit
import SwiftUI

@MainActor
public final class TipNSPopover: NSPopover {
    private let presentation = Presentation()
    private var tipID: String?
    private var content: TipContent?

    public var imageSize: CGSize = .zero {
        didSet {
            content?.imageSize = imageSize
            showContent()
        }
    }

    public var imageStyle: (any ShapeStyle)? {
        didSet {
            content?.imageStyle = imageStyle.map { AnyShapeStyle($0) }
            showContent()
        }
    }

    private func showContent() {
        if let content { (contentViewController as? NSHostingController<TipContent>)?.rootView = content }
    }

    public override var contentSize: NSSize {
        get { super.contentSize }
        set { super.contentSize = newValue }
    }

    @preconcurrency public required init(_ tip: any Tip, delegate: (any NSPopoverDelegate)? = nil,
                         actionHandler: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in }) {
        super.init()
        prepare(tip, delegate: delegate, actionHandler: actionHandler)
    }

    // Programs built for macOS 14 call this one.
    @_disfavoredOverload
    @preconcurrency public required init(_ tip: some Tip, delegate: (any NSPopoverDelegate)? = nil,
                         actionHandler: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in }) {
        super.init()
        prepare(tip, delegate: delegate, actionHandler: actionHandler)
    }

    private func prepare(_ tip: any Tip, delegate: (any NSPopoverDelegate)?,
                         actionHandler: @escaping @MainActor @Sendable (Tips.Action) -> Void) {
        self.delegate = delegate
        behavior = .transient
        tipID = tip.id
        // Observed rather than taken from the delegate, which belongs to the caller.
        for name in [NSPopover.didShowNotification, NSPopover.didCloseNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(visibilityChanged),
                                                   name: name, object: self)
        }
        let content = TipContent(tip: AnyTip(erasing: tip), action: actionHandler, close: { [weak self] in
            self?.performClose(nil)
        })
        self.content = content
        contentViewController = NSHostingController(rootView: content)
        contentSize = NSSize(width: 300, height: 160)
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // Did-show is posted again on every reposition.
    @objc private func visibilityChanged(_ notification: Notification) {
        presentation.show(notification.name == NSPopover.didShowNotification ? tipID : nil)
    }
}
