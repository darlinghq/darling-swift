// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI
import UIKit

/// Shows a tip in a popover.
@MainActor @objc @preconcurrency
public final class TipUIPopoverViewController: UIViewController {
    private let tipID: String
    private var content: TipUIContent!
    private let presentation = Presentation()
    private let relay = PopoverDelegate()
    private var item: (any UIPopoverPresentationControllerSourceItem)?

    @preconcurrency public init(_ tip: any Tip, sourceItem: any UIPopoverPresentationControllerSourceItem,
                                actionHandler: @escaping @MainActor @Sendable (Tips.Action) -> Void = { _ in }) {
        tipID = tip.id
        super.init(nibName: nil, bundle: nil)
        // QUIRK: the background is a clear color by default. Tier 2 (black-box), macOS 26.7.3, overlays/tests/tipkit_uikit.swift.
        content = TipUIContent(tip: AnyTip(erasing: tip), arrowEdge: nil, cardStyle: Color.clear,
                               action: actionHandler) { [weak self] in self?.dismiss(animated: true) }
        content.cornerRadius = 0
        content.cardColor = .clear
        modalPresentationStyle = .popover
        item = sourceItem
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { nil }

    public override var popoverPresentationController: UIPopoverPresentationController? {
        super.popoverPresentationController
    }

    // UIKit uses this one to present the popover, and popoverPresentationController returns the same object.
    public override var presentationController: UIPresentationController? {
        let controller = super.presentationController
        // There is a new one each time that the popover is presented.
        if let popover = controller as? UIPopoverPresentationController, popover.delegate == nil {
            popover.delegate = relay
            popover.sourceItem = item
        }
        return controller
    }

    /// Receives the calls of the popover's delegate, except for the adaptive presentation style.
    public var presentationDelegate: (any UIPopoverPresentationControllerDelegate)? {
        get { relay.target }
        set { relay.target = newValue }
    }

    public var sourceItem: (any UIPopoverPresentationControllerSourceItem)? {
        get { item }
        set {
            item = newValue
            popoverPresentationController?.sourceItem = newValue
        }
    }

    public var imageSize: CGSize {
        get { content.imageSize }
        set { content.imageSize = newValue }
    }

    public var imageStyle: (any ShapeStyle)? {
        get { content.imageStyle }
        set { content.imageStyle = newValue }
    }

    public var backgroundStyle: any ShapeStyle {
        get { content.cardStyle }
        set { content.cardStyle = newValue; content.cardColor = nil }
    }

    public var backgroundColor: UIColor? {
        get { content.cardColor }
        set { content.cardColor = newValue }
    }

    public var viewStyle: any TipViewStyle {
        get { content.viewStyle }
        set { content.viewStyle = newValue }
    }

    public override func loadView() { view = content }

    /// The size of the tip while the popover is presented, unless the application set a size.
    public override var preferredContentSize: CGSize {
        get {
            let size = super.preferredContentSize
            return size == .zero && (isBeingPresented || viewIfLoaded?.window != nil) ? fittingSize : size
        }
        set { super.preferredContentSize = newValue }
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentation.show(tipID)
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        presentation.show(nil)
    }

    // GUESS: the largest width.
    private var fittingSize: CGSize {
        let natural = content.intrinsicContentSize
        return natural.width <= 320 ? natural : content.sizeThatFits(CGSize(width: 320, height: 0))
    }
}

/// Passes the calls on to the application's delegate.
// QUIRK: the presentation never adapts to another style, and the application's delegate is not asked about it.
// Tier 2 (black-box), macOS 26.7.3, overlays/tests/tipkit_uikit.swift.
@MainActor
private final class PopoverDelegate: NSObject, @preconcurrency UIPopoverPresentationControllerDelegate {
    weak var target: (any UIPopoverPresentationControllerDelegate)?

    func adaptivePresentationStyle(for controller: UIPresentationController) -> UIModalPresentationStyle { .none }

    func adaptivePresentationStyle(for controller: UIPresentationController,
                                   traitCollection: UITraitCollection) -> UIModalPresentationStyle { .none }

    func presentationControllerShouldDismiss(_ controller: UIPresentationController) -> Bool {
        target?.presentationControllerShouldDismiss?(controller) ?? true
    }

    func presentationControllerWillDismiss(_ controller: UIPresentationController) {
        target?.presentationControllerWillDismiss?(controller)
    }

    func presentationControllerDidDismiss(_ controller: UIPresentationController) {
        target?.presentationControllerDidDismiss?(controller)
    }

    func presentationControllerDidAttempt(toDismiss controller: UIPresentationController) {
        target?.presentationControllerDidAttempt?(toDismiss: controller)
    }

    func prepare(forPopoverPresentation controller: UIPopoverPresentationController) {
        target?.prepare?(forPopoverPresentation: controller)
    }
}
