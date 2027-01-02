// SPDX-License-Identifier: GPL-3.0-or-later

// Unit test for SwiftUIUIKit: clicks and drags on the SwiftUI content that hosting views and controllers draw. A Mac
// Catalyst program: it runs inside UIApplicationMain and gives the window scene the pointer events that its native
// window would give it.

import CoreGraphics
import Darwin
import Foundation
import SwiftUI
import SwiftUIUIKit
import UIKit

// The values of UIMHPointerPhase.
private enum Phase: Int {
	case down = 0, dragged = 1, up = 2, cancelled = 4
}

// Points are in the coordinates of the view they are given with.
@MainActor private func pointer(_ phase: Phase, _ view: UIView, _ x: CGFloat, _ y: CGFloat) {
	guard let scene = view.window?.windowScene as NSObject?, let host = scene.value(forKey: "_host"),
	      let type = NSClassFromString("UIMHPointerEvent") as? NSObject.Type else {
		Main.check(false, "a pointer event can be made", (phase, view))
		return
	}
	let event = type.init()
	event.setValue(phase.rawValue, forKey: "phase")
	event.setValue(NSValue(cgPoint: view.convert(CGPoint(x: x, y: y), to: nil)), forKey: "location")
	event.setValue(ProcessInfo.processInfo.systemUptime, forKey: "timestamp")
	event.setValue(1, forKey: "clickCount")
	_ = scene.perform(NSSelectorFromString("hostWindow:pointerEvent:"), with: host, with: event)
}

@MainActor private func click(_ view: UIView, _ x: CGFloat, _ y: CGFloat) {
	pointer(.down, view, x, y)
	pointer(.up, view, x, y)
	spin(0.3)
}

// As in swiftuiuikit_api.swift.
private func owned<T: AnyObject>(_ value: Unmanaged<T>?) -> T? { value?.takeRetainedValue() }
private func owned<T: AnyObject>(_ value: T?) -> T? { value }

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

@MainActor private func spin(_ seconds: Double) {
	let end = Date().addingTimeInterval(seconds)
	while Date() < end {
		_ = RunLoop.main.run(mode: .default, before: min(end, Date().addingTimeInterval(0.05)))
	}
}

private final class Count {
	var actions = 0
	var changes = 0
	var translation = CGSize.zero
}

// The superview of a host: it sees the touches that the host passes on.
private final class Below: UIView {
	var began = 0, moved = 0, ended = 0, cancelled = 0
	override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { began += 1 }
	override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { moved += 1 }
	override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { ended += 1 }
	override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { cancelled += 1 }
}

// Red, and green while it is pressed.
private struct PressStyle: ButtonStyle {
	func makeBody(configuration: Configuration) -> some View {
		configuration.isPressed ? Color.green : Color.red
	}
}

private func pressButton(_ action: @escaping () -> Void) -> some View {
	Button(action: action) { Color.red }.buttonStyle(PressStyle())
}

private struct Toggling: View {
	@State var on = false
	var body: some View {
		(on ? Color.green : Color.red).onTapGesture { on = true }
	}
}

// A 200 by 100 host at the top left of a view of its own, drawn and ready for events.
@MainActor private func mounted<C: View>(_ content: C, in root: UIView) -> (Below, _UIHostingView<C>) {
	let below = Below(frame: CGRect(x: 0, y: 100, width: 200, height: 200))
	let host = _UIHostingView(rootView: content)
	host.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
	below.addSubview(host)
	root.addSubview(below)
	spin(0.5)
	return (below, host)
}

private final class Target: NSObject {
	var fired = 0
	@objc func fire() { fired += 1 }
}

// A controller with a view of its own, as one from a nib has, with a button that covers the lower half.
private final class OwnViewController: UIHostingController<AnyView> {
	let button = UIButton(frame: CGRect(x: 0, y: 50, width: 200, height: 50))

	override func loadView() {
		let root = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
		root.addSubview(button)
		view = root
	}
}

