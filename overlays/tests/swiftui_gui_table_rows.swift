// Copyright (C) 2026 Lubos Dolezel
//
// Table rows built with a row builder (sections, disclosure rows, conditions, an optional selection), rows that cannot be
// selected and the suppression checkbox of a dialog. Section headers are rows without a selection value, and cancelling a
// dialog leaves the suppression binding as it was: both seen on macOS 26. Where a click goes is not compared with macOS.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

/// Where the views with a name are.
var probes: [String: NSView] = [:]
final class ProbeView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
struct Probe: NSViewRepresentable {
    let name: String
    func makeNSView(context: Context) -> ProbeView { ProbeView() }
    func updateNSView(_ view: ProbeView, context: Context) { probes[name] = view }
}
extension View {
    func probed(_ name: String) -> some View { background(Probe(name: name).allowsHitTesting(false)) }
}

struct Item: Identifiable {
    let id: Int
}

final class Model: ObservableObject {
    @Published var selection: Int? = nil
    @Published var listSelection: Int? = nil
    @Published var expanded = false
    @Published var order = [KeyPathComparator(\Item.id)]
    @Published var alert = false
    @Published var suppressed = false
}

struct Tables: View {
    @ObservedObject var model: Model
    var body: some View {
        Table(selection: $model.selection) {
            TableColumn("Name") { (item: Item) in Text("item \(item.id)").probed("row\(item.id)") }
        } rows: {
            first
            disclosures
            conditions
        }
        .frame(width: 300, height: 340)
    }
}

// The row builder of Darling takes at most three rows in a block.
extension Tables {
    @TableRowBuilder<Item> var first: some TableRowContent<Item> {
        TableRow(Item(id: 1))
        Section(String("title")) {
            TableRow(Item(id: 2))
            TableRow(Item(id: 3))
        }
    }
    @TableRowBuilder<Item> var disclosures: some TableRowContent<Item> {
        DisclosureTableRow(Item(id: 4), isExpanded: $model.expanded) {
            TableRow(Item(id: 5))
        }
        DisclosureTableRow(Item(id: 6)) {
            TableRow(Item(id: 7))
        }
    }
    @TableRowBuilder<Item> var conditions: some TableRowContent<Item> {
        let flag = Bool(truncating: 1)
        if !flag { TableRow(Item(id: 8)) }
        if flag { TableRow(Item(id: 9)) } else { TableRow(Item(id: 10)) }
    }
}

struct SortedTable: View {
    @ObservedObject var model: Model
    var body: some View {
        Table(selection: $model.selection, sortOrder: $model.order) {
            TableColumn("Name", value: \Item.id) { (item: Item) in Text("item \(item.id)").probed("sorted\(item.id)") }
        } rows: {
            TableRow(Item(id: 1))
            TableRow(Item(id: 2))
        }
        .frame(width: 300, height: 340)
    }
}

struct Lists: View {
    @ObservedObject var model: Model
    var body: some View {
        List(selection: $model.listSelection) {
            // A section with a title is still a view here, with Section also being table row content.
            Section("views") {
                Text("open").probed("open").tag(1)
                Text("closed").probed("closed").tag(2).selectionDisabled()
                Text("reopened").probed("reopened").tag(3).selectionDisabled(false)
            }
        }
        .frame(width: 300, height: 340)
        .foregroundStyle(.link)
    }
}

struct Dialog: View {
    @ObservedObject var model: Model
    var body: some View {
        Text("dialog").frame(width: 300, height: 340)
            .alert("question", isPresented: $model.alert) {
                Button("Proceed") {}
                Button("Cancel", role: .cancel) {}
            }
            .dialogSuppressionToggle("Do not ask again", isSuppressed: $model.suppressed)
    }
}

let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 340), styleMask: [.titled], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
let model = Model()

