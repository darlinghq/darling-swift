// SwiftUI.framework built from OpenSwiftUI (DARLING_BUILD_OPENSWIFTUI): that it loads, that a View and a Gesture can be
// made and read back, and that value-type API an app binds behaves. Nothing here needs a window server: no view is
// hosted, so this does not show that anything is drawn.
//
// Run by overlays/tests/run_swiftui_smoke.sh (CTest: openswiftui_smoke), which compiles it against the module of the
// build and runs it in a Darling guest without DYLD_INSERT_LIBRARIES or DARLING_DYLD_COLLECT_MISSING.
import Foundation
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
check(String(describing: type(of: greeting.body)).contains("ModifiedContent"), "the body of a View is built, from modifiers")

// DragGesture and its configuration, as an app binds them.
let drag = DragGesture(minimumDistance: 6, coordinateSpace: .global)
check(drag.minimumDistance == 6, "DragGesture.minimumDistance")
check(drag.coordinateSpace == .global, "DragGesture.coordinateSpace")
let defaultDrag = DragGesture()
check(defaultDrag.minimumDistance == 10, "DragGesture default minimumDistance")
let changed = defaultDrag.onChanged { _ in }
let ended = changed.onEnded { _ in }
check(String(describing: type(of: changed)).contains("_ChangedGesture"), "onChanged wraps a DragGesture")
check(String(describing: type(of: ended)).contains("_EndedGesture"), "onEnded wraps it again")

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

// MutableCollection.move(fromOffsets:toOffset:): the elements at the offsets keep their order and land before the element at
// the destination offset, as List and ForEach moves need; any mutable collection, also one of a fixed size.
for (offsets, destination, expected) in [([0], 3, [2, 3, 1, 4, 5]), ([4], 0, [5, 1, 2, 3, 4]), ([1, 3], 0, [2, 4, 1, 3, 5]),
                                         ([0, 2], 5, [2, 4, 5, 1, 3]), ([0, 4], 2, [2, 1, 5, 3, 4]), ([2], 3, [1, 2, 3, 4, 5])] {
    var numbers = [1, 2, 3, 4, 5]
    numbers.move(fromOffsets: IndexSet(offsets), toOffset: destination)
    check(numbers == expected, "move(fromOffsets: \(offsets), toOffset: \(destination)) gives \(numbers)")
}
var fixed = [1, 2, 3, 4, 5, 6]
fixed.withUnsafeMutableBufferPointer { $0.move(fromOffsets: IndexSet([1, 4]), toOffset: 6) }
check(fixed == [1, 3, 4, 6, 2, 5], "move(fromOffsets:toOffset:) in a buffer of fixed size")

print(failures == 0 ? "PASS: swiftui_smoke" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
