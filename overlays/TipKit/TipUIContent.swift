// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI
import SwiftUIUIKit
import UIKit

/// A picture of a SwiftUI view. Darling's UIHostingController draws only a UIViewRepresentable, so the parts of a tip
/// are drawn with ImageRenderer.
@MainActor
private func picture(_ view: some View, width: CGFloat? = nil, _ traits: UITraitCollection) -> UIImage? {
    let scheme: ColorScheme = traits.userInterfaceStyle == .dark ? .dark : .light
    let renderer = ImageRenderer(content: view.environment(\.colorScheme, scheme))
    renderer.proposedSize = ProposedViewSize(width: width, height: nil)
    renderer.scale = max(1, UIScreen.main().scale)
    return renderer.cgImage.flatMap { UIImage(cgImage: $0, scale: renderer.scale, orientation: .up) }
}

/// What a TipUIView or a TipUIPopoverViewController shows.
@MainActor
final class TipUIContent: UIView {
    // GUESS: the distances, and the size of the close button.
    private static let margin: CGFloat = 16
    private static let gap: CGFloat = 8
    private static let closeSize: CGFloat = 24

    private let tip: AnyTip
    private let arrowEdge: Edge?
    private let action: @MainActor @Sendable (Tips.Action) -> Void
    private let close: @MainActor @Sendable () -> Void
    private var builtSize: CGSize?
    // The natural size, for the width 0, and the size for the last width: to measure means to draw.
    private var sizes: [CGFloat: CGSize] = [:]

    // The setters do not redraw at once: several of them are usually set together.
    var imageSize = TipCard.imageSize { didSet { rebuild() } }
    var cornerRadius = TipCard.cornerRadius { didSet { rebuild() } }
    var imageStyle: (any ShapeStyle)? { didSet { rebuild() } }
    var viewStyle: any TipViewStyle = MiniTipViewStyle() { didSet { rebuild() } }
    var cardStyle: any ShapeStyle { didSet { rebuild() } }
    /// Used in place of the style if it is set.
    var cardColor: UIColor? { didSet { rebuild() } }

    init(tip: AnyTip, arrowEdge: Edge?, cardStyle: any ShapeStyle,
         action: @escaping @MainActor @Sendable (Tips.Action) -> Void,
         close: @escaping @MainActor @Sendable () -> Void) {
        self.tip = tip
        self.arrowEdge = arrowEdge
        self.cardStyle = cardStyle
        self.action = action
        self.close = close
        super.init(frame: .zero)
        backgroundColor = nil
        isOpaque = false
    }

    required init?(coder: NSCoder) { nil }

    override var intrinsicContentSize: CGSize { size(width: 0) }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let bounded = size.width > 0 && size.width < CGFloat.greatestFiniteMagnitude
        let fitting = self.size(width: bounded ? size.width : 0)
        return CGSize(width: bounded ? size.width : fitting.width, height: fitting.height)
    }

    private func size(width: CGFloat) -> CGSize {
        if let known = sizes[width] { return known }
        let size = arrange(width: width > 0 ? width : nil).size
        sizes = sizes.filter { $0.key == 0 }
        sizes[width] = size
        return size
    }

    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        if previous?.userInterfaceStyle != traitCollection.userInterfaceStyle { rebuild() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard builtSize != bounds.size, bounds.width > 0, bounds.height > 0 else { return }
        builtSize = bounds.size
        subviews.forEach { $0.removeFromSuperview() }
        let card = UIImageView(image: picture(cardView(bounds.size), traitCollection))
        card.frame = bounds
        addSubview(card)
        for part in arrange(width: bounds.width).parts {
            part.view.frame = part.frame
            addSubview(part.view)
        }
    }

    private func rebuild() {
        builtSize = nil
        sizes = [:]
        invalidateIntrinsicContentSize()
        setNeedsLayout()
    }

    private func cardView(_ size: CGSize) -> some View {
        let style = cardColor.map { AnyShapeStyle(Color(uiColor: $0)) } ?? AnyShapeStyle(cardStyle)
        return TipShape(cornerRadius: cornerRadius, arrowEdge: arrowEdge).fill(style)
            .frame(width: size.width, height: size.height)
    }

    private struct Part {
        let view: UIView
        let frame: CGRect
    }

    /// The parts of the tip in the given width, or in the width that they need.
    private func arrange(width: CGFloat?) -> (size: CGSize, parts: [Part]) {
        let arrow = TipShape.insets(arrowEdge)
        let left = arrow.leading + Self.margin, right = arrow.trailing + Self.margin
        let top = arrow.top + Self.margin
        let inner = width.map { max(1, $0 - left - right) }
        let configuration = TipViewStyleConfiguration(
            tip: tip, imageSize: imageSize, imageStyle: imageStyle.map { AnyShapeStyle($0) }, action: action, close: close)
        var parts: [Part] = []
        var needed: CGFloat = 0
        var y = top

        guard viewStyle is MiniTipViewStyle else {
            // The controls of an application's own style are drawn, but they do not react.
            let image = picture(viewStyle.erasedBody(configuration), width: inner, traitCollection)
            let size = image?.size ?? .zero
            parts.append(Part(view: UIImageView(image: image), frame: CGRect(origin: CGPoint(x: left, y: y), size: size)))
            return (CGSize(width: left + size.width + right, height: y + size.height + Self.margin + arrow.bottom), parts)
        }

        var x = left
        var imageBottom = y
        if configuration.image != nil {
            let styled = imageStyle.map { AnyView(TipImage(configuration: configuration).foregroundStyle(AnyShapeStyle($0))) }
            if let image = picture(styled ?? AnyView(TipImage(configuration: configuration)), traitCollection) {
                parts.append(Part(view: UIImageView(image: image), frame: CGRect(origin: CGPoint(x: x, y: y), size: image.size)))
                x += image.size.width + Self.gap
                imageBottom = y + image.size.height
            }
        }
        let column = inner.map { max(1, $0 - (x - left) - Self.gap - Self.closeSize) }
        func add(_ image: UIImage?, _ view: (UIImage) -> UIView) {
            guard let image else { return }
            if y > top { y += Self.gap }
            parts.append(Part(view: view(image), frame: CGRect(origin: CGPoint(x: x, y: y), size: image.size)))
            y += image.size.height
            needed = max(needed, image.size.width)
        }
        add(picture(tip.title.bold(), width: column, traitCollection)) { UIImageView(image: $0) }
        if let message = tip.message { add(picture(message, width: column, traitCollection)) { UIImageView(image: $0) } }
        for item in configuration.actions {
            add(picture(item.label().foregroundStyle(Color.accentColor), width: column, traitCollection)) { image in
                button(image) { item.handler() }
            }
        }
        let size = CGSize(width: width ?? x + needed + Self.gap + Self.closeSize + right,
                          height: max(y, imageBottom, top + Self.closeSize) + Self.margin + arrow.bottom)
        let closeButton = button(picture(Text("\u{00d7}"), traitCollection)) { [tip, close] in
            tip.invalidate(reason: .tipClosed)
            close()
        }
        closeButton.accessibilityLabel = "Close"
        parts.append(Part(view: closeButton, frame: CGRect(x: size.width - right - Self.closeSize, y: top,
                                                           width: Self.closeSize, height: Self.closeSize)))
        return (size, parts)
    }

    private func button(_ image: UIImage?, _ handler: @escaping @MainActor () -> Void) -> UIButton {
        let button = UIButton(type: .custom)
        button.setImage(image, for: [])
        button.addAction(UIAction { _ in handler() }, for: .touchUpInside)
        return button
    }
}
