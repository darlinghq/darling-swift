// Copyright (C) 2026 Lubos Dolezel
//
// AnyShape, a Table with several columns (TupleTableColumnContent) and View.gridColumnAlignment (_GridAlignmentModifier) are
// @frozen in SwiftUI, so a program builds their values itself, with the stored layout SwiftUI's interface gives them. This
// test builds them in the program and hosts them. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest:
// openswiftui_gui). The expected values are those of the layout rules the public documentation describes.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
func near(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= 0.6 }

let app = NSApplication.shared
func hosted<V: View>(_ view: V, width: CGFloat = 300, height: CGFloat = 200) -> (NSWindow, NSHostingView<V>) {
    let hosting = NSHostingView(rootView: view)
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(0.5)
    return (window, hosting)
}

// AnyShape: the path of the erased shape.
let rect = CGRect(x: 0, y: 0, width: 40, height: 20)
check(AnyShape(Rectangle()).path(in: rect).boundingRect == rect, "an AnyShape gives the path of its rectangle")
check(AnyShape(Circle()).path(in: rect).boundingRect == CGRect(x: 10, y: 0, width: 20, height: 20), "an AnyShape gives the path of its circle")
let shapes = [AnyShape(Rectangle()), AnyShape(Capsule())]
check(shapes.count == 2, "shapes of different types share the type AnyShape")
let (shapeWindow, shapeHost) = hosted(AnyShape(Rectangle()).fill(Color.red).frame(width: 30, height: 12))
check(shapeHost.fittingSize == CGSize(width: 30, height: 12), "a filled AnyShape lays out in its frame (\(shapeHost.fittingSize))")
shapeWindow.close()

// gridColumnAlignment: a column of a Grid takes the alignment of one of its cells.
var frames: [String: CGRect] = [:]
extension View {
    func record(_ key: String) -> some View {
        background(GeometryReader { proxy in
            Color.clear.onAppearFrame(key, proxy.frame(in: .named("grid")))
        })
    }
}
extension Color {
    func onAppearFrame(_ key: String, _ frame: CGRect) -> some View {
        frames[key] = frame
        return self
    }
}
let grid = Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
    GridRow {
        Color.red.frame(width: 60, height: 10).record("wide")
    }
    GridRow {
        Color.blue.frame(width: 20, height: 10).record("narrow").gridColumnAlignment(.trailing)
    }
}.coordinateSpace(name: "grid")
let (gridWindow, _) = hosted(grid)
check(near(frames["wide"]?.minX ?? -1, 0), "the wide cell fills its column (\(frames["wide"] ?? .null))")
check(near(frames["narrow"]?.maxX ?? -1, 60), "a column aligned to its trailing edge puts the narrow cell at the right (\(frames["narrow"] ?? .null))")
gridWindow.close()

// A Table with three columns: the columns are a TupleTableColumnContent the program builds.
struct Row: Identifiable {
    let id: Int
    let name: String
    let size: Int
}
let rows = [Row(id: 1, name: "one", size: 10), Row(id: 2, name: "two", size: 20)]
var selection = Set<Int>()
frames = [:]
let table = Table(rows, selection: Binding(get: { selection }, set: { selection = $0 })) {
    TableColumn("Name") { (row: Row) in Text(row.name).record("0-\(row.id)") }
    TableColumn("Size") { (row: Row) in Text("\(row.size)").record("1-\(row.id)") }
    TableColumn("Id") { (row: Row) in Text("\(row.id)").record("2-\(row.id)") }
}.coordinateSpace(name: "grid")
let (tableWindow, _) = hosted(table, width: 300, height: 150)
spin(0.5)
let cells = (0..<3).map { column in rows.map { frames["\(column)-\($0.id)"] } }
check(cells.allSatisfy { $0.allSatisfy { $0 != nil } }, "every column has a cell in every row (\(frames.count) cells)")
let columnX = cells.map { $0.first??.minX ?? -1 }
check(columnX[0] < columnX[1] && columnX[1] < columnX[2], "the three columns are side by side in order (\(columnX))")
let rowY = rows.indices.map { cells[0][$0]?.minY ?? -1 }
check(rowY[0] < rowY[1], "the rows are one below the other (\(rowY))")
tableWindow.close()

print(failures == 0 ? "PASS: swiftui_gui_frozen_layouts" : "FAIL: swiftui_gui_frozen_layouts")
exit(failures == 0 ? 0 : 1)
