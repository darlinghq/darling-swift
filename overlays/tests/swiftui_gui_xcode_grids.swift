// GridItem, LazyVGrid, LazyHGrid and PinnedScrollableViews of SwiftUI: the value types an app binds, and the cells a hosted
// grid lays out. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui). The same file
// compiles and passes with Apple's SwiftUI on a Mac; the expected values are what macOS answers.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
func near(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= 0.6 }

// The value types.
check(GridItem().size == .flexible(), "the default item is flexible")
check(GridItem(.fixed(20), spacing: 3, alignment: .leading).spacing == 3, "spacing is kept")
check(GridItem(.fixed(20), spacing: 3, alignment: .leading).alignment == .leading, "alignment is kept")
check(GridItem(.fixed(20)) == GridItem(.fixed(20)) && GridItem(.fixed(20)) != GridItem(.fixed(21)), "items compare by their parts")
check(GridItem.Size.adaptive(minimum: 30) == .adaptive(minimum: 30, maximum: .infinity), "an adaptive size has no maximum by default")
check(GridItem.Size.flexible() == .flexible(minimum: 10, maximum: .infinity), "a flexible size has a minimum of 10 by default")
check(PinnedScrollableViews.sectionHeaders != .sectionFooters, "pinned view kinds differ")
check(PinnedScrollableViews([.sectionHeaders, .sectionFooters]).contains(.sectionFooters), "pinned view kinds combine")
check(PinnedScrollableViews().isEmpty, "none is pinned by default")

// A hosted vertical grid.
var frames: [Int: CGRect] = [:]
// The frame is read while the geometry reader's content is evaluated: that is when the layout is known. (View.onAppear is not used
// because this SwiftUI does not call the appearance actions of views yet.)
extension View {
    func recordFrame(_ index: Int, _ proxy: GeometryProxy) -> some View {
        frames[index] = proxy.frame(in: .named("grid"))
        return self
    }
}
struct Cell: View {
    var index: Int
    var body: some View {
        Color.red.frame(height: 20)
            .background(GeometryReader { proxy in
                Color.clear.recordFrame(index, proxy)
            })
    }
}
struct VGridView: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.fixed(50), spacing: 6), GridItem(.fixed(70))], alignment: .leading, spacing: 4) {
            ForEach(0 ..< 5) { Cell(index: $0) }
        }
        .coordinateSpace(name: "grid")
    }
}
let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
let hosting = NSHostingView(rootView: VGridView())
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(frames.count == 5, "all five cells are laid out (\(frames.count))")
check(near(frames[0]?.width ?? 0, 50) && near(frames[1]?.width ?? 0, 70), "the fixed columns are 50 and 70 wide (\(frames[0]?.width ?? 0), \(frames[1]?.width ?? 0))")
check(near(frames[1]?.minX ?? 0, (frames[0]?.maxX ?? 0) + 6), "the first item's spacing separates the columns (\(frames[0]?.maxX ?? 0) -> \(frames[1]?.minX ?? 0))")
check(near(frames[2]?.minY ?? 0, (frames[0]?.maxY ?? 0) + 4), "rows are 4 apart (\(frames[0]?.maxY ?? 0) -> \(frames[2]?.minY ?? 0))")
check(near(frames[2]?.minX ?? 0, frames[0]?.minX ?? -1), "the second row starts in the first column")
check(near(frames[4]?.minY ?? 0, 2 * 24), "the third row starts 48 down (\(frames[4]?.minY ?? 0))")

// An adaptive column makes as many columns as fit.
frames = [:]
struct AdaptiveView: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 40, maximum: 40), spacing: 0)], spacing: 0) {
            ForEach(0 ..< 6) { Cell(index: $0) }
        }
        .frame(width: 130)
        .coordinateSpace(name: "grid")
    }
}
window.contentView = NSHostingView(rootView: AdaptiveView())
spin(1.0)
let columns = Set(frames.values.map { Int($0.minX.rounded()) })
check(columns.count == 3, "a 130 wide adaptive column of 40 wide items makes three columns (\(columns.sorted()))")

// A horizontal grid.
frames = [:]
struct HGridView: View {
    var body: some View {
        LazyHGrid(rows: [GridItem(.fixed(20)), GridItem(.fixed(20))], spacing: 5) {
            ForEach(0 ..< 4) { index in
                Color.blue.frame(width: 30)
                    .background(GeometryReader { proxy in
                        Color.clear.recordFrame(index, proxy)
                    })
            }
        }
        .coordinateSpace(name: "grid")
    }
}
window.contentView = NSHostingView(rootView: HGridView())
spin(1.0)
check(frames.count == 4, "all four cells of the horizontal grid are laid out (\(frames.count))")
check(near(frames[1]?.minY ?? 0, (frames[0]?.maxY ?? 0) + 8), "rows of a horizontal grid are 8 apart by default (\(frames[0]?.maxY ?? 0) -> \(frames[1]?.minY ?? 0))")
check(near(frames[2]?.minX ?? 0, (frames[0]?.maxX ?? 0) + 5), "columns are 5 apart (\(frames[0]?.maxX ?? 0) -> \(frames[2]?.minX ?? 0))")

print(failures == 0 ? "PASS: swiftui_gui_xcode_grids" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
