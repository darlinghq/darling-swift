// Copyright (C) 2026 Lubos Dolezel
//
// TextEditor shows its binding, takes typed text and follows focused(_:); a right-to-left
// HStack and a slice of LayoutSubviews place views where documented; hosted content follows environment values that a
// representable only passes on; a model read by GeometryReader content keeps updating. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh.
import AppKit
import Observation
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
var windows: [NSWindow] = []
func host<Content: View>(_ content: Content) -> (NSWindow, NSHostingView<Content>) {
    let hosting = NSHostingView(rootView: content)
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(0.3)
    hosting.layoutSubtreeIfNeeded()
    windows.append(window)
    return (window, hosting)
}

final class ProbeView: NSView { var id = 0; var environment: EnvironmentValues? }
struct Probe: NSViewRepresentable {
    let id: Int
    func makeNSView(context: Context) -> ProbeView { ProbeView(frame: .zero) }
    func updateNSView(_ view: ProbeView, context: Context) { view.id = id; view.environment = context.environment }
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
func x(_ id: Int, in hosting: NSView) -> CGFloat {
    guard let view = probes(in: hosting)[id] else { return -1 }
    return view.convert(view.bounds, to: hosting).minX
}

// MARK: TextEditor

var editorText: (() -> String)?
var setFocus: ((Bool) -> Void)?
var readFocus: (() -> Bool)?
struct Editor: View {
    @State var text = "hello"
    @FocusState var focused: Bool
    var body: some View {
        editorText = { text }
        setFocus = { focused = $0 }
        readFocus = { focused }
        return TextEditor(text: $text).focused($focused).frame(width: 150, height: 80)
    }
}
do {
    let (window, hosting) = host(Editor())
    let textView = find(NSTextView.self, in: hosting)
    check(textView != nil, "a TextEditor has a text view")
    if let textView {
        check(textView.string == "hello", "it shows the binding's text")
        setFocus?(true)
        settle { window.firstResponder === textView }
        check(window.firstResponder === textView, "focused(_:) makes it first responder")
        textView.insertText("!")
        settle { editorText?().contains("!") == true }
        check(editorText?().contains("!") == true && editorText?() == textView.string, "typed text reaches the binding")
        setFocus?(false)
        settle { window.firstResponder !== textView }
        check(window.firstResponder !== textView, "and false takes the focus away")
        _ = window.makeFirstResponder(textView)
        settle { readFocus?() == true }
        check(readFocus?() == true, "taking the first responder sets the focus state")
    }
}

// MARK: layout

do {
    let (_, hosting) = host(HStack(spacing: 0) {
        Probe(id: 1).frame(width: 20, height: 20)
        Probe(id: 2).frame(width: 80, height: 20)
    }.environment(\.layoutDirection, .rightToLeft).frame(width: 100, height: 100))
    let first = x(1, in: hosting), second = x(2, in: hosting)
    check(first - second == 80, "right-to-left HStack puts the first view at the right (\(first), \(second))")
}
do {
    let (_, hosting) = host(HStack(spacing: 0) {
        Probe(id: 1).frame(width: 20, height: 20)
        Probe(id: 2).frame(width: 20, height: 20).offset(x: 10)
        Probe(id: 3).frame(width: 20, height: 20)
    }.environment(\.layoutDirection, .rightToLeft).frame(width: 60, height: 20))
    let xs = [1, 2, 3].map { x($0, in: hosting) }
    check(xs[0] - xs[2] == 40 && xs[1] - xs[2] == 10, "an offset in a right-to-left layout moves the view to the left (\(xs))")
}

struct SliceLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { CGSize(width: 100, height: 100) }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let tail = subviews[1..<3]
        var offset: CGFloat = 0
        for index in tail.indices {
            tail[index].place(at: CGPoint(x: bounds.minX + offset, y: bounds.minY), proposal: .unspecified)
            offset += 30
        }
        subviews[0].place(at: CGPoint(x: bounds.minX + 60, y: bounds.minY), proposal: .unspecified)
    }
}
do {
    let (_, hosting) = host(SliceLayout {
        Probe(id: 1).frame(width: 20, height: 20)
        Probe(id: 2).frame(width: 20, height: 20)
        Probe(id: 3).frame(width: 20, height: 20)
    })
    let (a, b, c) = (x(1, in: hosting), x(2, in: hosting), x(3, in: hosting))
    check(c - b == 30 && a - b == 60, "a slice of LayoutSubviews places its own subviews (\(a), \(b), \(c))")
}

// MARK: environment passed on

struct TagKey: EnvironmentKey { static let defaultValue = 0 }
extension EnvironmentValues { var tag: Int { get { self[TagKey.self] } set { self[TagKey.self] = newValue } } }
var setTag: ((Int) -> Void)?
struct Tagged: View {
    @State var tag = 1
    var body: some View {
        setTag = { tag = $0 }
        return ScrollView { Probe(id: 9).frame(width: 20, height: 20) }.environment(\.tag, tag).frame(width: 100, height: 100)
    }
}
do {
    let (_, hosting) = host(Tagged())
    settle { probes(in: hosting)[9]?.environment != nil }
    check(probes(in: hosting)[9]?.environment?.tag == 1, "scroll content gets the environment")
    setTag?(2)
    settle { probes(in: hosting)[9]?.environment?.tag == 2 }
    check(probes(in: hosting)[9]?.environment?.tag == 2, "and a change of a value nothing inside reads")
}

// MARK: observation

@Observable final class Model { var value = 1 }
let model = Model()
do {
    let (_, hosting) = host(GeometryReader { _ in Probe(id: model.value).frame(width: 20, height: 20) }.frame(width: 100, height: 100))
    for value in 2...4 {
        model.value = value
        settle { probes(in: hosting)[value] != nil }
        check(probes(in: hosting)[value] != nil, "GeometryReader content follows the model (\(value))")
    }
}

print(failures == 0 ? "PASS: swiftui_gui_fixes" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
