// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI
import UIKit

/// Shows a tip inside a view hierarchy.
// QUIRK: the tip is shown whatever its status is: the owner adds and removes the view. Tier 2 (black-box), macOS
// 26.7.3, overlays/tests/tipkit_uikit.swift.
@MainActor @objc @preconcurrency
public final class TipUIView: UIView {
    private let tipID: String
    private let content: TipUIContent
    private let presentation = Presentation()
    private var laidOutWidth: CGFloat = 0

    @preconcurrency public init(_ tip: any Tip, arrowEdge: Edge? = nil,
                                actionHandler: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in }) {
        tipID = tip.id
        content = TipUIContent(tip: AnyTip(erasing: tip), arrowEdge: arrowEdge, cardStyle: TipCard.background,
                               action: actionHandler, close: {})
        super.init(frame: .zero)
        addSubview(content)
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { nil }

    public var imageSize: CGSize {
        get { content.imageSize }
        set { content.imageSize = newValue; invalidateIntrinsicContentSize() }
    }

    public var cornerRadius: CGFloat {
        get { content.cornerRadius }
        set { content.cornerRadius = newValue }
    }

    public var imageStyle: (any ShapeStyle)? {
        get { content.imageStyle }
        set { content.imageStyle = newValue }
    }

    public var backgroundStyle: any ShapeStyle {
        get { content.cardStyle }
        set { content.cardStyle = newValue }
    }

    public var viewStyle: any TipViewStyle {
        get { content.viewStyle }
        set { content.viewStyle = newValue; invalidateIntrinsicContentSize() }
    }

    /// The color of the card, in place of the background style.
    public override var backgroundColor: UIColor? {
        get { content.cardColor }
        set { content.cardColor = newValue }
    }

    /// The natural width, and the height for the width that the view has.
    public override var intrinsicContentSize: CGSize {
        let natural = content.intrinsicContentSize
        guard laidOutWidth > 0, laidOutWidth < natural.width else { return natural }
        return CGSize(width: natural.width, height: content.sizeThatFits(CGSize(width: laidOutWidth, height: 0)).height)
    }

    public override func sizeThatFits(_ size: CGSize) -> CGSize { content.sizeThatFits(size) }

    public override func layoutSubviews() {
        super.layoutSubviews()
        content.frame = bounds
        if bounds.width != laidOutWidth {
            laidOutWidth = bounds.width
            invalidateIntrinsicContentSize()
        }
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        presentation.show(window != nil ? tipID : nil)
    }
}
