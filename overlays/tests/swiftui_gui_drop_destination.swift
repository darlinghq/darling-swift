// Copyright (C) 2026 Lubos Dolezel
//
// Drop targets: dropDestination loads the items in order, onDrop takes type names, and both get the location. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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
func find<T>(_ type: T.Type, in view: NSView) -> T? {
    (view as? T) ?? view.subviews.lazy.compactMap { find(type, in: $0) }.first
}
/// Hosts a view in a window of the given size.
func host<Content: View>(_ content: Content, width: CGFloat = 200, height: CGFloat = 200) -> (NSWindow, NSHostingView<Content>) {
    let frame = NSRect(x: 100, y: 100, width: width, height: height)
    let hosting = NSHostingView(rootView: content)
    let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(0.3)
    hosting.layoutSubtreeIfNeeded()
    return (window, hosting)
}

/// A view that shows where SwiftUI put it and what it last gave it.
final class ProbeView: NSView { var id = 0 }
struct Probe: NSViewRepresentable {
    let id: Int
    func makeNSView(context: Context) -> ProbeView { ProbeView(frame: .zero) }
    func updateNSView(_ view: ProbeView, context: Context) { view.id = id }
}
func probes(in view: NSView) -> [Int: ProbeView] {
    var found: [Int: ProbeView] = [:]
    func visit(_ view: NSView) {
        if let probe = view as? ProbeView { found[probe.id] = probe }
        view.subviews.forEach(visit)
    }
    visit(view)
    return found
}
import CoreTransferable
import UniformTypeIdentifiers

/// A drag over a window, with its own pasteboard. Darling's NSDraggingInfo declares methods where Apple's
/// declares properties, so this program is written for Darling.
final class FakeDrag: NSObject, NSDraggingInfo {
    private let pasteboard = NSPasteboard.withUniqueName()
    private let location: NSPoint

    init(_ items: [(NSPasteboard.PasteboardType, Data)], at location: NSPoint) {
        self.location = location
        super.init()
        pasteboard.clearContents()
        pasteboard.writeObjects(items.map { type, data in
            let item = NSPasteboardItem()
            item.setData(data, forType: type)
            return item
        })
    }

    func draggingPasteboard() -> NSPasteboard? { pasteboard }
    func draggingLocation() -> NSPoint { location }
    func draggingDestinationWindow() -> NSWindow? { nil }
    func draggingSourceOperationMask() -> NSDragOperation { .copy }
    func draggedImageLocation() -> NSPoint { location }
    func draggedImage() -> NSImage? { nil }
    func draggingSource() -> Any? { nil }
    func draggingSequenceNumber() -> Int { 1 }
    var draggingFormation: NSDraggingFormation = .default
    var animatesToDestination = false
    var numberOfValidItemsForDrop = 1
    var springLoadingHighlight: NSSpringLoadingHighlight { .none }
    func slideDraggedImage(to screenPoint: NSPoint) {}
    func resetSpringLoading() {}
    func enumerateDraggingItems(options: NSDraggingItemEnumerationOptions, for view: NSView?, classes: [AnyClass]?,
        searchOptions: [AnyHashable: Any]?, using block: ((NSDraggingItem?, Int, UnsafeMutablePointer<ObjCBool>?) -> Void)?) {}
}

let text = NSPasteboard.PasteboardType(UTType.utf8PlainText.identifier)

var dropped: [([String], CGPoint)] = []
var targeted: [Bool] = []
let (first, destination) = host(Color.red.dropDestination(for: String.self) { items, location in
    dropped.append((items, location))
    return true
} isTargeted: { targeted.append($0) })
var drag = FakeDrag([(text, Data("one".utf8)), (text, Data("two".utf8))], at: NSPoint(x: 30, y: 150))
check(destination.draggingEntered(drag) == .copy, "a drag of strings is accepted")
check(destination.performDragOperation(drag), "and dropped")
check(targeted == [true, false], "isTargeted follows the drag")
settle { !dropped.isEmpty }
check(dropped.map { $0.0 } == [["one", "two"]], "the items arrive in order: \(dropped.map { $0.0 })")
check(dropped.first?.1 == CGPoint(x: 30, y: 50), "with their location")
targeted = []
drag = FakeDrag([(.png, Data([1]))], at: NSPoint(x: 30, y: 150))
check(destination.draggingEntered(drag) == [] && !destination.performDragOperation(drag) && targeted.isEmpty, "other types are refused")
first.close()

var isOver = false
var named: [(Int, CGPoint)] = []
let (second, byName) = host(Color.red.onDrop(of: ["public.utf8-plain-text"], isTargeted: Binding(get: { isOver }, set: { isOver = $0 })) { providers, location in
    named.append((providers.count, location))
    return false
})
drag = FakeDrag([(text, Data("one".utf8))], at: NSPoint(x: 10, y: 190))
check(byName.draggingEntered(drag) == .copy && isOver, "a type name works as a type")
byName.draggingExited(drag)
check(!isOver, "leaving ends the targeting")
check(byName.draggingEntered(drag) == .copy && !byName.performDragOperation(drag), "the result of the action is that of the drop")
check(named.map { $0.0 } == [1] && named.first?.1 == CGPoint(x: 10, y: 10), "it gets the providers and the location")
second.close()

let name = "org.example.openswiftui.undeclared"
let (third, undeclared) = host(Color.red.onDrop(of: [name], isTargeted: nil) { $0.count == 1 })
drag = FakeDrag([(NSPasteboard.PasteboardType(name), Data([1]))], at: NSPoint(x: 10, y: 10))
check(undeclared.draggingEntered(drag) == .copy && undeclared.performDragOperation(drag), "an undeclared type matches by its name")
third.close()

print(failures == 0 ? "PASS: swiftui_gui_drop_destination" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
