// Copyright (C) 2026 Darling contributors
//
// onScrollGeometryChange(for:of:action:) follows the first scroll view below it, and scrollPosition(_:anchor:) scrolls it.
// The expected calls of the action were read on macOS 26.7.3. Scrolling by the user is what AppKit announces with
// didLiveScrollNotification; the test sends that itself after moving the clip view, so that it needs no pointer.
// The name is what run_swiftui_gui.sh looks for (CTest: openswiftui_gui).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func scrollViews(in view: NSView) -> [NSScrollView] {
    ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrollViews)
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                      styleMask: [.titled], backing: .buffered, defer: false)
window.makeKeyAndOrderFront(nil)

func wait() { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3)) }

@discardableResult
func show<V: View>(_ view: V) -> [NSScrollView] {
    window.contentView = NSHostingView(rootView: AnyView(view.frame(width: 100, height: 100)))
    wait()
    return scrollViews(in: window.contentView!)
}

func scroll(_ view: NSScrollView, x: CGFloat = 0, y: CGFloat, byUser: Bool = false) {
    view.contentView.scroll(to: NSPoint(x: x, y: y))
    view.reflectScrolledClipView(view.contentView)
    if byUser {
        NotificationCenter.default.post(name: Notification.Name("NSScrollViewDidLiveScrollNotification"), object: view)
    }
    wait()
}

struct Geometry: Equatable {
    var offset: CGPoint, content: CGSize, container: CGSize, insets: CGFloat, visible: CGRect

    init(_ geometry: ScrollGeometry) {
        offset = geometry.contentOffset
        content = geometry.contentSize
        container = geometry.containerSize
        insets = geometry.contentInsets.top + geometry.contentInsets.leading
        visible = geometry.visibleRect
    }

    init(y: CGFloat, content: CGSize, container: CGSize) {
        self.init(ScrollGeometry(contentOffset: CGPoint(x: 0, y: y), contentSize: content,
                                 contentInsets: EdgeInsets(), containerSize: container))
    }
}

let tall = Color.red.frame(width: 80, height: 1000)
var calls: [[Geometry]] = []
func followed<V: View>(_ view: V) -> some View {
    view.onScrollGeometryChange(for: Geometry.self) { Geometry($0) } action: { calls.append([$0, $1]) }
}

// The geometry.
let size = CGSize(width: 100, height: 100), content = CGSize(width: 100, height: 1000)
var views = show(followed(ScrollView(showsIndicators: false) { tall }))
let top = Geometry(y: 0, content: content, container: size), moved = Geometry(y: 120, content: content, container: size)
check(calls == [[top, top]], "the action runs once at first, with the value as old and new: \(calls)")
scroll(views[0], y: 120)
check(calls == [[top, top], [top, moved]], "scrolling runs the action")
scroll(views[0], y: 120)
check(calls.count == 2, "the same offset does not")

calls = []
views = show(followed(ScrollView(showsIndicators: false) { tall }.contentMargins(10, for: .automatic)))
scroll(views[0], y: 120)
let inner = CGSize(width: 80, height: 80), innerContent = CGSize(width: 80, height: 1000)
check(calls.last?.last == Geometry(y: 120, content: innerContent, container: inner), "margins are not in the container: \(calls)")

calls = []
show(followed(ScrollView(showsIndicators: false) { Color.red.frame(width: 80, height: 50) }))
check(calls.last?.last?.content.height == 50, "content smaller than the scroll view: \(calls)")

calls = []
views = show(followed(ScrollView(showsIndicators: false) { ScrollView(.horizontal, showsIndicators: false) { tall } }))
scroll(views[1], y: 30)
check(calls == [[top, top]], "only the outer one of nested scroll views is followed: \(calls)")

calls = []
views = show(ScrollView(showsIndicators: false) { followed(ScrollViewReader { _ in tall }) })
scroll(views[0], y: 30)
check(calls.isEmpty, "the scroll view around the modifier is not followed: \(calls)")

final class Model: ObservableObject {
    @Published var offset = 0
    @Published var height: CGFloat = 1000
}
var log: [Int] = []
struct Changing: View {
    @ObservedObject var model: Model
    var body: some View {
        ScrollView(showsIndicators: false) { Color.red.frame(width: 80, height: model.height) }
            .onScrollGeometryChange(for: Int.self) { Int($0.contentSize.height) + model.offset } action: { log += [$0, $1] }
    }
}
let model = Model()
show(Changing(model: model))
model.offset = 5
wait()
check(log == [1000, 1000, 1000, 1005], "a new closure is asked again: \(log)")
model.height = 2000
wait()
check(log.suffix(2) == [1005, 2005], "the content changes its size: \(log)")

// The position.
var current: Binding<ScrollPosition>!
struct Positioned: View {
    @State private var value: ScrollPosition
    let margin: CGFloat
    init(_ value: ScrollPosition = ScrollPosition(idType: Int.self), margin: CGFloat = 0) {
        _value = State(wrappedValue: value)
        self.margin = margin
    }
    var body: some View {
        let _ = { current = $value }()
        ScrollView([.horizontal, .vertical], showsIndicators: false) { Color.red.frame(width: 500, height: 1000) }
            .contentMargins(margin, for: .automatic)
            .scrollPosition($value)
    }
}
func offset() -> CGPoint { views[0].contentView.bounds.origin }

views = show(Positioned())
check(offset() == .zero && current.wrappedValue == ScrollPosition(idType: Int.self), "an automatic position")
scroll(views[0], x: 50, y: 20)
current.wrappedValue.scrollTo(y: 300)
wait()
check(offset() == CGPoint(x: 0, y: 300), "scrollTo(y:): \(offset())")
let set = current.wrappedValue
scroll(views[0], y: 120)
check(current.wrappedValue == set, "scrolling by code leaves the position")
scroll(views[0], y: 120, byUser: true)
check(current.wrappedValue != set, "scrolling by the user changes the position")
current.wrappedValue.scrollTo(y: 300)
check(current.wrappedValue == set, "the same position is set again")
wait()
check(offset().y == 300, "and scrolls again: \(offset())")
for (y, expected) in [(5000, 900), (-50, 0)] as [(CGFloat, CGFloat)] {
    current.wrappedValue.scrollTo(y: y)
    wait()
    check(offset().y == expected, "scrollTo(y: \(y)) stays in the content: \(offset())")
}

views = show(Positioned(margin: 10))
current.wrappedValue.scrollTo(y: 5000)
wait()
check(offset().y == 920, "the margins can be scrolled to: \(offset())")

var initial = ScrollPosition(idType: Int.self)
initial.scrollTo(y: 400)
views = show(Positioned(initial))
check(offset().y == 400, "an offset set before the scroll view appears: \(offset())")

check(ScrollPosition(idType: Int.self) != ScrollPosition(idType: String.self), "the ID type is part of the position")

// The modifiers and a reader around them reach the same scroll view.
calls = []
views = show(ScrollViewReader { _ in followed(Positioned()) })
current.wrappedValue.scrollTo(y: 200)
wait()
check(calls.last?.last?.offset.y == 200, "scrollPosition below onScrollGeometryChange: \(calls)")

print(failures == 0 ? "PASS: swiftui_gui_scroll_position" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
