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

	@MainActor static func run(_ root: UIView) {
		testClicks(root)
		testDragAndMiss(root)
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
