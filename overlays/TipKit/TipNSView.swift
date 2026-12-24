// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

import AppKit
import SwiftUI

/// Shows a tip inside a view hierarchy. It is empty while the tip is not available.
@MainActor
public final class TipNSView: NSView {
    private var tip: AnyTip?
    private var action: @MainActor @Sendable (Tips.Action) -> Void = { _ in }
    private var observation: Task<Void, Never>?
    private var hosting: NSHostingView<AnyView>?
    private var isAvailable = false
    private let presentation = Presentation()

    /// Zero, the initial value, keeps the image's own size.
    public var imageSize: CGSize = .zero {
        didSet { render() }
    }

    public var viewStyle: any TipViewStyle = MiniTipViewStyle() {
        didSet { render() }
    }

    // The arrow edge is accepted, but no arrow is drawn.
    @preconcurrency public convenience init(_ tip: any Tip, arrowEdge: Edge? = nil,
                                            actionHandler: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in }) {
        self.init(frame: .zero)
        let erased = AnyTip(erasing: tip)
        self.tip = erased
        action = actionHandler
        update(erased.status)
        observation = Task { @MainActor [weak self] in
            for await status in erased.statusUpdates {
                guard let self, !Task.isCancelled else { return }
                self.update(status)
            }
        }
    }

    deinit {
        observation?.cancel()
    }

    public override var intrinsicContentSize: NSSize {
        hosting?.fittingSize ?? .zero
    }

    public override func layout() {
        super.layout()
        hosting?.frame = bounds
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        countDisplay()
    }

    private func update(_ status: Tips.Status) {
        let available = status == .available
        guard available != isAvailable else { return }
        isAvailable = available
        render()
        countDisplay()
    }

    private func countDisplay() {
        presentation.show(isAvailable && window != nil ? tip?.id : nil)
    }

    private func render() {
        guard isAvailable, let tip else {
            hosting?.removeFromSuperview()
            hosting = nil
            invalidateIntrinsicContentSize()
            return
        }
        let configuration = TipViewStyleConfiguration(tip: tip, imageSize: imageSize, action: action, close: {})
        let content = Self.body(of: viewStyle, configuration)
        if let hosting {
            hosting.rootView = content
        } else {
            let view = NSHostingView(rootView: content)
            view.frame = bounds
            addSubview(view)
            hosting = view
        }
        invalidateIntrinsicContentSize()
    }

    private static func body(of style: some TipViewStyle, _ configuration: TipViewStyleConfiguration) -> AnyView {
        AnyView(style.makeBody(configuration: configuration))
    }
}
