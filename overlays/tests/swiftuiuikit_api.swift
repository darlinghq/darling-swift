// SPDX-License-Identifier: GPL-3.0-or-later

// Unit test for SwiftUIUIKit: UIViewRepresentable._resetUIView, UIViewControllerRepresentable,
// UIHostingController.sizeThatFits(in:), _UIHostingView, DynamicTypeSize/UIContentSizeCategory,
// LayoutDirection, UserInterfaceSizeClass, UIColor(Color), ImageRenderer UIKit extensions, and the drawing of other
// SwiftUI content by hosting views and controllers. A Mac Catalyst program: it runs inside UIApplicationMain.

import CoreGraphics
import Darwin
import Foundation
import SwiftUI
import SwiftUIUIKit
import UIKit

private final class LifecycleLog {
	var events: [String] = []
	weak var lastChildVC: ProbeChildVC?
}

private final class TestCoordinator {
	let tag: String
	let log: LifecycleLog
	init(tag: String, log: LifecycleLog) { self.tag = tag; self.log = log }
}

private final class SizingView: UIView {
	var preferredSize: CGSize = CGSize(width: 44, height: 22)
	override func sizeThatFits(_ size: CGSize) -> CGSize {
		CGSize(width: min(size.width, preferredSize.width), height: min(size.height, preferredSize.height))
	}
}

private struct ProbeViewRep: UIViewRepresentable {
	let value: Int
	let customSize: CGSize?
	let log: LifecycleLog

	func makeCoordinator() -> TestCoordinator {
		log.events.append("view:makeCoordinator")
		return TestCoordinator(tag: "v", log: log)
	}

	func makeUIView(context: Context) -> SizingView {
		log.events.append("view:make:\(context.coordinator.tag)")
		let v = SizingView(frame: .zero)
		v.tag = value
		return v
	}

	func updateUIView(_ uiView: SizingView, context: Context) {
		log.events.append("view:update:\(value):\(context.coordinator.tag)")
		uiView.tag = value
	}

	func sizeThatFits(_ proposal: ProposedViewSize, uiView: SizingView, context: Context) -> CGSize? {
		if let customSize {
			let w = proposal.width.map { min($0, customSize.width) } ?? customSize.width
			let h = proposal.height.map { min($0, customSize.height) } ?? customSize.height
			return CGSize(width: w, height: h)
		}
		return nil
	}

	static func dismantleUIView(_ uiView: SizingView, coordinator: TestCoordinator) {
		coordinator.log.events.append("view:dismantle:\(coordinator.tag):superviewNil=\(uiView.superview == nil)")
		uiView.tag = -1
	}
}

private struct DefaultViewRep: UIViewRepresentable {
	func makeUIView(context: Context) -> UIView { UIView(frame: .zero) }
	func updateUIView(_ uiView: UIView, context: Context) {}
}

private final class ProbeChildVC: UIViewController {
	var value: Int = 0
	var log: LifecycleLog?
	override func loadView() {
		let v = SizingView(frame: .zero)
		v.preferredSize = CGSize(width: 80, height: 40)
		self.view = v
	}
	override func willMove(toParent parent: UIViewController?) {
		super.willMove(toParent: parent)
		log?.events.append("vc:willMove:\(parent == nil ? "nil" : "parent")")
	}
	override func didMove(toParent parent: UIViewController?) {
		super.didMove(toParent: parent)
		log?.events.append("vc:didMove:\(parent == nil ? "nil" : "parent"):hasSuperview=\(viewIfLoaded?.superview != nil)")
	}
}

private struct ProbeVCRep: UIViewControllerRepresentable {
	let value: Int
	let customSize: CGSize?
	let log: LifecycleLog

	func makeCoordinator() -> TestCoordinator {
		log.events.append("vc:makeCoordinator")
		return TestCoordinator(tag: "c", log: log)
	}

	func makeUIViewController(context: Context) -> ProbeChildVC {
		log.events.append("vc:make:\(context.coordinator.tag)")
		let vc = ProbeChildVC(nibName: nil, bundle: nil)
		vc.value = value
		vc.log = log
		log.lastChildVC = vc
		return vc
	}

