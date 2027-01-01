// UIViewRepresentable and UIHostingController of SwiftUI, written for Darling from Apple's public SwiftUI
// documentation; the requirement list follows OpenSwiftUI's declaration of the protocol (MIT).
//
// The UIKit side of SwiftUI is partial: a hosting view or controller shows a representable that is its root view, and
// draws any other root with OpenSwiftUI's CAHostingLayer, which gets no input yet. A representable inside other
// SwiftUI content occupies no space.

import Foundation
import QuartzCore
@_spi(ForUIKitOnly) import SwiftUI
import UIKit

@preconcurrency @MainActor
public protocol UIViewRepresentable: View where Body == Never {
	associatedtype UIViewType: UIView

	func makeUIView(context: Context) -> UIViewType
	func updateUIView(_ uiView: UIViewType, context: Context)
	func _resetUIView(_ uiView: UIViewType, coordinator: Coordinator, destroy: () -> Void)
	static func dismantleUIView(_ uiView: UIViewType, coordinator: Coordinator)

	associatedtype Coordinator = Void

	func makeCoordinator() -> Coordinator
	func _identifiedViewTree(in uiView: UIViewType) -> _IdentifiedViewTree
	func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize?
	func _overrideSizeThatFits(_ size: inout CGSize, in proposedSize: _ProposedSize, uiView: UIViewType)
	func _overrideLayoutTraits(_ layoutTraits: inout _LayoutTraits, for uiView: UIViewType)
	static func _modifyBridgedViewInputs(_ inputs: inout _ViewInputs)
	static func _layoutOptions(_ provider: UIViewType) -> LayoutOptions

	typealias Context = UIViewRepresentableContext<Self>
	typealias LayoutOptions = _PlatformViewRepresentableLayoutOptions
}

extension UIViewRepresentable where Coordinator == () {
	public func makeCoordinator() -> Coordinator { return () }
}

extension UIViewRepresentable {
	public func _resetUIView(_ uiView: UIViewType, coordinator: Coordinator, destroy: () -> Void) {
		destroy()
	}

	public static func dismantleUIView(_ uiView: UIViewType, coordinator: Coordinator) {}
	public func _identifiedViewTree(in uiView: UIViewType) -> _IdentifiedViewTree { .empty }
	public func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize? { nil }
	public func _overrideSizeThatFits(_ size: inout CGSize, in proposedSize: _ProposedSize, uiView: UIViewType) {}
	public func _overrideLayoutTraits(_ layoutTraits: inout _LayoutTraits, for uiView: UIViewType) {}
	public static func _modifyBridgedViewInputs(_ inputs: inout _ViewInputs) {}
	public static func _layoutOptions(_ provider: UIViewType) -> LayoutOptions { LayoutOptions(rawValue: 0) }

	public var body: Never { fatalError("UIViewRepresentable has no body") }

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
public struct UIViewRepresentableContext<Representable: UIViewRepresentable> {
	public let coordinator: Representable.Coordinator
	public internal(set) var transaction: Transaction
	public internal(set) var environment: EnvironmentValues

	init(coordinator: Representable.Coordinator) {
		self.coordinator = coordinator
		transaction = Transaction()
		environment = EnvironmentValues()
	}
}

// The view of a mounted representable, with what has to run when it updates, sizes, or goes away.
struct MountedView {
	let view: UIView
	let update: @MainActor (Any) -> Void
	let sizeThatFits: @MainActor (CGSize) -> CGSize
	var intrinsicContentSize: (@MainActor () -> CGSize)? = nil
	let dismantle: @MainActor () -> Void
}

private struct UncheckedMounted: @unchecked Sendable {
	let mounted: MountedView
}

func dismantleOnMain(_ mounted: MountedView) {
	if Thread.isMainThread {
		MainActor.assumeIsolated { mounted.dismantle() }
	} else {
		let box = UncheckedMounted(mounted: mounted)
		DispatchQueue.main.async {
			MainActor.assumeIsolated { box.mounted.dismantle() }
		}
	}
}

// The proposal for UIHostingController.sizeThatFits(in:), as observed on macOS 26.7.3 (Mac Catalyst, black box): a
// dimension that is not a number or is at least 2777777 is unspecified, a negative one is 0.
func proposedSize(for size: CGSize) -> ProposedViewSize {
	func axis(_ value: CGFloat) -> CGFloat? {
		(value.isNaN || value >= 2_777_777) ? nil : max(value, 0)
	}
	return ProposedViewSize(width: axis(size.width), height: axis(size.height))
}

@MainActor
private func mount<R: UIViewRepresentable>(_ representable: R, into container: UIView) -> MountedView {
	let context = UIViewRepresentableContext<R>(coordinator: representable.makeCoordinator())
	let view = representable.makeUIView(context: context)
	view.frame = container.bounds
	view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
	container.addSubview(view)
	var current = representable
	current.updateUIView(view, context: context)
	return MountedView(
		view: view,
		update: { value in
			if let value = value as? R {
				current = value
				value.updateUIView(view, context: context)
			}
		},
		sizeThatFits: { size in
			current.sizeThatFits(proposedSize(for: size), uiView: view, context: context)
				?? view.sizeThatFits(size)
		},
		dismantle: {
			view.removeFromSuperview()
			R.dismantleUIView(view, coordinator: context.coordinator)
		}
	)
}

@MainActor
func mountRootView<Content: View>(
	_ rootView: Content,
	into container: UIView,
	parent: UIViewController?
) -> MountedView {
	if let representable = rootView as? any UIViewRepresentable {
		return mount(representable, into: container)
	}
	if let representable = rootView as? any UIViewControllerRepresentable {
		return mountController(representable, into: container, parent: parent)
	}
	return mountDrawn(rootView, into: container)
}

@MainActor private var reportedContentTypes: Set<ObjectIdentifier> = []

// Private, so that its overrides add no exported names.
private final class DrawnContentView<Content: View>: UIView {
	let hosting: CAHostingLayer<Content>

