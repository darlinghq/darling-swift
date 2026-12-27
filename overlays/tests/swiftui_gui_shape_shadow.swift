// Copyright (C) 2026 Darling contributors
//
// A shape gives its shadow to its view, whatever its paint is, and the shadow can change and go away. Needs a window server
// (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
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
/// Runs the run loop until the condition holds, at most three seconds.
func settle(_ condition: () -> Bool) {
    let end = Date(timeIntervalSinceNow: 3)
    repeat { spin(0.05) } while !condition() && Date() < end
}
func show(_ view: some View) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: view)
    window.makeKeyAndOrderFront(nil)
    return window
}

let gradient = LinearGradient(gradient: Gradient(colors: [.red, .blue.opacity(0.5)]), startPoint: .top, endPoint: .bottom)
struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { $0.addLines([CGPoint(x: rect.midX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)]); $0.closeSubpath() }
    }
}
let image = Image(nsImage: NSImage(size: NSSize(width: 4, height: 4), flipped: false) { NSColor.red.setFill(); $0.fill(); return true })
let shapes: [(String, AnyView)] = [
    ("a circle", AnyView(Circle().fill(.red))),
    ("a translucent ellipse", AnyView(Ellipse().inset(by: 4).fill(.red.opacity(0.5)))),
    ("a rounded rectangle with a gradient", AnyView(RoundedRectangle(cornerRadius: 8).fill(gradient))),
    ("a radial gradient", AnyView(Circle().fill(RadialGradient(gradient: Gradient(colors: [.red, .clear]), center: .center, startRadius: 0, endRadius: 20)))),
    ("a stroke", AnyView(Circle().stroke(.red, lineWidth: 2))),
    ("a stroke with a gradient", AnyView(Circle().stroke(gradient, lineWidth: 2))),
    ("a border", AnyView(RoundedRectangle(cornerRadius: 8).strokeBorder(.red, lineWidth: 2))),
    ("a triangle", AnyView(Triangle().fill(.red))),
    ("an image paint", AnyView(Capsule().fill(.image(image)))),
]
struct Shadow: Equatable { var radius: CGFloat, offset: CGSize, alpha: CGFloat }
func shadows(in view: NSView) -> [Shadow] {
    let own = view.shadow.map { shadow in
        // By key: these are properties in some SDKs and methods in others.
        Shadow(radius: shadow.value(forKey: "shadowBlurRadius") as! CGFloat, offset: (shadow.value(forKey: "shadowOffset") as! NSValue).sizeValue,
               alpha: (shadow.value(forKey: "shadowColor") as! NSColor).alphaComponent)
    }
    return (own.map { [$0] } ?? []) + view.subviews.flatMap { shadows(in: $0) }
}

for (name, shape) in shapes {
    let window = show(shape.shadow(color: .black, radius: 5, x: 1, y: 2).frame(width: 40, height: 40))
    settle { shadows(in: window.contentView!).count == 1 }
    let found = shadows(in: window.contentView!)
    // The opacity of the paint is not part of the shadow: the layer applies it.
    check(found == [Shadow(radius: 5, offset: CGSize(width: 1, height: 2), alpha: 1)], "\(name) has its shadow (\(found))")
    window.orderOut(nil)
}

var setRadius: ((CGFloat?) -> Void)?
struct Changing: View {
    @State var radius: CGFloat? = 3
    var body: some View {
        setRadius = { new in withAnimation(new == 9 ? .linear(duration: 0.2) : nil) { radius = new } }
        return Group {
            if let radius { Circle().fill(.red).shadow(radius: radius) } else { Circle().fill(.red) }
        }.frame(width: 40, height: 40)
    }
}
let window = show(Changing())
func radii() -> [CGFloat] { shadows(in: window.contentView!).map(\.radius) }
settle { radii() == [3] }
check(radii() == [3], "a shadow (\(radii()))")
setRadius?(6)
settle { radii() == [6] }
check(radii() == [6], "changes (\(radii()))")
setRadius?(9)
settle { radii() == [9] }
check(radii() == [9], "with an animation too (\(radii()))")
setRadius?(nil)
settle { radii() == [] }
check(radii() == [], "and goes away (\(radii()))")

print(failures == 0 ? "PASS: swiftui_gui_shape_shadow" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