	func updateUIViewController(_ uiViewController: ProbeChildVC, context: Context) {
		log.events.append("vc:update:\(value):\(context.coordinator.tag)")
		uiViewController.value = value
		var animSteps: [String] = []
		context.animate(changes: { animSteps.append("changes") }, completion: { animSteps.append("done") })
		if animSteps == ["changes", "done"] { log.events.append("vc:animate-ok") }
		context.animate(changes: { animSteps.append("no-comp") })
	}

	func sizeThatFits(_ proposal: ProposedViewSize, uiViewController: ProbeChildVC, context: Context) -> CGSize? {
		if let customSize {
			let w = proposal.width.map { min($0, customSize.width) } ?? customSize.width
			let h = proposal.height.map { min($0, customSize.height) } ?? customSize.height
			return CGSize(width: w, height: h)
		}
		return nil
	}

	static func dismantleUIViewController(_ uiViewController: ProbeChildVC, coordinator: TestCoordinator) {
		coordinator.log.events.append("vc:dismantle:\(coordinator.tag):superviewNil=\(uiViewController.viewIfLoaded?.superview == nil)")
	}
}

// Darling's headers do not say for every Create function who owns the result.
private func owned<T: AnyObject>(_ value: Unmanaged<T>?) -> T? { value?.takeRetainedValue() }
private func owned<T: AnyObject>(_ value: T?) -> T? { value }

// One pixel of a view's layer tree, row 0 on top.
@MainActor private func pixel(_ view: UIView, _ x: Int, _ y: Int) -> (r: Int, g: Int, b: Int) {
	let w = Int(view.bounds.width), h = Int(view.bounds.height)
	var data = [UInt8](repeating: 0, count: w * h * 4)
	data.withUnsafeMutableBytes { bytes in
		guard let space = owned(CGColorSpaceCreateDeviceRGB()),
		      let context = owned(CGBitmapContextCreate(bytes.baseAddress, w, h, 8, w * 4, space,
		                          CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))) else { return }
		CGContextTranslateCTM(context, 0, CGFloat(h))
		CGContextScaleCTM(context, 1, -1)
		view.layer.render(in: context)
	}
	let i = (y * w + x) * 4
	return (Int(data[i]), Int(data[i + 1]), Int(data[i + 2]))
}

private func isRed(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.r > 180 && p.g < 110 && p.b < 110 }
private func isGreen(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.g > 150 && p.r < 120 && p.b < 120 }
private func isBlue(_ p: (r: Int, g: Int, b: Int)) -> Bool { p.b > 180 && p.r < 90 }

// renderInContext: lays out and draws what is pending by itself, so a redraw check needs this first.
@MainActor private func pending(_ layer: CALayer) -> Bool {
	layer.needsLayout() || layer.needsDisplay() || (layer.sublayers ?? []).contains { pending($0) }
}

@MainActor private func spin(_ seconds: Double) {
	let end = Date().addingTimeInterval(seconds)
	while Date() < end {
		_ = RunLoop.main.run(mode: .default, before: min(end, Date().addingTimeInterval(0.05)))
	}
}

private final class Change {
	var run: (() -> Void)?
}

private struct StateColor: View {
	let change: Change
	@State var changed = false
	var body: some View {
		(changed ? Color.green : Color.red).onAppear { change.run = { changed = true } }
	}
}

private struct DefaultVCRep: UIViewControllerRepresentable {
	func makeUIViewController(context: Context) -> UIViewController { UIViewController(nibName: nil, bundle: nil) }
	func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}

@main
struct Main {
	@MainActor static var checks = 0
	@MainActor static var failures = 0

	@MainActor static func check(_ ok: Bool, _ name: String, _ detail: Any = "") {
		checks += 1
		if !ok { failures += 1; print("FAILED: \(name): \(detail)") } else { print("ok: \(name)") }
		fflush(stdout)
	}