	init(rootView: Content) {
		var environment = EnvironmentValues()
		environment.locale = .current
		environment.calendar = .current
		environment.timeZone = .current
		hosting = CAHostingLayer(rootView: rootView, environment: environment)
		super.init(frame: .zero)
		// Hit tests then answer the view that hosts this one.
		isUserInteractionEnabled = false
		hosting.anchorPoint = .zero
		layer.addSublayer(hosting)
		hosting.observeSizeThatFitsChanges(proposal: .unspecified) { [weak self] _ in
			self?.superview?.invalidateIntrinsicContentSize()
		}
	}

	required init?(coder: NSCoder) {
		return nil
	}

	override func layoutSubviews() {
		super.layoutSubviews()
		CATransaction.begin()
		CATransaction.setDisableActions(true)
		hosting.frame = bounds
		let scale = window?.screen.scale ?? traitCollection.displayScale
		if scale > 0, hosting.contentsScale != scale {
			hosting.contentsScale = scale
			hosting.setNeedsLayout()
		}
		CATransaction.commit()
	}

	override func didMoveToWindow() {
		super.didMoveToWindow()
		setNeedsLayout()
	}
}

@MainActor
private func mountDrawn<Content: View>(_ rootView: Content, into container: UIView) -> MountedView {
	if reportedContentTypes.insert(ObjectIdentifier(Content.self)).inserted {
		NSLog("%@", "SwiftUI: a hosting view of \(Content.self) draws its content but does not handle input yet")
	}
	let view = DrawnContentView(rootView: rootView)
	view.frame = container.bounds
	view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
	container.addSubview(view)
	return MountedView(
		view: view,
		update: { value in
			if let value = value as? Content {
				view.hosting.rootView = value
				// The next render would be too late for a layout pass that comes first.
				view.superview?.invalidateIntrinsicContentSize()
			}
		},
		sizeThatFits: { view.hosting.sizeThatFits(proposedSize(for: $0)) },
		intrinsicContentSize: { view.hosting.sizeThatFits(.unspecified) },
		dismantle: { view.removeFromSuperview() }
	)
}

// A controller's view, which reports the size of its content. Private, so that its overrides add no exported names.
@preconcurrency @MainActor
private final class ControllerRootView: UIView {
	var content: (@MainActor () -> MountedView?)?

	override var intrinsicContentSize: CGSize {
		content?()?.intrinsicContentSize?() ?? super.intrinsicContentSize
	}

	override func sizeThatFits(_ size: CGSize) -> CGSize {
		content?()?.sizeThatFits(size) ?? super.sizeThatFits(size)
	}
}

public struct UIHostingControllerSizingOptions: OptionSet, Sendable {
	public let rawValue: Int

	public init(rawValue: Int) { self.rawValue = rawValue }

	public static let preferredContentSize = UIHostingControllerSizingOptions(rawValue: 1 << 0)
	public static let intrinsicContentSize = UIHostingControllerSizingOptions(rawValue: 1 << 1)
}

@preconcurrency @MainActor
open class UIHostingController<Content: View>: UIViewController {
	private var mounted: MountedView?

	public var rootView: Content {
		didSet { mounted?.update(rootView) }
	}

	// These options are only remembered: Darling neither sizes the controller by its content nor insets the
	// content by the safe area.
	public var sizingOptions: UIHostingControllerSizingOptions = []
	public final var safeAreaRegions: SafeAreaRegions = .all
	public var _disableSafeArea = false

	public init(rootView: Content) {
		self.rootView = rootView
		super.init(nibName: nil, bundle: nil)
	}

	public init?(coder: NSCoder, rootView: Content) {
		self.rootView = rootView
		super.init(coder: coder)
	}

	@available(*, unavailable)
	public required init?(coder: NSCoder) {
		return nil
	}

	open override func loadView() {
		super.loadView()
		// Only the empty view a controller makes for itself is replaced: anything else may hold content.
		if nibName == nil, storyboard == nil, let plain = view, type(of: plain) == UIView.self, plain.subviews.isEmpty {
			let container = ControllerRootView(frame: plain.frame)
			container.autoresizingMask = plain.autoresizingMask
			container.backgroundColor = plain.backgroundColor
			container.content = { [weak self] in self?.mounted }
			view = container
		}
	}

	open override func viewDidLoad() {
		super.viewDidLoad()
		if let previous = mounted {
			self.mounted = nil
			previous.dismantle()
		}
		self.mounted = mountRootView(rootView, into: view, parent: self)
	}

	open func sizeThatFits(in size: CGSize) -> CGSize {
		loadViewIfNeeded()
		if let mounted {
			return mounted.sizeThatFits(size)
		}
		return view.sizeThatFits(size)
	}

	deinit {
		if let mounted {
			dismantleOnMain(mounted)
		}
	}
}
