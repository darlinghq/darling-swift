// Copyright (C) 2026 Darling contributors
//
// scrollIndicators(_:axes:) gives a scroll view the scrollers macOS gives it, for both settings of the scroll bars, and a
// scroll view passes the visibility on only for the axes it does not scroll. The expected values were read on macOS 26.7.3.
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
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200),
                      styleMask: [.titled], backing: .buffered, defer: false)
window.makeKeyAndOrderFront(nil)

/// Whether the horizontal and the vertical scroller of the innermost scroll view are there and visible.
func scrollers<V: View>(_ view: V) -> [Bool] {
    window.contentView = NSHostingView(rootView: AnyView(view.frame(width: 200, height: 200)))
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
    guard let scroll = window.contentView.flatMap({ scrollViews(in: $0).last }) else { return [] }
    return [scroll.hasHorizontalScroller && scroll.horizontalScroller?.isHidden == false,
            scroll.hasVerticalScroller && scroll.verticalScroller?.isHidden == false]
}

func content(_ axes: Axis.Set = [.horizontal, .vertical], shows: Bool = true) -> some View {
    ScrollView(axes, showsIndicators: shows) { Color.red.frame(width: 500, height: 500) }
}

let both = [true, true], none = [false, false]
for (setting, hidden) in [("Always", both), ("WhenScrolling", none)] {
    UserDefaults.standard.setVolatileDomain(["AppleShowScrollBars": setting], forName: "NSArgumentDomain")
    for shows in [true, false] {
        let view = content(shows: shows), label = "\(setting), showsIndicators \(shows)"
        check(scrollers(view) == [shows, shows], "\(label): no modifier")
        check(scrollers(view.scrollIndicators(.automatic)) == [shows, shows], "\(label): automatic")
        check(scrollers(view.scrollIndicators(.visible)) == both, "\(label): visible")
        check(scrollers(view.scrollIndicators(.hidden)) == hidden, "\(label): hidden")
        check(scrollers(view.scrollIndicators(.never)) == none, "\(label): never")
    }
}
UserDefaults.standard.setVolatileDomain([:], forName: "NSArgumentDomain")

check(scrollers(content().scrollIndicators(.never, axes: .vertical)) == [true, false], "only the vertical axis")
check(scrollers(content().scrollIndicators(.visible).scrollIndicators(.never)) == both, "the inner modifier wins")
check(scrollers(ScrollView(.vertical) { content().frame(width: 200, height: 200) }.scrollIndicators(.never)) == [false, true],
      "a scroll view does not pass on the axis it scrolls")

final class Model: ObservableObject { @Published var visibility = ScrollIndicatorVisibility.visible }
struct Changing: View {
    @ObservedObject var model: Model
    var body: some View { content().scrollIndicators(model.visibility) }
}
let model = Model()
check(scrollers(Changing(model: model)) == both, "before a change")
model.visibility = .never
RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
let scroll = scrollViews(in: window.contentView!)[0]
check(!scroll.hasHorizontalScroller && !scroll.hasVerticalScroller, "a change removes the scrollers")
check(scroll.contentView.frame.size == scroll.frame.size, "the content gets their space")

let editor = [ScrollIndicatorVisibility.automatic, .never].map { visibility -> Bool in
    window.contentView = NSHostingView(rootView: TextEditor(text: .constant("text")).scrollIndicators(visibility))
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
    return scrollViews(in: window.contentView!)[0].hasVerticalScroller
}
check(editor == [true, false], "TextEditor")

print(failures == 0 ? "PASS: swiftui_gui_scroll_indicators" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
