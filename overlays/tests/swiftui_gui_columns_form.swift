// Copyright (C) 2026 Darling contributors
//
// A form with the columns style puts its labels and values in two columns. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh.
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

struct Probe: NSViewRepresentable {
    let view: NSView
    func makeNSView(context: Context) -> NSView { view }
    func updateNSView(_ view: NSView, context: Context) {}
}

extension View {
    /// Puts the probe behind this view, which has no baseline of its own then.
    func probe(_ probe: Probe) -> some View { background { probe } }
}

/// Shows `content` in 300 by 200 points and returns the frames of its probes, from its top left.
func frames<Content: View>(_ count: Int, @ViewBuilder _ content: ([Probe]) -> Content) -> [CGRect] {
    let probes = (0 ..< count).map { _ in NSView() }
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let host = NSHostingView(rootView: content(probes.map(Probe.init)).frame(width: 300, height: 200, alignment: .topLeading))
    host.sizingOptions = []
    window.contentView = host
    window.makeKeyAndOrderFront(nil)
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
    host.layoutSubtreeIfNeeded()
    defer { window.close() }
    let frames = probes.map { $0.convert($0.bounds, to: host) }
    print(frames)
    return frames
}

let columns = frames(6) { probe in
    Form {
        LabeledContent { Color.clear.frame(width: 50, height: 20).probe(probe[1]) } label: { Color.clear.frame(width: 80, height: 20).probe(probe[0]) }
        LabeledContent { Color.clear.frame(height: 20).probe(probe[3]) } label: { Color.clear.frame(width: 30, height: 20).probe(probe[2]) }
        Color.clear.frame(width: 60, height: 20).probe(probe[4])
        Section { Color.clear.frame(height: 20).probe(probe[5]) }
    }
    .formStyle(.columns)
}
check(columns[0].minX == 0 && columns[0].maxX == columns[2].maxX, "the labels end together")
check(Set([1, 3, 4, 5].map { columns[$0].minX }) == [columns[1].minX] && columns[1].minX > 80, "the values start together, also without a label")
check(columns[3].maxX == 300 && columns[5].maxX == 300, "values that fill the width end at the edge")
check(columns[1].width == 50 && columns[4].width == 60, "the other values keep their width")
check(columns.map(\.minY) == [0, 0, 28, 28, 56, 84], "the rows follow each other")

let flexible = frames(3) { probe in
    Form {
        LabeledContent { Color.clear.frame(height: 20).probe(probe[0]) } label: { Color.red.frame(width: 30, height: 20) }
        LabeledContent { Color.clear.probe(probe[1]) } label: { Color.red.frame(width: 30, height: 20) }
        Color.clear.frame(height: 20).probe(probe[2])
    }
    .formStyle(.columns)
}
check(flexible[1].height == 144 && flexible[2].maxY == 200, "a flexible row takes the height that is left")

let hidden = frames(2) { probe in
    Form {
        LabeledContent { Color.clear.frame(height: 20).probe(probe[0]) } label: { Color.red.frame(width: 30, height: 20) }
        LabeledContent { Color.clear.frame(height: 20).probe(probe[1]) } label: { Color.red.frame(width: 90, height: 20) }
    }
    .formStyle(.columns)
    .labelsHidden()
}
check(hidden.allSatisfy { $0.minX == 0 && $0.width == 300 }, "hidden labels take no space")

let inset = frames(1) { probe in
    Form { Color.clear.frame(height: 20).probe(probe[0]) }.formStyle(ColumnsFormStyle()).formInsets(.leading, 12)
}
check(inset[0].minX == 12, "the insets of the form apply")

let several = frames(2) { probe in
    Form {
        LabeledContent {
            Color.clear.frame(width: 20, height: 20).probe(probe[0])
            Color.clear.frame(width: 20, height: 20).probe(probe[1])
        } label: {
            Text("Name")
            Text("Detail")
        }
    }
    .formStyle(.columns)
}
check(several[0].minX > 20 && several[1].minX > several[0].maxX && several[0].minY == several[1].minY, "several values share the row")

print(failures == 0 ? "PASS: swiftui_gui_columns_form" : "FAILED: \(failures)")
exit(failures == 0 ? 0 : 1)
