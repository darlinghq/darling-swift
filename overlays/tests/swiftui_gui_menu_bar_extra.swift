// Copyright (C) 2026 Darling contributors
//
// An app of MenuBarExtra scenes only: it opens no window, the status item is there while isInserted is true, its menu has the
// content's buttons, hiding the item clears the binding, and the label's text or image is what the item shows. Needs a window
// server (X11 or Wayland), no system tray; run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)

func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
/// Runs the run loop until the condition holds, at most three seconds.
func settle(_ condition: () -> Bool) {
    let end = Date(timeIntervalSinceNow: 3)
    repeat { spin(0.05) } while !condition() && Date() < end
}

// AppKit has no public list of the status items; this is the instance variable of Darling's NSStatusBar.
func statusItems() -> [NSStatusItem] { NSStatusBar.system().value(forKey: "_statusItems") as! [NSStatusItem] }
func statusItem(_ title: String) -> NSStatusItem? { statusItems().first { $0.button()?.title == title } }
/// The titles of the item's menu once it is about to open.
func open(_ item: NSStatusItem?) -> [String] {
    guard let menu = item?.menu else { return [] }
    menu.delegate?.menuNeedsUpdate?(menu)
    return menu.items.map { $0.isSeparatorItem ? "-" : $0.title }
}

var inserted: Binding<Bool>?
var count: Binding<Int>?
var ran = 0

func run() {
    check(NSApp.windows.filter(\.isVisible).isEmpty, "an app of menu bar extras opens no window (\(NSApp.windows.map(\.title)))")
    check(statusItems().count == 1, "one extra is inserted at launch (\(statusItems().count))")
    check(statusItems().first?.button()?.image != nil, "it shows the image of its label")
    check(statusItem("Extra") == nil, "an extra whose isInserted is false has no status item")

    inserted?.wrappedValue = true
    settle { statusItem("Extra") != nil }
    let item = statusItem("Extra")
    check(item != nil && item?.isVisible == true, "setting isInserted adds the item with its title (\(statusItems().map { $0.button()?.title ?? "" }))")
    check(open(item) == ["Run 0", "-", "Off"], "its menu has the content (\(open(item)))")
    if let menu = item?.menu, menu.numberOfItems == 3 {
        check(menu.item(at: 0)?.isEnabled == true && menu.item(at: 2)?.isEnabled == false, "a disabled button is a disabled item")
        menu.performActionForItem(at: 0)
    }
    check(ran == 1, "choosing an item runs its button (\(ran))")
    count?.wrappedValue = 5
    check(open(item).first == "Run 5", "the menu opens with the current state (\(open(item)))")
    settle { false }
    check(statusItem("Extra") === item, "a change of the content keeps the status item")

    inserted?.wrappedValue = false
    settle { statusItem("Extra") == nil }
    check(statusItem("Extra") == nil && statusItems().count == 1, "clearing isInserted removes only that item (\(statusItems().count))")

    inserted?.wrappedValue = true
    settle { statusItem("Extra") != nil }
    check(statusItem("Extra") != nil, "and it can come back")
    // What AppKit does when the user drags an item out of the menu bar.
    statusItem("Extra")?.isVisible = false
    settle { inserted?.wrappedValue == false && statusItem("Extra") == nil }
    check(inserted?.wrappedValue == false, "removing the item clears isInserted")
    check(statusItem("Extra") == nil, "and drops the item")

    print(failures == 0 ? "PASS: swiftui_gui_menu_bar_extra" : "FAIL: \(failures) check(s)")
    exit(failures == 0 ? 0 : 1)
}

struct TestApp: App {
    @State private var isInserted = false
    @State private var number = 0
    // A timer: the main queue runs nothing while one of its own blocks spins the run loop.
    init() { Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { _ in run() } }
    var body: some Scene {
        inserted = $isInserted
        count = $number
        return Group {
            MenuBarExtra("Extra", isInserted: $isInserted) {
                Button("Run \(number)") { ran += 1 }
                Divider()
                Button("Off") {}.disabled(true)
            }
            MenuBarExtra {
                Button("Other") {}
            } label: {
                Image(nsImage: NSImage(size: NSSize(width: 16, height: 16)))
            }
        }
    }
}

TestApp.main()
