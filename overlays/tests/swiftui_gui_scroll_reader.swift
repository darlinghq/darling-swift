// Copyright (C) 2026 Lubos Dolezel
//
// ScrollViewProxy.scrollTo reaches the rows of a scroll view whose reader sits inside other views, so that the scroll
// view's content is built while the window's graph updates: from onAppear, from onChange, and after rows are removed.
// The name is what run_swiftui_gui.sh looks for (CTest: openswiftui_gui).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

final class Model: ObservableObject {
    @Published var rows = Array(0 ..< 60)
    @Published var target = -1
}

struct Root: View {
    @ObservedObject var model: Model

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(model.rows, id: \.self) { row in
                        Color.clear.frame(width: 200, height: 20)
                    }
                }
            }
            .onAppear { proxy.scrollTo(30, anchor: .top) }
            .onChange(of: model.target) { value in proxy.scrollTo(value, anchor: .top) }
        }
        .frame(width: 300, height: 300)
    }
}

func scrollView(in view: NSView) -> NSScrollView? {
    if let found = view as? NSScrollView { return found }
    return view.subviews.lazy.compactMap(scrollView).first
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let model = Model()
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 300),
                      styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Root(model: model))
window.makeKeyAndOrderFront(nil)

func offset() -> CGFloat {
    window.contentView.flatMap(scrollView)?.contentView.bounds.origin.y ?? -1
}

var steps: [(() -> Void, CGFloat, String)] = [
    ({}, 600, "scrollTo in onAppear"),
    ({ model.target = 10 }, 200, "scrollTo in onChange"),
    ({ model.rows.removeFirst(5) }, 200, "rows are removed"),
    ({ model.target = 40 }, 700, "scrollTo after rows were removed"),
]
func run(_ index: Int) {
    guard index < steps.count else {
        print(failures == 0 ? "PASS: swiftui_gui_scroll_reader" : "FAIL: \(failures) check(s)")
        exit(failures == 0 ? 0 : 1)
    }
    let (action, expected, label) = steps[index]
    action()
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
        check(offset() == expected, "\(label): offset \(offset()), expected \(expected)")
        run(index + 1)
    }
}
DispatchQueue.main.asyncAfter(deadline: .now() + 1) { run(0) }
app.run()