	@MainActor static func testViewRepresentable() {
		let defRep = DefaultViewRep()
		var destroyed = 0
		defRep._resetUIView(UIView(frame: .zero), coordinator: defRep.makeCoordinator()) { destroyed += 1 }
		check(destroyed == 1, "UIViewRepresentable._resetUIView default calls destroy once", destroyed)

		let log = LifecycleLog()
		weak var weakHost: UIHostingController<ProbeViewRep>?
		weak var weakChildView: SizingView?
		autoreleasepool {
			let host = UIHostingController(rootView: ProbeViewRep(value: 1, customSize: CGSize(width: 120, height: 60), log: log))
			weakHost = host
			check(host.sizeThatFits(in: CGSize(width: 200, height: 200)) == CGSize(width: 120, height: 60), "sizeThatFits custom")
			check(host.sizeThatFits(in: CGSize(width: CGFloat.infinity, height: 50)) == CGSize(width: 120, height: 50), "sizeThatFits infinity")
			check(host.sizeThatFits(in: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .nan)) == CGSize(width: 120, height: 60),
			      "sizeThatFits greatestFiniteMagnitude/nan -> nil proposal")
			check(host.sizeThatFits(in: CGSize(width: -1, height: 40)) == CGSize(width: 0, height: 40), "sizeThatFits negative width -> 0")
			check(host.sizeThatFits(in: CGSize(width: 100, height: 2_777_777)) == CGSize(width: 100, height: 60),
			      "sizeThatFits 2777777 -> nil proposal")
			let sub = host.view.subviews.first as? SizingView
			weakChildView = sub
			check(sub?.tag == 1, "UIHostingController mounts UIViewRepresentable", sub?.tag ?? -99)

			host.rootView = ProbeViewRep(value: 2, customSize: nil, log: log)
			check(sub?.tag == 2, "UIHostingController updates UIViewRepresentable", sub?.tag ?? -99)
			check(host.sizeThatFits(in: CGSize(width: 100, height: 100)) == CGSize(width: 44, height: 22), "sizeThatFits UIView fallback")
		}
		check(weakHost == nil && weakChildView == nil, "UIHostingController<UIViewRepresentable> deallocates cleanly")
		check(log.events == ["view:makeCoordinator", "view:make:v", "view:update:1:v", "view:update:2:v", "view:dismantle:v:superviewNil=true"],
		      "UIViewRepresentable lifecycle incl. dismantleUIView", log.events)
	}

	@MainActor static func testViewControllerRepresentable() {
		let defRep = DefaultVCRep()
		let plainVC = UIViewController(nibName: nil, bundle: nil)
		let coord: Void = defRep.makeCoordinator()
		var destroyed = 0
		defRep._resetUIViewController(plainVC, coordinator: coord) { destroyed += 1 }
		check(destroyed == 1, "UIViewControllerRepresentable._resetUIViewController calls destroy once", destroyed)
		DefaultVCRep.dismantleUIViewController(plainVC, coordinator: coord)
		check(DefaultVCRep._layoutOptions(plainVC).rawValue == 1, "_layoutOptions rawValue == 1")
		_ = defRep._identifiedViewTree(in: plainVC)

		let log = LifecycleLog()
		weak var weakHost: UIHostingController<ProbeVCRep>?
		weak var weakChildVC: ProbeChildVC?
		autoreleasepool {
			let host = UIHostingController(rootView: ProbeVCRep(value: 10, customSize: CGSize(width: 150, height: 90), log: log))
			weakHost = host
			check(host.sizeThatFits(in: CGSize(width: 300, height: 300)) == CGSize(width: 150, height: 90), "VC sizeThatFits custom")
			let child = host.children.first as? ProbeChildVC
			weakChildVC = child
			check(child != nil && child?.parent === host && child?.view.superview === host.view, "child VC containment wired")
			check(log.events.contains("vc:didMove:parent:hasSuperview=true"), "didMove(toParent:) runs after addSubview", log.events)
			host.rootView = ProbeVCRep(value: 20, customSize: nil, log: log)
			check(child?.value == 20 && host.sizeThatFits(in: CGSize(width: 200, height: 200)) == CGSize(width: 80, height: 40), "VC update & fallback")
			host.view = nil
			_ = host.view
			check(host.children.count == 1, "view reload dismantles prior child VC without leaking", host.children.count)
			weakChildVC = host.children.first as? ProbeChildVC
		}
		check(weakHost == nil && weakChildVC == nil, "UIHostingController<VC> deallocates without retain cycle")
		check(log.events.contains("vc:willMove:nil") && log.events.contains("vc:didMove:nil:hasSuperview=false"),
		      "VC deinit completes willMove(nil) + didMove(nil)", log.events)
		check(log.events.contains("vc:dismantle:c:superviewNil=true"), "dismantleUIViewController called after superview removal", log.events)
		check(log.events.contains("vc:animate-ok"), "UIViewControllerRepresentableContext.animate runs changes + completion")
	}

	@MainActor static func testHostingView() {
		let vLog = LifecycleLog()
		weak var weakHV: _UIHostingView<ProbeViewRep>?
		autoreleasepool {
			let hv = _UIHostingView(rootView: ProbeViewRep(value: 7, customSize: CGSize(width: 60, height: 30), log: vLog))
			weakHV = hv
			check(hv.safeAreaRegions == .all, "_UIHostingView default safeAreaRegions")
			hv.safeAreaRegions = []
			check(hv.safeAreaRegions == [], "_UIHostingView safeAreaRegions setter")
			check(!hv.invalidatesIntrinsicContentSizeOnIdealSizeChange, "_UIHostingView default invalidatesIntrinsic")
			hv.invalidatesIntrinsicContentSizeOnIdealSizeChange = true
			check(hv.invalidatesIntrinsicContentSizeOnIdealSizeChange, "_UIHostingView invalidatesIntrinsic setter")
			check(hv.sizeThatFits(CGSize(width: 200, height: 200)) == CGSize(width: 60, height: 30), "_UIHostingView sizeThatFits")
			hv.rootView = ProbeViewRep(value: 8, customSize: nil, log: vLog)
			check((hv.subviews.first as? SizingView)?.tag == 8, "_UIHostingView rootView update")
		}
		check(weakHV == nil && vLog.events.contains("view:dismantle:v:superviewNil=true"), "_UIHostingView<View> dismantles cleanly")

		let vcLog = LifecycleLog()
		weak var weakHVVC: _UIHostingView<ProbeVCRep>?
		autoreleasepool {
			let hv = _UIHostingView(rootView: ProbeVCRep(value: 3, customSize: CGSize(width: 70, height: 35), log: vcLog))
			weakHVVC = hv
			check(hv.subviews.count == 1 && hv.sizeThatFits(CGSize(width: 200, height: 200)) == CGSize(width: 70, height: 35),
			      "_UIHostingView<VC> mounts and sizes")
			hv.rootView = ProbeVCRep(value: 4, customSize: nil, log: vcLog)
		}
		check(weakHVVC == nil && vcLog.lastChildVC == nil && vcLog.events.contains("vc:dismantle:c:superviewNil=true"),
		      "_UIHostingView<VC> dismantles and deallocates cleanly")

		let sHV = _UIHostingView(rootView: Text("Hello")).sizeThatFits(CGSize(width: 100, height: 40))
		let sHC = UIHostingController(rootView: Text("Hello")).sizeThatFits(in: CGSize(width: 100, height: 40))
		check(sHV.width.isFinite && sHV.height.isFinite && sHV.width >= 0 && sHV.height >= 0 &&
		      sHC.width.isFinite && sHC.height.isFinite && sHC.width >= 0 && sHC.height >= 0,
		      "Non-representable hosting sizes are finite non-negative", (sHV, sHC))
	}

	@MainActor static func testDrawnContent(_ root: UIView) {
		let text = _UIHostingView(rootView: Text("Hello"))
		let textSize = text.sizeThatFits(CGSize(width: 200, height: 100))
		check(textSize.width > 0 && textSize.height > 0, "_UIHostingView<Text> sizeThatFits above zero", textSize)
		check(text.intrinsicContentSize.width > 0 && text.intrinsicContentSize.height > 0,
		      "_UIHostingView<Text> intrinsicContentSize above zero", text.intrinsicContentSize)
		let controller = UIHostingController(rootView: Text("Hello"))
		let controllerSize = controller.sizeThatFits(in: CGSize(width: 200, height: 100))
		check(controllerSize.width > 0 && controllerSize.height > 0, "UIHostingController<Text> sizeThatFits above zero",
		      controllerSize)
		let intrinsic = controller.view.intrinsicContentSize, fitting = controller.view.sizeThatFits(CGSize(width: 200, height: 100))
		check(intrinsic.width > 0 && intrinsic.height > 0 && fitting == controllerSize,
		      "UIHostingController view reports the size of its content", (intrinsic, fitting))

		// A subclass's own views stay, whether it adds them before viewDidLoad or makes the root view itself.
		let early = EarlySubviewController(rootView: Text("Hello"))
		early.loadViewIfNeeded()
		check(early.own.superview === early.view, "subview added before super.viewDidLoad stays")
		let custom = OwnViewController(rootView: Text("Hello"))
		custom.loadViewIfNeeded()
		check(custom.own.superview === custom.view, "subview of a subclass's loadView stays")

		// Before any render: the new size and the invalidation are both there at once.
		let counting = CountingHostingView(rootView: Text("Hi"))
		root.addSubview(counting)
		let short = counting.intrinsicContentSize
		counting.invalidations = 0
		counting.rootView = Text("A much longer line of text")
		check(counting.invalidations > 0 && counting.intrinsicContentSize.width > short.width,
		      "rootView change invalidates the intrinsic size", (counting.invalidations, short))
		counting.removeFromSuperview()

		weak var weakStack: UIView?
		weak var weakStackLayer: CALayer?
		autoreleasepool {
			let view = _UIHostingView(rootView: VStack(spacing: 0) { Color.red; Color.blue })
			weakStack = view
			view.frame = CGRect(x: 0, y: 0, width: 40, height: 40)
			root.addSubview(view)
			spin(0.5)
			weakStackLayer = view.subviews.first?.layer.sublayers?.first
			check(isRed(pixel(view, 20, 10)) && isBlue(pixel(view, 20, 30)), "drawn stack: colour, top and bottom",
			      (pixel(view, 20, 10), pixel(view, 20, 30)))
			check(view.hitTest(CGPoint(x: 20, y: 20), with: nil) === view, "hit test answers the hosting view")
			view.frame = CGRect(x: 0, y: 0, width: 40, height: 80)
			spin(0.5)
			check(!pending(view.layer), "second bounds: nothing pending")
			check(isRed(pixel(view, 20, 30)) && isBlue(pixel(view, 20, 60)), "second bounds give a second layout",
			      (pixel(view, 20, 30), pixel(view, 20, 60)))
			view.removeFromSuperview()
		}

		let change = Change()
		weak var weakController: UIHostingController<StateColor>?
		autoreleasepool {
			let host = UIHostingController(rootView: StateColor(change: change))
			weakController = host
			host.view.frame = CGRect(x: 0, y: 0, width: 40, height: 40)
			root.addSubview(host.view)
			spin(0.5)
			check(isRed(pixel(host.view, 20, 20)), "UIHostingController draws its content", pixel(host.view, 20, 20))
			change.run?()
			spin(0.5)
			check(!pending(host.view.layer), "@State change: nothing pending")
			check(isGreen(pixel(host.view, 20, 20)), "@State change redraws", pixel(host.view, 20, 20))
			host.view.removeFromSuperview()
		}
		change.run = nil
		spin(1.5)
		check(weakStack == nil && weakStackLayer == nil, "_UIHostingView with drawn content deallocates")
		check(weakController == nil, "UIHostingController with drawn content deallocates")
	}

	@MainActor static func testDynamicTypeAndLayoutAndColor() {
		let pairs: [(UIContentSizeCategory, DynamicTypeSize)] = [
			(.extraSmall, .xSmall), (.small, .small), (.medium, .medium), (.large, .large),
			(.extraLarge, .xLarge), (.extraExtraLarge, .xxLarge), (.extraExtraExtraLarge, .xxxLarge),
			(.accessibilityMedium, .accessibility1), (.accessibilityLarge, .accessibility2),
			(.accessibilityExtraLarge, .accessibility3), (.accessibilityExtraExtraLarge, .accessibility4),
			(.accessibilityExtraExtraExtraLarge, .accessibility5),
		]
		check(pairs.allSatisfy { DynamicTypeSize($0.0) == $0.1 && UIContentSizeCategory($0.1) == $0.0 },
		      "All 12 DynamicTypeSize <-> UIContentSizeCategory round-trip")
		check(DynamicTypeSize(.unspecified) == nil && DynamicTypeSize(UIContentSizeCategory(rawValue: "unknown")) == nil &&
		      UIContentSizeCategory(nil) == .unspecified, "DynamicTypeSize/UIContentSizeCategory nil and unknown")
		check(LayoutDirection(.leftToRight) == .leftToRight && LayoutDirection(.rightToLeft) == .rightToLeft &&
		      LayoutDirection(.unspecified) == nil, "LayoutDirection conversions")
		check(UserInterfaceSizeClass(.compact) == .compact && UserInterfaceSizeClass(.regular) == .regular &&
		      UserInterfaceSizeClass(.unspecified) == nil &&
		      UserInterfaceSizeClass(unsafeBitCast(99 as Int, to: UIUserInterfaceSizeClass.self)) == nil,
		      "UserInterfaceSizeClass conversions")

		var r: CGFloat = -1, g: CGFloat = -1, b: CGFloat = -1, a: CGFloat = -1
		let got = UIColor(Color(.sRGB, red: 0.25, green: 0.5, blue: 0.75, opacity: 0.8)).getRed(&r, green: &g, blue: &b, alpha: &a)
		check(got && abs(r - 0.25) < 0.01 && abs(g - 0.5) < 0.01 && abs(b - 0.75) < 0.01 && abs(a - 0.8) < 0.01,
		      "UIColor(Color) sRGB RGBA", (got, r, g, b, a))
		let gotClear = UIColor(Color.clear).getRed(&r, green: &g, blue: &b, alpha: &a)
		check(gotClear && abs(a) < 0.01, "UIColor(Color.clear) alpha == 0", (gotClear, a))
		let dyn = UIColor(Color.primary)
		var lr: CGFloat = -1, dr: CGFloat = -1
		_ = dyn.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)).getRed(&lr, green: &g, blue: &b, alpha: &a)
		_ = dyn.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)).getRed(&dr, green: &g, blue: &b, alpha: &a)
		check(lr != dr, "UIColor(Color.primary) resolves dynamically for light vs dark", (lr, dr))
	}

	@MainActor static func testImageRenderer() {
		let renderer = ImageRenderer(_content: Color.red.frame(width: 12, height: 8))
		renderer._scale = 2.0
		renderer._isOpaque = true
		renderer._proposedSize = ProposedViewSize(width: 12, height: 8)
		renderer._colorMode = .nonLinear
		check(renderer.scale == 2.0 && renderer._scale == 2.0 && renderer.isOpaque && renderer._isOpaque &&
		      renderer.proposedSize == ProposedViewSize(width: 12, height: 8) && renderer._colorMode == .nonLinear,
		      "ImageRenderer underscored properties forward")

		let img = renderer.uiImage
		let img2 = renderer._uiImage
		check(img != nil && img2 != nil && img?.scale == 2.0 && img?.imageOrientation == .up, "ImageRenderer uiImage/_uiImage")
		check(img?.cgImage?.width == 24 && img?.cgImage?.height == 16, "ImageRenderer uiImage CGImage 24x16")
		check(ImageRenderer(content: Color.red.frame(width: 0, height: 0)).uiImage == nil, "ImageRenderer zero-size -> nil")
		renderer._scale = 0
		check(renderer.uiImage == nil, "ImageRenderer scale=0 -> nil")
		renderer._scale = .nan
		check(renderer.uiImage == nil, "ImageRenderer scale=NaN -> nil")
	}

	@MainActor static func testExportedSymbols() {
		let symbols = [
			"$s11Coordinator7SwiftUI29UIViewControllerRepresentablePTl",
			"$s20UIViewControllerType7SwiftUI0aB13RepresentablePTl",
			"$s7SwiftUI13ImageRendererC02uiC0So7UIImageCSgvg",
			"$s7SwiftUI13ImageRendererC03_uiC0So7UIImageCSgvg",
			"$s7SwiftUI13ImageRendererC8_contentACyxGx_tcfC",
			"$s7SwiftUI13ImageRendererCAAE10_colorModeAA014ColorRenderingF0Ovs",
			"$s7SwiftUI13ImageRendererCAAE13_proposedSizeAA012ProposedViewF0Vvs",
			"$s7SwiftUI13ImageRendererCAAE6_scale12CoreGraphics7CGFloatVvs",
			"$s7SwiftUI13ImageRendererCAAE9_isOpaqueSbvs",
			"$s7SwiftUI14_UIHostingViewC038invalidatesIntrinsicContentSizeOnIdealH6ChangeSbvsTj",
			"$s7SwiftUI14_UIHostingViewC04rootD0ACyxGx_tcfC",
			"$s7SwiftUI14_UIHostingViewC04rootD0ACyxGx_tcfCTq",
			"$s7SwiftUI14_UIHostingViewC04rootD0ACyxGx_tcfc",
			"$s7SwiftUI14_UIHostingViewC04rootD0xvsTj",
			"$s7SwiftUI14_UIHostingViewC15safeAreaRegionsAA04SafefG0VvsTj",
			"$s7SwiftUI14_UIHostingViewCMa",
			"$s7SwiftUI14_UIHostingViewCMn",
			"$s7SwiftUI15DynamicTypeSizeOyACSgSo09UIContentE8CategoryacfC",
			"$s7SwiftUI15LayoutDirectionOyACSgSo018UITraitEnvironmentcD0VcfC",
			"$s7SwiftUI19UIHostingControllerC12sizeThatFits2inSo6CGSizeVAG_tFTj",
			"$s7SwiftUI19UIViewRepresentableP06_resetC0_11coordinator7destroyy0C4TypeQz_11CoordinatorQzyyXEtFTq",
			"$s7SwiftUI19UIViewRepresentablePAAE06_resetC0_11coordinator7destroyy0C4TypeQz_11CoordinatorQzyyXEtF",
			"$s7SwiftUI22UserInterfaceSizeClassOyACSgSo06UIUserdeF0VcfC",
			"$s7SwiftUI29UIViewControllerRepresentableMp",
			"$s7SwiftUI29UIViewControllerRepresentableP04makecD07context0cD4TypeQzAA0cdE7ContextVyxG_tFTq",
			"$s7SwiftUI29UIViewControllerRepresentableP06_resetcD0_11coordinator7destroyy0cD4TypeQz_11CoordinatorQzyyXEtFTq",
			"$s7SwiftUI29UIViewControllerRepresentableP06updatecD0_7contexty0cD4TypeQz_AA0cdE7ContextVyxGtFTq",
			"$s7SwiftUI29UIViewControllerRepresentableP09dismantlecD0_11coordinatory0cD4TypeQz_11CoordinatorQztFZTq",
			"$s7SwiftUI29UIViewControllerRepresentableP12sizeThatFits_06uiViewD07contextSo6CGSizeVSgAA08ProposedJ4SizeV_0cD4TypeQzAA0cdE7ContextVyxGtFTq",
			"$s7SwiftUI29UIViewControllerRepresentableP14_layoutOptionsyAA013_PlatformViewe6LayoutG0V0cD4TypeQzFZTq",
			"$s7SwiftUI29UIViewControllerRepresentableP15makeCoordinator0G0QzyFTq",
			"$s7SwiftUI29UIViewControllerRepresentableP19_identifiedViewTree2inAA011_IdentifiedgH0O0cD4TypeQz_tFTq",
			"$s7SwiftUI29UIViewControllerRepresentablePAA4ViewTb",
			"$s7SwiftUI29UIViewControllerRepresentablePAAE06_resetcD0_11coordinator7destroyy0cD4TypeQz_11CoordinatorQzyyXEtF",
			"$s7SwiftUI29UIViewControllerRepresentablePAAE09dismantlecD0_11coordinatory0cD4TypeQz_11CoordinatorQztFZ",
			"$s7SwiftUI29UIViewControllerRepresentablePAAE12sizeThatFits_06uiViewD07contextSo6CGSizeVSgAA08ProposedJ4SizeV_0cD4TypeQzAA0cdE7ContextVyxGtF",
			"$s7SwiftUI29UIViewControllerRepresentablePAAE13_makeViewList4view6inputsAA01_gH7OutputsVAA11_GraphValueVyxG_AA01_gH6InputsVtFZ",
			"$s7SwiftUI29UIViewControllerRepresentablePAAE14_layoutOptionsyAA013_PlatformViewe6LayoutG0V0cD4TypeQzFZ",
			"$s7SwiftUI29UIViewControllerRepresentablePAAE19_identifiedViewTree2inAA011_IdentifiedgH0O0cD4TypeQz_tF",
			"$s7SwiftUI29UIViewControllerRepresentablePAAE4bodys5NeverOvg",
			"$s7SwiftUI29UIViewControllerRepresentablePAAE9_makeView4view6inputsAA01_G7OutputsVAA11_GraphValueVyxG_AA01_G6InputsVtFZ",
			"$s7SwiftUI29UIViewControllerRepresentablePAAyt11CoordinatorRtzrlE04makeF0yyF",
			"$s7SwiftUI36UIViewControllerRepresentableContextV11coordinator11CoordinatorQzvg",
			"$s7SwiftUI36UIViewControllerRepresentableContextV11transactionAA11TransactionVvg",
			"$s7SwiftUI36UIViewControllerRepresentableContextVMn",
			"$sSo21UIContentSizeCategorya7SwiftUIEyAbC011DynamicTypeB0OSgcfC",
			"$sSo7UIColorC7SwiftUIEyAbC5ColorVcfC",
		]
		let missing = symbols.filter { dlsym(UnsafeMutableRawPointer(bitPattern: -2), $0) == nil }
		check(missing.isEmpty, "All 47 Catalyst SwiftUI symbols resolve via dlsym(RTLD_DEFAULT)", missing)

		let aliases: [(String, String)] = [
			("$s7SwiftUI13ImageRendererCAAE02uiC0So7UIImageCSgvg", "$s7SwiftUI13ImageRendererC02uiC0So7UIImageCSgvg"),
			("$s7SwiftUI13ImageRendererCAAE03_uiC0So7UIImageCSgvg", "$s7SwiftUI13ImageRendererC03_uiC0So7UIImageCSgvg"),
			("$s7SwiftUI13ImageRendererCAAE8_contentACyxGx_tcfC", "$s7SwiftUI13ImageRendererC8_contentACyxGx_tcfC"),
			("$s7SwiftUI15DynamicTypeSizeOAAEyACSgSo09UIContentE8CategoryacfC", "$s7SwiftUI15DynamicTypeSizeOyACSgSo09UIContentE8CategoryacfC"),
			("$s7SwiftUI15LayoutDirectionOAAEyACSgSo018UITraitEnvironmentcD0VcfC", "$s7SwiftUI15LayoutDirectionOyACSgSo018UITraitEnvironmentcD0VcfC"),
			("$s7SwiftUI22UserInterfaceSizeClassOAAEyACSgSo06UIUserdeF0VcfC", "$s7SwiftUI22UserInterfaceSizeClassOyACSgSo06UIUserdeF0VcfC"),
		]
		let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
		let allAliased = aliases.allSatisfy {
			let a = dlsym(rtldDefault, $0.0), b = dlsym(rtldDefault, $0.1)
			return a != nil && a == b
		}
		check(allAliased, "All 6 AAE aliases point to exact implementation addresses")
	}

	@MainActor static func run(_ root: UIView) {
		testDrawnContent(root)
		testViewRepresentable()
		testViewControllerRepresentable()
		testHostingView()
		testDynamicTypeAndLayoutAndColor()
		testImageRenderer()
		testExportedSymbols()
		print(failures == 0 ? "PASS: swiftuiuikit_api (\(checks) checks)" : "FAIL: swiftuiuikit_api (\(failures)/\(checks) failed)")
		exit(failures == 0 ? 0 : 1)
	}

	@MainActor static func main() {
		setbuf(stdout, nil)
		// A hang must not look like a pass.
		DispatchQueue.global().asyncAfter(deadline: .now() + 120) {
			print("FAIL: swiftuiuikit_api (watchdog)")
			_exit(3)
		}
		_ = UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Delegate.self))
		exit(2)
	}
}

private final class CountingHostingView: _UIHostingView<Text> {
	var invalidations = 0

	override func invalidateIntrinsicContentSize() {
		invalidations += 1
		super.invalidateIntrinsicContentSize()
	}
}

private final class EarlySubviewController: UIHostingController<Text> {
	let own = UIView()

	override func viewDidLoad() {
		view.addSubview(own)
		super.viewDidLoad()
	}
}

private final class OwnViewController: UIHostingController<Text> {
	let own = UIView()

	override func loadView() {
		let root = UIView()
		root.addSubview(own)
		view = root
	}
}

private final class Delegate: UIResponder, UIApplicationDelegate {
	var window: UIWindow?
	func application(_ application: UIApplication,
	                 didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
		let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 300))
		let controller = UIViewController()
		window.rootViewController = controller
		window.makeKeyAndVisible()
		self.window = window
		// A main-queue block would keep the queue from running others while the tests spin the run loop.
		let view: UIView = controller.view
		Timer.scheduledTimer(withTimeInterval: 0.2, repeats: false) { _ in MainActor.assumeIsolated { Main.run(view) } }
		return true
	}
}
