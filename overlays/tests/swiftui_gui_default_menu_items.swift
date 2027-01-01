// Copyright (C) 2026 Darling contributors
//
// The items that the menu bar has without any commands of the app, and what they do. The groups are those of the
// documentation of CommandGroupPlacement; not compared with macOS. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)

struct Note: View {
    @State private var text = "note"
    @FocusState private var focused: Bool
    var body: some View {
        TextField("Text", text: $text).focused($focused).frame(width: 200, height: 40)
            .onAppear { focused = true }
    }
}
struct MenuApp: App {
    var body: some Scene {
        WindowGroup { Note() }
    }
}

/// The menu, after what AppKit does before it shows it.
@MainActor func menu(_ index: Int) -> NSMenu? {
    guard let bar = NSApp.mainMenu, bar.numberOfItems > index, let menu = bar.item(at: index)?.submenu else { return nil }
    menu.delegate?.menuNeedsUpdate?(menu)
    menu.update()
    return menu
}
@MainActor func titles(_ index: Int) -> [String] {
    menu(index)?.items.map { $0.isSeparatorItem ? "-" : $0.title } ?? []
}
@MainActor func isEnabled(_ index: Int, _ title: String) -> Bool? {
    menu(index)?.items.first { $0.title == title }?.isEnabled
}
@MainActor func press(_ key: String) -> Bool {
    let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0, windowNumber: 0,
                                 context: nil, characters: key, charactersIgnoringModifiers: key, isARepeat: false, keyCode: 0)!
    return NSApp.mainMenu?.performKeyEquivalent(with: event) ?? false
}
@MainActor var windows: Int { NSApp.windows.filter { $0.isVisible && $0.styleMask.contains(.titled) }.count }
func spin() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5)) }

@MainActor func run() {
    let bar = NSApp.mainMenu?.items.map { $0.submenu?.title ?? "" } ?? []
    let name = bar.first ?? ""
    check(Array(bar.dropFirst()) == ["File", "Edit", "Window", "Help"], "the menus and their order: \(bar)")
    check(titles(0) == ["About \(name)", "-", "Hide \(name)", "-", "Quit \(name)"], "the app menu")
    check(titles(1) == ["New Window", "-", "Close"], "File")
    check(titles(2) == ["Undo", "Redo", "-", "Cut", "Copy", "Paste", "Paste and Match Style", "Delete", "Select All"], "Edit")
    check(titles(3) == ["Minimize", "Zoom"], "Window")
    check(titles(4) == ["\(name) Help"], "Help")
    let board = NSPasteboard.general
    board.clearContents()
    check(isEnabled(2, "Undo") == false, "nothing to undo")
    check(press("a") && press("c") && board.string(forType: .string) == "note", "Select All and Copy in a text field")
    let text = NSApp.keyWindow?.firstResponder as? NSTextView
    check(press("x") && text?.string == "", "Cut")
    check(press("v") && press("v") && text?.string == "notenote", "Paste")
    let before = windows
    check(press("n"), "New Window")
    spin()
    check(windows == before + 1, "it opens a window: \(before) \(windows)")
    check(press("w"), "Close")
    spin()
    check(windows == before, "it closes the window: \(windows)")
    NSApp.keyWindow?.makeFirstResponder(nil)
    check(isEnabled(2, "Copy") == false && isEnabled(1, "Close") == true, "Copy needs a view that copies")
    check(press("h") && NSApp.isHidden, "Hide")
    print(failures == 0 ? "PASS: swiftui_gui_default_menu_items" : "FAILED")
    exit(failures == 0 ? 0 : 1)
}
// Not from the main queue: the test waits for work there.
Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { _ in MainActor.assumeIsolated { run() } }
MenuApp.main()