// Counts the presses that reach the host.
private final class HeardHost: _UIHostingView<AnyView> {
	var heard = 0
	override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
		heard += 1
		super.touchesBegan(touches, with: event)
	}
}

// Counts the touches that reach the cell.
private final class CountingCell: UITableViewCell {
	var touched = 0
	override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { touched += 1; super.touchesBegan(touches, with: event) }
	override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { touched += 1; super.touchesMoved(touches, with: event) }
	override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { touched += 1; super.touchesEnded(touches, with: event) }
	override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
		touched += 1
		super.touchesCancelled(touches, with: event)
	}
}

private final class OneRow: NSObject, UITableViewDataSource, UITableViewDelegate {
	let cell = CountingCell(style: .default, reuseIdentifier: nil)
	var selected = 0
	func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 1 }
	func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { cell }
	func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) { selected += 1 }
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

	@MainActor static func testClicks(_ root: UIView) {
		let tap = Count()
		let (tapBelow, tapHost) = mounted(Color.red.onTapGesture { tap.actions += 1 }, in: root)
		click(tapHost, 100, 50)
		check(tap.actions == 1, "a click is a tap", tap.actions)
		check(tapBelow.began == 0 && tapBelow.ended == 0, "a taken touch stays in the host", (tapBelow.began, tapBelow.ended))
		tapBelow.removeFromSuperview()

		let button = Count()
		let (buttonBelow, buttonHost) = mounted(Button(action: { button.actions += 1 }) { Color.red }, in: root)
		click(buttonHost, 100, 50)
		click(buttonHost, 100, 50)
		check(button.actions == 2, "Button runs its action for each click", button.actions)
		buttonBelow.removeFromSuperview()

		let styled = Count()
		let (styledBelow, styledHost) = mounted(pressButton { styled.actions += 1 }, in: root)
		pointer(.down, styledHost, 100, 50)
		spin(0.3)
		check(isGreen(pixel(styledHost, 100, 50)), "custom ButtonStyle draws the press", pixel(styledHost, 100, 50))
		pointer(.up, styledHost, 100, 50)
		spin(0.3)
		check(styled.actions == 1 && isRed(pixel(styledHost, 100, 50)), "and the release, with one action",
		      (styled.actions, pixel(styledHost, 100, 50)))
		styledBelow.removeFromSuperview()

		let (redrawBelow, redrawHost) = mounted(Toggling(), in: root)
		click(redrawHost, 100, 50)
		check(isGreen(pixel(redrawHost, 100, 50)), "a click changes state and the content is redrawn",
		      pixel(redrawHost, 100, 50))
		redrawBelow.removeFromSuperview()

		let controlled = Count()
		let controller = UIHostingController(rootView: Color.red.onTapGesture { controlled.actions += 1 })
		controller.view.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
		root.addSubview(controller.view)
		spin(0.5)
		click(controller.view, 100, 50)
		check(controlled.actions == 1, "a controller's view takes a click", controlled.actions)
		controller.view.removeFromSuperview()
	}

	@MainActor static func testDragAndMiss(_ root: UIView) {
		let drag = Count()
		let (dragBelow, dragHost) = mounted(Color.red.gesture(DragGesture(minimumDistance: 0)
			.onChanged { _ in drag.changes += 1 }
			.onEnded { drag.actions += 1; drag.translation = $0.translation }), in: root)
		pointer(.down, dragHost, 40, 30)
		pointer(.dragged, dragHost, 60, 40)
		pointer(.dragged, dragHost, 90, 70)
		pointer(.up, dragHost, 90, 70)
		spin(0.3)
		check(drag.changes >= 2 && drag.actions == 1 && drag.translation == CGSize(width: 50, height: 40),
		      "DragGesture follows the pointer", (drag.changes, drag.actions, drag.translation))
		check(dragBelow.began == 0 && dragBelow.moved == 0, "a taken drag stays in the host", (dragBelow.began, dragBelow.moved))
		dragBelow.removeFromSuperview()

		let miss = Count()
		let (missBelow, missHost) = mounted(VStack(spacing: 0) {
			Color.red.frame(height: 50).onTapGesture { miss.actions += 1 }
			Color.clear.frame(height: 50)
		}, in: root)
		pointer(.down, missHost, 100, 75)
		pointer(.dragged, missHost, 110, 80)
		pointer(.up, missHost, 110, 80)
		spin(0.3)
		check(miss.actions == 0 && missBelow.began == 1 && missBelow.moved == 1 && missBelow.ended == 1,
		      "a touch that no gesture takes reaches the next responder whole",
		      (miss.actions, missBelow.began, missBelow.moved, missBelow.ended))
		click(missHost, 100, 25)
		check(miss.actions == 1 && missBelow.began == 1, "the next touch is taken again", (miss.actions, missBelow.began))
		missBelow.removeFromSuperview()
	}

	@MainActor static func testCancel(_ root: UIView) {
		let scrolled = Count()
		let scroll = UIScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
		scroll.contentSize = CGSize(width: 200, height: 600)
		let inScroll = _UIHostingView(rootView: pressButton { scrolled.actions += 1 })
		inScroll.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
		scroll.addSubview(inScroll)
		root.addSubview(scroll)
		spin(0.5)
		// Points of the root: those of the scroll view move as it scrolls.
		pointer(.down, root, 100, 80)
		spin(0.3)
		check(isGreen(pixel(inScroll, 100, 50)), "a Button in a scroll view is pressed", pixel(inScroll, 100, 50))
		for y in stride(from: CGFloat(70), through: 20, by: -10) {
			pointer(.dragged, root, 100, y)
		}
		pointer(.up, root, 100, 20)
		spin(1)
		check(scroll.contentOffset.y > 0 && scrolled.actions == 0 && isRed(pixel(inScroll, 100, 50)),
		      "a drag that scrolls gives up the press", (scroll.contentOffset, scrolled.actions, pixel(inScroll, 100, 50)))
		scroll.removeFromSuperview()

		let long = Count()
		let (longBelow, longHost) = mounted(Color.red.onLongPressGesture(minimumDuration: 0.3) { long.actions += 1 }, in: root)
		pointer(.down, longHost, 100, 50)
		pointer(.cancelled, longHost, 100, 50)
		spin(0.6)
		check(long.actions == 0, "a cancelled long press never runs", long.actions)
		pointer(.down, longHost, 100, 50)
		spin(0.6)
		pointer(.up, longHost, 100, 50)
		spin(0.3)
		check(long.actions == 1, "the next long press runs", long.actions)
		longBelow.removeFromSuperview()

		let tapped = Count(), target = Target()
		let (parent, child) = mounted(pressButton { tapped.actions += 1 }, in: root)
		parent.addGestureRecognizer(UITapGestureRecognizer(target: target, action: #selector(Target.fire)))
		click(child, 100, 50)
		check(target.fired == 1 && tapped.actions == 0 && isRed(pixel(child, 100, 50)),
		      "a tap recognizer above takes the click and nothing stays pressed",
		      (target.fired, tapped.actions, pixel(child, 100, 50)))
		parent.removeFromSuperview()
	}

	@MainActor static func testRemoval(_ root: UIView) {
		let removed = Count()
		let (below, host) = mounted(pressButton { removed.actions += 1 }, in: root)
		pointer(.down, host, 100, 50)
		host.removeFromSuperview()
		// The window goes on sending the touch to the host, which is back before it ends.
		below.addSubview(host)
		spin(0.5)
		pointer(.dragged, below, 110, 50)
		pointer(.up, below, 110, 50)
		spin(0.3)
		check(removed.actions == 0, "a host removed during the press runs no action", removed.actions)
		check(below.began + below.moved + below.ended + below.cancelled == 0, "and passes none of the touch on",
		      (below.began, below.moved, below.ended, below.cancelled))
		check(isRed(pixel(host, 100, 50)), "and comes back not pressed", pixel(host, 100, 50))
		click(host, 100, 50)
		check(removed.actions == 1, "and takes the next click", removed.actions)

		// Straight into another window, with no moment outside one.
		let other = UIWindow(windowScene: root.window!.windowScene!)
		other.frame = root.window!.frame
		// At the same place, so that the release is inside the host and would run the action.
		let elsewhere = Below(frame: below.frame)
		other.addSubview(elsewhere)
		pointer(.down, host, 100, 50)
		spin(0.3)
		check(isGreen(pixel(host, 100, 50)), "the press is drawn before the move", pixel(host, 100, 50))
		elsewhere.addSubview(host)
		spin(0.5)
		pointer(.up, below, 100, 50)
		spin(0.3)
		check(removed.actions == 1 && isRed(pixel(host, 100, 50)), "a host moved to another window gives the press up",
		      (removed.actions, pixel(host, 100, 50)))
		check(elsewhere.began + elsewhere.ended + elsewhere.cancelled == 0, "and keeps the rest of the touch",
		      (elsewhere.began, elsewhere.ended, elsewhere.cancelled))
		below.addSubview(host)
		spin(0.5)

		let replaced = Count()
		pointer(.down, host, 100, 50)
		host.rootView = pressButton { replaced.actions += 1 }
		spin(0.3)
		pointer(.up, host, 100, 50)
		spin(0.3)
		// Whether the press carries over to the new content is not known; the old action must not run.
		check(removed.actions == 1 && replaced.actions <= 1, "a new rootView during the press drops the old action",
		      (removed.actions, replaced.actions))
		print("note: the new action ran \(replaced.actions) times")
		below.removeFromSuperview()

		let gone = Count()
		let goneBelow = Below(frame: CGRect(x: 0, y: 100, width: 200, height: 200))
		root.addSubview(goneBelow)
		let leaving = _UIHostingView(rootView: AnyView(Color.red))
		leaving.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
		goneBelow.addSubview(leaving)
		leaving.rootView = AnyView(pressButton { [weak leaving] in
			gone.actions += 1
			leaving?.removeFromSuperview()
		})
		spin(0.5)
		click(goneBelow, 100, 50)
		check(gone.actions == 1 && leaving.superview == nil, "an action may remove its host", gone.actions)
		goneBelow.removeFromSuperview()

		let early = Count()
		let below2 = Below(frame: CGRect(x: 0, y: 100, width: 200, height: 200))
		root.addSubview(below2)
		let dragged = _UIHostingView(rootView: AnyView(Color.red))
		dragged.rootView = AnyView(Color.red.gesture(DragGesture(minimumDistance: 0)
			.onChanged { [weak dragged] _ in early.changes += 1; dragged?.removeFromSuperview() }
			.onEnded { _ in early.actions += 1 }))
		dragged.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
		below2.addSubview(dragged)
		spin(0.5)
		pointer(.down, below2, 100, 50)
		pointer(.up, below2, 100, 50)
		spin(0.3)
		check(early.changes == 1 && early.actions == 0 && below2.began == 0,
		      "a host removed as the press begins gets no end", (early.changes, early.actions, below2.began))
		below2.removeFromSuperview()
	}

	// A tap recognizer above holds touchesBegan back until the pointer has moved too far for a tap.
	@MainActor static func testHeldBackBegan(_ root: UIView) {
		for moved in [false, true] {
			let held = Count(), target = Target()
			let below = Below(frame: CGRect(x: 0, y: 100, width: 200, height: 200))
			let tap = UITapGestureRecognizer(target: target, action: #selector(Target.fire))
			tap.delaysTouchesBegan = true
			below.addGestureRecognizer(tap)
			let host = HeardHost(rootView: AnyView(pressButton { held.actions += 1 }))
			host.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
			below.addSubview(host)
			root.addSubview(below)
			let other = UIWindow(windowScene: root.window!.windowScene!)
			other.frame = root.window!.frame
			spin(0.5)
			pointer(.down, below, 20, 50)
			check(host.heard == 0, "a recognizer holds the press back", host.heard)
			if moved {
				other.addSubview(host)
			} else {
				host.removeFromSuperview()
			}
			spin(0.3)
			pointer(.dragged, below, 150, 50)
			pointer(.up, below, 150, 50)
			spin(0.3)
			check(host.heard == 1 && held.actions == 0, "a held-back press does not start in a host that left the window",
			      (moved, host.heard, held.actions))
			below.removeFromSuperview()
		}
	}

	@MainActor static func testOwnViewAndCell(_ root: UIView) {
		let drawn = Count(), target = Target()
		let own = OwnViewController(rootView: AnyView(Color.red.onTapGesture { drawn.actions += 1 }))
		own.loadViewIfNeeded()
		own.button.addTarget(target, action: #selector(Target.fire), for: .touchUpInside)
		root.addSubview(own.view)
		spin(0.5)
		click(own.view, 100, 75)
		click(own.view, 100, 25)
		check(target.fired == 1 && drawn.actions == 0, "a controller's own button works and its drawn content gets no input",
		      (target.fired, drawn.actions))
		own.view.removeFromSuperview()

		let pressed = Count(), reused = Count(), rows = OneRow()
		let content = VStack(spacing: 0) {
			pressButton { pressed.actions += 1 }.frame(height: 50)
			Color.clear.frame(height: 50)
		}
		let host = _UIHostingView(rootView: AnyView(content))
		host.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
		rows.cell.contentView.addSubview(host)
		let table = UITableView(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
		table.rowHeight = 100
		table.dataSource = rows
		table.delegate = rows
		root.addSubview(table)
		spin(0.5)
		click(host, 100, 25)
		check(pressed.actions == 1 && rows.selected == 0, "a Button in a cell takes the click from the row",
		      (pressed.actions, rows.selected))
		click(host, 100, 75)
		check(rows.selected == 1, "a click beside it selects the row", rows.selected)
		// What reuse does to a cell: out of the table, new content, back in.
		rows.cell.touched = 0
		pointer(.down, host, 100, 25)
		rows.cell.removeFromSuperview()
		host.rootView = AnyView(pressButton { reused.actions += 1 })
		table.addSubview(rows.cell)
		spin(0.5)
		pointer(.up, root, 100, 25)
		spin(0.3)
		check(pressed.actions == 1 && reused.actions == 0, "a cell reused during the press runs no action",
		      (pressed.actions, reused.actions))
		check(rows.cell.touched == 0, "and the cell gets none of the touch", rows.cell.touched)
		table.removeFromSuperview()
	}

	// Last: the toolbar stays. The real host window is asked to move, and only that call is replaced.
	@MainActor static func testWindowDrag(_ root: UIView) {
		guard let window = root.window, let scene = window.windowScene as NSObject?,
		      let titlebar = scene.value(forKey: "titlebar") as? NSObject,
		      let toolbar = NSClassFromString("NSToolbar") as? NSObject.Type,
		      let host = scene.value(forKey: "_host") as? NSObject,
		      let method = class_getInstanceMethod(type(of: host), NSSelectorFromString("performWindowDrag")) else {
			check(false, "a toolbar and the host window are there")
			return
		}
		titlebar.setValue(toolbar.init(), forKey: "toolbar")
		spin(0.5)
		check(window.safeAreaInsets.top >= 30, "the toolbar covers the top of the content", window.safeAreaInsets.top)
		var windowDrags = 0
		let counted: @convention(block) (AnyObject) -> Void = { _ in windowDrags += 1 }
		method_setImplementation(method, imp_implementationWithBlock(counted))

		let drag = Count()
		let following = _UIHostingView(rootView: Color.red.gesture(DragGesture(minimumDistance: 0)
			.onChanged { _ in drag.changes += 1 }.onEnded { _ in drag.actions += 1 }))
		following.frame = CGRect(x: 0, y: 0, width: 200, height: 30)
		let passing = _UIHostingView(rootView: Color.red)
		passing.frame = CGRect(x: 200, y: 0, width: 200, height: 30)
		window.addSubview(following)
		window.addSubview(passing)
		spin(0.5)
		pointer(.down, following, 20, 10)
		pointer(.dragged, following, 60, 10)
		pointer(.up, following, 60, 10)
		spin(0.3)
		check(windowDrags == 0 && drag.changes >= 2 && drag.actions == 1, "a drag that a gesture takes stays in the content",
		      (windowDrags, drag.changes, drag.actions))
		pointer(.down, passing, 20, 10)
		pointer(.dragged, passing, 60, 10)
		pointer(.up, passing, 60, 10)
		spin(0.3)
		check(windowDrags == 1, "a drag of content without a gesture moves the window", windowDrags)
		following.removeFromSuperview()
		passing.removeFromSuperview()
	}

	@MainActor static func testHitTestPassThrough(_ root: UIView) {
		let container = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
		root.addSubview(container)

		let behind = UIView(frame: CGRect(x: 0, y: 0, width: 120, height: 120))
		container.addSubview(behind)

		// 1. Spacer passes through to view behind; interactive view returns the host.
		let overlay = _UIHostingView(rootView: VStack(spacing: 0) {
			Spacer().frame(width: 120, height: 60)
			Color.red.frame(width: 120, height: 60).onTapGesture {}
		})
		overlay.frame = CGRect(x: 0, y: 0, width: 120, height: 120)
		container.addSubview(overlay)
		// Pre-layout hitTest (before spin/layoutSubviews) must still sync hosting.frame and hit-test accurately.
		check(container.hitTest(CGPoint(x: 60, y: 30), with: nil) === behind,
		      "hitTest over Spacer passes through before layoutSubviews")
		check(container.hitTest(CGPoint(x: 60, y: 90), with: nil) === overlay,
		      "hitTest over interactive SwiftUI content returns host before layoutSubviews")
		spin(0.1)
		check(container.hitTest(CGPoint(x: 60, y: 30), with: nil) === behind,
		      "hitTest over Spacer passes through after layoutSubviews")
		check(container.hitTest(CGPoint(x: 60, y: 90), with: nil) === overlay,
		      "hitTest over interactive SwiftUI content returns host after layoutSubviews")

		// 2. Opaque backgroundColor on host intercepts hits even over Spacer.
		overlay.backgroundColor = .white
		check(container.hitTest(CGPoint(x: 60, y: 30), with: nil) === overlay,
		      "opaque host backgroundColor intercepts hitTest over Spacer")
		overlay.backgroundColor = nil

		// 3. allowsHitTesting(false) passes through via UIHostingController.
		let hc = UIHostingController(rootView: Color.blue.frame(width: 120, height: 120).allowsHitTesting(false))
		hc.view.frame = CGRect(x: 0, y: 0, width: 120, height: 120)
		overlay.removeFromSuperview()
		container.addSubview(hc.view)
		spin(0.1)
		check(container.hitTest(CGPoint(x: 60, y: 60), with: nil) === behind,
		      "UIHostingController with allowsHitTesting(false) passes hitTest through")

		hc.view.removeFromSuperview()
		container.removeFromSuperview()
	}

	@MainActor static func run(_ root: UIView) {
		testClicks(root)
		testDragAndMiss(root)
		testCancel(root)
		testRemoval(root)
		testHeldBackBegan(root)
		testOwnViewAndCell(root)
		testHitTestPassThrough(root)
		testWindowDrag(root)
		print(failures == 0 ? "PASS: swiftuiuikit_input (\(checks) checks)"
		      : "FAIL: swiftuiuikit_input (\(failures)/\(checks) failed)")
		exit(failures == 0 ? 0 : 1)
	}

	@MainActor static func main() {
		setbuf(stdout, nil)
		// A hang must not look like a pass.
		DispatchQueue.global().asyncAfter(deadline: .now() + 120) {
			print("FAIL: swiftuiuikit_input (watchdog)")
			_exit(3)
		}
		_ = UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Delegate.self))
		exit(2)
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
