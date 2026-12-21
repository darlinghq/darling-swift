// Table with sortable columns in a hosted window: an AppKit scroll viewport holds a header and the rows, a click on a column
// header changes the caller's sort order binding (the direction flips on a second click). Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

func descendants(of view: NSView) -> [NSView] {
    var result: [NSView] = [view]
    for sub in view.subviews { result += descendants(of: sub) }
    return result
}

func host<V: View>(_ root: V, width: CGFloat = 300, height: CGFloat = 200) -> (NSWindow, NSHostingView<V>) {
    _ = NSApplication.shared
    let hosting = NSHostingView(rootView: root)
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(1.0)
    return (window, hosting)
}

// A left mouse click at a point of the window (origin at the lower left), with modifier flags.
func click(_ window: NSWindow, x: CGFloat, y: CGFloat, modifiers: NSEvent.ModifierFlags = []) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        if let event = NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: y), modifierFlags: modifiers, timestamp: 0,
                                          windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0) {
            window.sendEvent(event)
        }
    }
    spin(0.15)
}

func finish(_ name: String) -> Never {
    print(failures == 0 ? "PASS: \(name)" : "FAIL: \(failures) check(s)")
    exit(failures == 0 ? 0 : 1)
}


struct Person: Identifiable { let id: Int; let name: String; let age: Int }
let people = [Person(id: 1, name: "Cora", age: 31), Person(id: 2, name: "Abel", age: 52), Person(id: 3, name: "Bea", age: 17)]
var sortOrder = [KeyPathComparator(\Person.name)]
var sortChanges = 0

struct Root: View {
    var body: some View {
        Table(people, sortOrder: Binding(get: { sortOrder }, set: { sortOrder = $0; sortChanges += 1 })) {
            TableColumn("Name", value: \Person.name) { person in Text(person.name) }
            TableColumn("Age", value: \Person.age) { person in Text("\(person.age)") }
        }
        .frame(width: 300, height: 200)
    }
}

let (window, hosting) = host(Root(), width: 300, height: 200)
check(descendants(of: hosting).contains { $0 is NSScrollView }, "the table is an AppKit scroll viewport")
check(hosting.fittingSize.width > 0 && hosting.fittingSize.height > 0, "the table has a size (\(hosting.fittingSize))")

// The header is at the top of the viewport: click on the first column down from the top until the sort order changes.
let top = window.contentView!.bounds.height
var found = false
var offset: CGFloat = 2
while offset < 40 && !found {
    let before = sortChanges
    click(window, x: 40, y: top - offset)
    if sortChanges != before { found = true } else { offset += 3 }
}
check(found, "a click on the header changes the sort order (header found \(offset) points from the top)")
if found {
    check(sortOrder.first?.order == .reverse || sortOrder.first?.order == .forward, "the order has a direction (\(String(describing: sortOrder.first?.order)))")
    let firstOrder = sortOrder.first?.order
    click(window, x: 40, y: top - offset)
    check(sortOrder.first?.order != firstOrder, "a second click on the same header reverses the direction")
    // The second column's header: some click along the header makes its key path the first comparator.
    var ageHeaderFound = false
    var x: CGFloat = 10
    while x < 300 && !ageHeaderFound {
        click(window, x: x, y: top - offset)
        if sortOrder.first?.keyPath == \Person.age as PartialKeyPath<Person> { ageHeaderFound = true } else { x += 10 }
    }
    check(ageHeaderFound, "a click on the second column's header sorts by its key path (found at x = \(x))")
}
finish("swiftui_gui_table_sort")

