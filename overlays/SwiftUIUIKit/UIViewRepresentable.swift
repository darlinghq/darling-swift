// UIViewRepresentable and UIHostingController of SwiftUI, written for Darling from Apple's public SwiftUI
// documentation; the requirement list follows OpenSwiftUI's declaration of the protocol (MIT).
//
// The UIKit side of SwiftUI is partial: a representable that is the root view of a hosting controller is shown,
// while one inside other SwiftUI content occupies no space, as Darling's SwiftUI draws with AppKit only.

import Foundation
import SwiftUI
import UIKit

@preconcurrency @MainActor
public protocol UIViewRepresentable: View where Body == Never {
	associatedtype UIViewType: UIView

	func makeUIView(context: Context) -> UIViewType
	func updateUIView(_ uiView: UIViewType, context: Context)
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

// The view of a mounted representable, with what has to run when it goes away.
private struct MountedView {
	let view: UIView
	let update: @MainActor (Any) -> Void
	let dismantle: @MainActor () -> Void
}

@MainActor
private func mount<R: UIViewRepresentable>(_ representable: R) -> MountedView {
	let context = UIViewRepresentableContext<R>(coordinator: representable.makeCoordinator())
	let view = representable.makeUIView(context: context)
	representable.updateUIView(view, context: context)
	return MountedView(view: view,
	                   update: { value in
	                       if let value = value as? R {
	                           value.updateUIView(view, context: context)
	                       }
	                   },
	                   dismantle: { R.dismantleUIView(view, coordinator: context.coordinator) })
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
	// content by the safe area. sizeThatFits(in:) is missing: the size of the content is not known here.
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

	open override func viewDidLoad() {
		super.viewDidLoad()
		if let representable = rootView as? any UIViewRepresentable {
			let mounted = mount(representable)
			mounted.view.frame = view.bounds
			mounted.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
			view.addSubview(mounted.view)
			self.mounted = mounted
		}
	}

	deinit {
		if let mounted {
			MainActor.assumeIsolated { mounted.dismantle() }
		}
	}
}
