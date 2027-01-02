// UIViewControllerRepresentable and _UIHostingView of SwiftUI, written for Darling from Apple's public SwiftUI
// documentation; the requirement list follows OpenSwiftUI's declaration of the protocol (MIT).

import Foundation
import SwiftUI
import UIKit

@preconcurrency @MainActor
public protocol UIViewControllerRepresentable: View where Body == Never {
	associatedtype UIViewControllerType: UIViewController

	func makeUIViewController(context: Context) -> UIViewControllerType
	func updateUIViewController(_ uiViewController: UIViewControllerType, context: Context)
	func _resetUIViewController(_ uiViewController: UIViewControllerType, coordinator: Coordinator, destroy: () -> Void)
	static func dismantleUIViewController(_ uiViewController: UIViewControllerType, coordinator: Coordinator)

	associatedtype Coordinator = Void

	func makeCoordinator() -> Coordinator
	func sizeThatFits(_ proposal: ProposedViewSize, uiViewController: UIViewControllerType, context: Context) -> CGSize?
	func _identifiedViewTree(in uiViewController: UIViewControllerType) -> _IdentifiedViewTree
	static func _layoutOptions(_ provider: UIViewControllerType) -> LayoutOptions

	typealias Context = UIViewControllerRepresentableContext<Self>
	typealias LayoutOptions = _PlatformViewRepresentableLayoutOptions
}

extension UIViewControllerRepresentable where Coordinator == () {
	public func makeCoordinator() -> Coordinator { return () }
}

extension UIViewControllerRepresentable {
	public func _resetUIViewController(
		_ uiViewController: UIViewControllerType,
		coordinator: Coordinator,
		destroy: () -> Void
	) {
		destroy()
	}

	public static func dismantleUIViewController(
		_ uiViewController: UIViewControllerType,
		coordinator: Coordinator
	) {}

	public func sizeThatFits(
		_ proposal: ProposedViewSize,
		uiViewController: UIViewControllerType,
		context: Context
	) -> CGSize? {
		nil
	}

	public func _identifiedViewTree(in uiViewController: UIViewControllerType) -> _IdentifiedViewTree { .empty }

	public static func _layoutOptions(_ provider: UIViewControllerType) -> LayoutOptions {
		LayoutOptions(rawValue: 1)
	}

	public var body: Never { fatalError("UIViewControllerRepresentable has no body") }

	// In a view hierarchy the representable is laid out as an EmptyView; _GraphValue holds only a reference to
	// the value, which EmptyView does not read.
	public nonisolated static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
		EmptyView._makeView(view: unsafeBitCast(view, to: _GraphValue<EmptyView>.self), inputs: inputs)
	}

	public nonisolated static func _makeViewList(view: _GraphValue<Self>, inputs: _ViewListInputs) -> _ViewListOutputs {
		EmptyView._makeViewList(view: unsafeBitCast(view, to: _GraphValue<EmptyView>.self), inputs: inputs)
	}
}

@preconcurrency @MainActor
public struct UIViewControllerRepresentableContext<Representable: UIViewControllerRepresentable> {
	public let coordinator: Representable.Coordinator
	public internal(set) var transaction: Transaction
	public internal(set) var environment: EnvironmentValues

	init(coordinator: Representable.Coordinator) {
		self.coordinator = coordinator
		transaction = Transaction()
		environment = EnvironmentValues()
	}

	public func animate(changes: () -> Void, completion: (() -> Void)? = nil) {
		changes()
		completion?()
	}
}

@MainActor
func mountController<R: UIViewControllerRepresentable>(
	_ representable: R,
	into container: UIView,
	parent: UIViewController?
) -> MountedView {
	let context = UIViewControllerRepresentableContext<R>(coordinator: representable.makeCoordinator())
	let controller = representable.makeUIViewController(context: context)
	let hasParent = parent != nil
	if let parent {
		parent.addChild(controller)
	}
	let childView = controller.view ?? UIView()
	childView.frame = container.bounds
	childView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
	container.addSubview(childView)
	var current = representable
	current.updateUIViewController(controller, context: context)
	if let parent {
		controller.didMove(toParent: parent)
	}
	return MountedView(
		view: childView,
		update: { value in
			if let value = value as? R {
				current = value
				value.updateUIViewController(controller, context: context)
			}
		},
		sizeThatFits: { size in
			current.sizeThatFits(proposedSize(for: size), uiViewController: controller, context: context)
				?? childView.sizeThatFits(size)
		},
		dismantle: {
			if hasParent {
				controller.willMove(toParent: nil)
			}
			controller.viewIfLoaded?.removeFromSuperview()
			if hasParent {
				if controller.parent != nil {
					controller.removeFromParent()
				} else {
					controller.didMove(toParent: nil)
				}
			}
			R.dismantleUIViewController(controller, coordinator: context.coordinator)
		}
	)
}

// Sizes are proposed to the content as UIHostingController proposes them, so a very large one counts as unspecified.
@preconcurrency @MainActor
open class _UIHostingView<Content: View>: UIView {
	private var mounted: MountedView?

	public var rootView: Content {
		didSet { mounted?.update(rootView) }
	}

	public var safeAreaRegions: SafeAreaRegions = .all
	// GUESS: ignored. A change of the drawn content's size always invalidates, as if this were true.
	public var invalidatesIntrinsicContentSizeOnIdealSizeChange: Bool = false

	public required init(rootView: Content) {
		self.rootView = rootView
		super.init(frame: .zero)
		self.mounted = mountRootView(rootView, into: self, parent: nil)
	}

	@available(*, unavailable)
	public required init?(coder: NSCoder) {
		return nil
	}

	open override var intrinsicContentSize: CGSize {
		mounted?.intrinsicContentSize?() ?? super.intrinsicContentSize
	}

	open override func sizeThatFits(_ size: CGSize) -> CGSize {
		if let mounted {
			return mounted.sizeThatFits(size)
		}
		return super.sizeThatFits(size)
	}

	private var input: DrawnInputView? { mounted?.view as? DrawnInputView }

	open override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
		let hit = super.hitTest(point, with: event)
		guard let input else { return hit }
		return input.hostHitTest(point, on: self, superResult: hit)
	}

	open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
		if input?.began(touches, on: self) != true {
			super.touchesBegan(touches, with: event)
		}
	}

	open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
		if input?.moved(touches) != true {
			super.touchesMoved(touches, with: event)
		}
	}

	open override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
		if input?.ended(touches) != true {
			super.touchesEnded(touches, with: event)
		}
	}

	open override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
		if input?.cancelled(touches) != true {
			super.touchesCancelled(touches, with: event)
		}
	}

	// Darling's own, asked when a drag starts under the toolbar: false lets it move the window.
	@objc(_darlingFollowsTouch:) func _darlingFollowsTouch(_ touch: UITouch) -> Bool {
		input?.follows(touch) == true
	}

	deinit {
		if let mounted {
			dismantleOnMain(mounted)
		}
	}
}
