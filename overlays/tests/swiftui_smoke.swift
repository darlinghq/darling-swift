// SwiftUI.framework built from OpenSwiftUI (DARLING_BUILD_OPENSWIFTUI): that it loads, that a View and a Gesture can be
// made and read back, and that value-type API an app binds behaves. Nothing here needs a window server: no view is
// hosted, so this does not show that anything is drawn.
//
// Build it for arm64-apple-macosx26.0 against the overlay modules and SwiftUI.swiftmodule of the build tree (the module needs
// the Clang module maps of OpenAttributeGraph, OpenRenderBox and the SPI shims, -Xcc -fmodule-map-file=...), link it with
// Darling's ld64 against the installed SwiftUI, Combine and Symbols, and run it with `darling shell`, with the four
// libraries the framework binds inserted (the framework is linked flat):
//   DYLD_INSERT_LIBRARIES=/usr/lib/libLogging.dylib:/usr/lib/libOpenObservation.dylib:/usr/lib/libOpenRenderBox.dylib:/usr/lib/libOpenAttributeGraph.dylib
// and DARLING_DYLD_COLLECT_MISSING=<file>, because eight names the framework imports do not exist in Darling yet (README.md).
// Without the inserted libraries the program dies at load, which is what shows that they are what it binds.
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// A View with a body that composes views and modifiers.
struct Greeting: View {
    var name: String
    var body: some View {
        HStack(spacing: 4) {
            Text("Hello")
            Text(name).bold()
        }
        .padding(8)
        .frame(width: 120, height: 40)
    }
}
let greeting = Greeting(name: "Darling")
check(greeting.name == "Darling", "a View is made and its stored property reads back")
_ = greeting.body
check(true, "the body of a View is built")
check(String(describing: type(of: greeting.body)).contains("ModifiedContent"), "the body is built from modifiers")

// DragGesture and its configuration, as an app binds them.
let drag = DragGesture(minimumDistance: 6, coordinateSpace: .global)
check(drag.minimumDistance == 6, "DragGesture.minimumDistance")
check(drag.coordinateSpace == .global, "DragGesture.coordinateSpace")
let defaultDrag = DragGesture()
check(defaultDrag.minimumDistance == 10, "DragGesture default minimumDistance")
_ = defaultDrag.onChanged { _ in }.onEnded { _ in }
check(true, "a DragGesture takes onChanged and onEnded")

// Value types an app binds.
check(Color.red == Color.red, "Color equality")
check(Color.red != Color.blue, "Color inequality")
let gradient = Gradient(colors: [.red, .blue])
check(gradient.stops.count == 2, "Gradient from two colors has two stops")
check(EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4).leading == 2, "EdgeInsets")
check(Alignment.center == Alignment(horizontal: .center, vertical: .center), "Alignment")
let transaction = Transaction()
check(transaction.disablesAnimations == false, "Transaction defaults")
check(Animation.easeInOut(duration: 1) == Animation.easeInOut(duration: 1), "Animation equality")

print(failures == 0 ? "PASS: swiftui_smoke" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
