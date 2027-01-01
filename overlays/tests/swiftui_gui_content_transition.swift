// Copyright (C) 2026 Darling contributors
//
// A text that changes in an animation passes over from the old text to the new one when it has a content transition, and changes at
// once when it has none, when the transition is .identity and when there is no animation.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import QuartzCore
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

final class Model: ObservableObject {
    @Published var text = "1111"
}
struct Content: View {
    @ObservedObject var model: Model
    var transition: ContentTransition?
    var body: some View {
        let text = Text(model.text).font(.system(size: 40)).frame(width: 200, height: 60, alignment: .leading)
        if let transition { text.environment(\.contentTransition, transition) } else { text }
    }
}

func show(_ view: some View) -> NSView {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 60), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: view)
    window.makeKeyAndOrderFront(nil)
    spin(0.3)
    return window.contentView!
}

/// The alpha of each pixel of the layers of a view.
func pixels(_ view: NSView) -> [Int] {
    CATransaction.flush()
    let width = Int(view.bounds.width), height = Int(view.bounds.height)
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    bytes.withUnsafeMutableBytes { buffer in
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let context = CGBitmapContextCreate(buffer.baseAddress, width, height, 8, width * 4, CGColorSpaceCreateDeviceRGB()!, info)!.takeRetainedValue()
        view.layer!.render(in: context)
    }
    return stride(from: 3, to: bytes.count, by: 4).map { Int(bytes[$0]) }
}

/// How visible the old and the new text are, in percent, where only one of them has ink.
struct Visible { var old: Int, new: Int }
func visible(_ now: [Int], _ old: [Int], _ new: [Int]) -> Visible {
    func percent(_ a: [Int], _ b: [Int]) -> Int {
        let ink = a.indices.filter { a[$0] > 200 && b[$0] == 0 }
        return ink.isEmpty ? -1 : ink.reduce(0) { $0 + now[$1] } * 100 / ink.reduce(0) { $0 + a[$1] }
    }
    return Visible(old: percent(old, new), new: percent(new, old))
}

let still = Model()
let stillView = show(Content(model: still))
let texts = ["1111", "0808", "7474"]
let images = Dictionary(uniqueKeysWithValues: texts.map { text in
    still.text = text
    spin(0.2)
    return (text, pixels(stillView))
})
check(Set(images.values.map { $0.reduce(0, +) }).count == 3, "the texts look different")

func change(_ transition: ContentTransition?, _ animation: Animation?) -> [Visible] {
    let model = Model(), view = show(Content(model: model, transition: transition))
    withAnimation(animation) { model.text = "0808" }
    var samples: [Visible] = []
    for _ in 0 ..< 5 {
        spin(0.1)
        samples.append(visible(pixels(view), images["1111"]!, images["0808"]!))
    }
    spin(1)
    check(pixels(view) == images["0808"]!, "only the new text is left")
    return samples
}
func list(_ samples: [Visible]) -> String { samples.map { "\($0.old)/\($0.new)" }.joined(separator: " ") }

for (name, transition) in [("opacity", ContentTransition.opacity), ("interpolate", .interpolate), ("numericText", .numericText()), ("numericText down", .numericText(countsDown: true))] {
    let samples = change(transition, .linear(duration: 0.8))
    let between = samples.filter { 5 ... 95 ~= $0.old && 5 ... 95 ~= $0.new }
    check(between.count >= 3, "\(name) passes from the old text to the new one: \(list(samples))")
    check(samples.map(\.new) == samples.map(\.new).sorted() && samples.map(\.old) == samples.map(\.old).sorted(by: >), "\(name) does so steadily")
}
for (name, transition, animation) in [("no transition", nil, .linear(duration: 0.8)), ("identity", .identity, .linear(duration: 0.8)), ("no animation", .opacity, nil)] as [(String, ContentTransition?, Animation?)] {
    let samples = change(transition, animation)
    check(samples.allSatisfy { $0.old == 0 && $0.new == 100 }, "\(name) changes at once: \(list(samples))")
}

// A change during the change goes on from what is visible.
let model = Model(), view = show(Content(model: model, transition: .opacity))
withAnimation(.linear(duration: 0.8)) { model.text = "0808" }
spin(0.4)
let before = visible(pixels(view), images["1111"]!, images["0808"]!)
withAnimation(.linear(duration: 0.8)) { model.text = "7474" }
spin(0.05)
let after = visible(pixels(view), images["1111"]!, images["0808"]!)
check(abs(before.old - after.old) < 25 && after.old > 5, "a second change does not cut off the first: \(list([before, after]))")
spin(1.5)
check(pixels(view) == images["7474"]!, "the last text is left")

// What both texts have in common stays, but for a little of its ink.
model.text = "7411"
spin(0.2)
let shorter = pixels(view)
withAnimation(.linear(duration: 0.8)) { model.text = "7474" }
var common = 100
for _ in 0 ..< 5 {
    spin(0.1)
    let now = pixels(view), ink = now.indices.filter { shorter[$0] > 200 && images["7474"]![$0] > 200 }
    common = min(common, ink.reduce(0) { $0 + now[$1] } * 100 / ink.reduce(0) { $0 + min(shorter[$1], images["7474"]![$1]) })
}
check(common > 90, "what does not change stays: \(common) %")
spin(1)

// A text that changes in every frame of its animation must not be drawn once for each frame that the animation lasts.
func layers(_ layer: CALayer) -> Int { 1 + (layer.sublayers ?? []).reduce(0) { $0 + layers($1) } }
let plainLayers = layers(view.layer!)
var mostLayers = 0
for value in 1 ... 90 {
    withAnimation(.linear(duration: 1)) { model.text = String(7473 - value) }
    spin(1.0 / 60)
    mostLayers = max(mostLayers, layers(view.layer!))
}
check(mostLayers > plainLayers && mostLayers < 40, "the replaced texts are limited: \(plainLayers) layers at rest, at most \(mostLayers) while it changes")
withAnimation(.linear(duration: 0.2)) { model.text = "7474" }
spin(1.5)
check(pixels(view) == images["7474"]!, "the last text of many is left")
check(layers(view.layer!) == plainLayers, "so are its layers")

// The completion of the animation comes when the text has passed over.
var completed: Date?
let start = Date()
withAnimation(.linear(duration: 0.4)) { model.text = "1111" } completion: { completed = Date() }
spin(0.15)
check(completed == nil, "the animation is not complete too early")
spin(1)
check(completed != nil, "the animation completes (\(completed.map { Int($0.timeIntervalSince(start) * 1000) } ?? -1) ms)")

print(failures == 0 ? "PASS: swiftui_gui_content_transition" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
