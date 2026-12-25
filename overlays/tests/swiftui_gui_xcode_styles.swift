// MeshGradient, the hue rotation effect, the window background style, the standard materials, the list row separator guides
// and content shape kinds of SwiftUI. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh. The same file compiles
// and passes with Apple's SwiftUI on a Mac (macOS 26).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

// MeshGradient: the grid is kept as given.
let points: [SIMD2<Float>] = [[0, 0], [1, 0], [0, 1], [1, 1]]
let mesh = MeshGradient(width: 2, height: 2, points: points, colors: [.red, .green, .blue, .yellow])
check(mesh.width == 2 && mesh.height == 2, "the size of the grid is kept")
check(mesh.smoothsColors, "colors are smoothed by default")
check(mesh.background == .clear, "the background is clear by default")
check(mesh.locations == .points(points), "locations are kept")
check(mesh.colors == .colors([.red, .green, .blue, .yellow]), "colors are kept")
check(mesh == MeshGradient(width: 2, height: 2, locations: .points(points), colors: .colors([.red, .green, .blue, .yellow])), "equal meshes are equal")
check(mesh != MeshGradient(width: 2, height: 2, points: points, colors: [.red, .green, .blue, .black]), "a different color makes a different mesh")
let bezier = MeshGradient.BezierPoint(position: [0.5, 0.5], leadingControlPoint: [0.4, 0.5], topControlPoint: [0.5, 0.4], trailingControlPoint: [0.6, 0.5], bottomControlPoint: [0.5, 0.6])
check(bezier.position == [0.5, 0.5] && bezier.bottomControlPoint == [0.5, 0.6], "a Bezier point keeps its control points")

// Materials.
let materials: [Material] = [.ultraThin, .thin, .regular, .thick, .ultraThick]
check(materials.count == 5, "five standard materials")

// Alignment guides and content shape kinds.
check(HorizontalAlignment.listRowSeparatorLeading != .leading, "the separator guide is its own guide")
check(HorizontalAlignment.listRowSeparatorLeading == .listRowSeparatorLeading, "and equals itself")
check(ContentShapeKinds.focusEffect != .interaction, "the focus effect kind is its own kind")
check(ContentShapeKinds([.interaction, .focusEffect]).contains(.focusEffect), "kinds combine")
check(_HueRotationEffect(angle: .degrees(30)) == _HueRotationEffect(angle: .degrees(30)), "equal hue rotations are equal")
check(_HueRotationEffect(angle: .degrees(30)) != _HueRotationEffect(angle: .degrees(31)), "different hue rotations differ")

// Everything is hosted once, so that the views are built.
struct Root: View {
    var body: some View {
        VStack(spacing: 2) {
            Rectangle().fill(mesh).frame(width: 40, height: 20)
            mesh.frame(width: 40, height: 20)
            Rectangle().fill(.windowBackground).frame(width: 40, height: 20)
            ForEach(0 ..< materials.count, id: \.self) { Rectangle().fill(materials[$0]).frame(width: 40, height: 10) }
            Rectangle().fill(.red).hueRotation(.degrees(90)).frame(width: 40, height: 20)
            Rectangle().frame(width: 40, height: 20).contentShape(.focusEffect, Circle()).contentShape(.interaction, Rectangle())
        }
    }
}
let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 400), styleMask: [.titled], backing: .buffered, defer: false)
let hosting = NSHostingView(rootView: Root())
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(hosting.fittingSize.width >= 40 && hosting.fittingSize.height >= 130, "the hierarchy of styles has its size (\(hosting.fittingSize))")

print(failures == 0 ? "PASS: swiftui_gui_xcode_styles" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