func pump(_ seconds: Double) {
    while let event = app.nextEvent(matchingMask: Int(bitPattern: UInt.max), until: Date(timeIntervalSinceNow: seconds), inMode: .default, dequeue: true) {
        app.sendEvent(event)
    }
    spin(0.1)
}
func show<V: View>(_ view: V) {
    probes = [:]
    window.contentView = NSHostingView(rootView: view)
    window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    pump(0.7)
}
func click(_ point: NSPoint) {
    // Longer than the double click time after the last one.
    pump(0.7)
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        app.postEvent(NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!, atStart: false)
        pump(0.15)
    }
    pump(0.3)
}
func visible(_ name: String) -> Bool { probes[name]?.window != nil }
func frame(_ name: String) -> NSRect {
    guard let view = probes[name], view.window != nil else { return .null }
    return view.convert(view.bounds, to: nil)
}
func center(_ name: String) -> NSPoint { NSPoint(x: frame(name).midX, y: frame(name).midY) }
/// The disclosure control of a row is just before the content of its first cell.
func triangle(_ name: String) -> NSPoint { NSPoint(x: frame(name).minX - 10, y: frame(name).midY) }

show(Tables(model: model))
check([1, 2, 3, 4, 6, 9].allSatisfy { visible("row\($0)") }, "the rows of the builder are shown")
check(![5, 7, 8, 10].contains { visible("row\($0)") }, "closed disclosure rows and untaken conditions have no rows")
guard failures == 0 else { print("FAILED"); exit(1) }
let step = center("row2").y - center("row3").y
check(step > 0 && center("row1").y - center("row2").y > 1.5 * step, "the section has a header row")
click(center("row2"))
check(model.selection == 2, "a click selects a row: \(model.selection.map(String.init) ?? "nil")")
click(NSPoint(x: center("row2").x, y: (center("row1").y + center("row2").y) / 2))
check(model.selection == 2, "a click on the header row selects nothing else: \(model.selection.map(String.init) ?? "nil")")
click(triangle("row4"))
check(model.expanded && visible("row5"), "the disclosure control opens a row and writes the binding")
check(model.selection == 2, "and does not select it: \(model.selection.map(String.init) ?? "nil")")
check(frame("row5").minX > frame("row4").minX + 8, "a child is indented")
click(center("row5"))
check(model.selection == 5, "a child can be selected: \(model.selection.map(String.init) ?? "nil")")
click(triangle("row4"))
check(!model.expanded && !visible("row5"), "the control closes the row")
click(triangle("row6"))
check(visible("row7"), "a disclosure row without a binding opens")
click(triangle("row6"))
check(!visible("row7"), "and closes")
model.expanded = true
pump(0.5)
check(visible("row5"), "the binding opens the row")

model.selection = nil
show(SortedTable(model: model))
click(center("sorted2"))
check(model.selection == 2, "a sortable table with an optional selection: \(model.selection.map(String.init) ?? "nil")")

show(Lists(model: model))
click(center("open"))
check(model.listSelection == 1, "a list row in a titled section is selected: \(model.listSelection.map(String.init) ?? "nil")")
click(center("closed"))
check(model.listSelection != 2, "a row with selectionDisabled() is not: \(model.listSelection.map(String.init) ?? "nil")")
click(center("reopened"))
check(model.listSelection == 3, "selectionDisabled(false): \(model.listSelection.map(String.init) ?? "nil")")

show(Dialog(model: model))
func buttons(_ view: NSView, _ into: inout [NSButton]) {
    if let button = view as? NSButton { into.append(button) }
    view.subviews.forEach { buttons($0, &into) }
}
func present(_ label: String, toggle: Bool, press: String, expected: (state: Int, after: Bool)) {
    model.alert = true
    pump(1.2)
    var all: [NSButton] = []
    if let content = window.attachedSheet?.contentView { buttons(content, &all) }
    guard let box = all.first(where: { $0.title == "Do not ask again" }), let button = all.first(where: { $0.title == press }) else {
        check(false, "\(label): the dialog has a checkbox and the button")
        return
    }
    check(box.state.rawValue == expected.state, "\(label): the checkbox starts as \(expected.state): \(box.state.rawValue)")
    if toggle { box.performClick(nil) }
    button.performClick(nil)
    pump(1.2)
    check(!model.alert && model.suppressed == expected.after, "\(label): the binding is \(expected.after): \(model.suppressed)")
}
present("checked, cancelled", toggle: true, press: "Cancel", expected: (0, false))
present("checked, proceeded", toggle: true, press: "Proceed", expected: (0, true))
present("unchecked, cancelled", toggle: true, press: "Cancel", expected: (1, true))
present("unchecked, proceeded", toggle: true, press: "Proceed", expected: (1, false))

print(failures == 0 ? "PASS: swiftui_gui_table_rows" : "FAILED")
exit(failures == 0 ? 0 : 1)
