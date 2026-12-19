// Subview, SubviewsCollection and Group(subviews:transform:) of SwiftUI, with the tag modifier and container values.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh. The same file compiles and passes with Apple's SwiftUI
// on a Mac (macOS 26).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

struct PriorityKey: ContainerValueKey {
    static let defaultValue = 0
}
extension View {
    func priority(_ value: Int) -> some View { containerValue(\.priorityValue, value) }
}
extension ContainerValues {
    var priorityValue: Int {
        get { self[PriorityKey.self] }
        set { self[PriorityKey.self] = newValue }
    }
}

var counts: [Int] = []
var priorities: [Int] = []
var tags: [Int?] = []
var optionalTags: [Int??] = []
var ids = Set<Subview.ID>()
var sliceCount = 0

struct Root: View {
    var body: some View {
        Group(subviews: Content()) { subviews in
            let _ = record(subviews)
            VStack {
                ForEach(subviews) { subview in
                    subview
                }
            }
        }
        .frame(width: 100)
    }
}
struct Content: View {
    var body: some View {
        Text("one").priority(5).tag(10)
        Text("two").priority(7).tag(20)
        Text("three")
    }
}
func record(_ subviews: SubviewsCollection) {
    counts.append(subviews.count)
    priorities = subviews.map { $0.containerValues.priorityValue }
    tags = subviews.map { $0.containerValues.tag(for: Int.self) }
    ids = Set(subviews.map(\.id))
    sliceCount = subviews[1 ..< 3].count
}

let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
let hosting = NSHostingView(rootView: Root())
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(counts.last == 3, "the transform sees the three subviews (\(counts))")
check(priorities == [5, 7, 0], "container values are read from each subview (\(priorities))")
check(tags == [10, 20, nil], "tags are read from the container values (\(tags))")
check(ids.count == 3, "the subviews have distinct identities")
check(sliceCount == 2, "a range of the collection is a slice with that many subviews")
check(hosting.fittingSize.height > 0, "the rearranged subviews take room (\(hosting.fittingSize))")

// The tag modifier written explicitly.
var explicitTags: [Int?] = []
var explicitOptional: [Int?] = []
struct TaggedRoot: View {
    var body: some View {
        Group(subviews: Text("a").modifier(_TagTraitWritingModifier(tag: 3, includeOptional: true))) { subviews in
            let _ = {
                explicitTags = subviews.map { $0.containerValues.tag(for: Int.self) }
                explicitOptional = subviews.map { $0.containerValues.tag(for: Int?.self) ?? nil }
            }()
            subviews
        }
    }
}
window.contentView = NSHostingView(rootView: TaggedRoot())
spin(1.0)
check(explicitTags == [3], "the modifier writes the tag of the type (\(explicitTags))")
check(explicitOptional == [3], "and, with includeOptional, the tag of its optional (\(explicitOptional))")

print(failures == 0 ? "PASS: swiftui_gui_xcode_subviews" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
