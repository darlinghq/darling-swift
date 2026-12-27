// Copyright (C) 2026 Darling contributors
//
// Where the menu bar has the groups of the app's commands: at the end or the beginning of a standard group or instead of
// it, with the CommandMenus between the View and the Window menu. Not compared with macOS. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
var fired: [String] = []
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)

struct Count: View {
    @State private var count = 0
    var body: some View { Button("Count \(count)") { count += 1 } }
}
var showsNew: Binding<Bool>?
struct MenuApp: App {
    @State private var newTool = false

    var body: some Scene {
        showsNew = $newTool
        return WindowGroup { Color.red.frame(width: 100, height: 100) }
            .commands {
                CommandGroup(replacing: .appInfo) { Button("Custom About") { fired.append("about") } }
                CommandGroup(after: .appInfo) { Count() }
                CommandGroup(before: .appTermination) { Button("Lock") { fired.append("lock") }.keyboardShortcut("l") }
                CommandGroup(after: .saveItem) { Button("Export") {}.disabled(true) }
                CommandGroup(replacing: .help) { Button("Guide") { fired.append("guide") } }
                CommandMenu("Tools") { Button("Tool") {} }
                CommandGroup(after: .newItem) { if newTool { Button("New Tool") {} } }
            }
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
@MainActor func perform(_ index: Int, _ title: String) {
    guard let menu = menu(index) else { return }
    let item = menu.indexOfItem(withTitle: title)
    if item >= 0 { menu.performActionForItem(at: item) }
}
@MainActor func run() {
    let bar = NSApp.mainMenu?.items.map { $0.submenu?.title ?? "" } ?? []
    let name = bar.first ?? ""
    check(Array(bar.dropFirst()) == ["File", "Edit", "Tools", "Window", "Help"], "the menus and their order")
    check(titles(0) == ["Custom About", "Count 0", "-", "Hide \(name)", "-", "Lock", "Quit \(name)"], "the app menu")
    check(titles(1) == ["New Window", "-", "Close", "Export"] && menu(1)?.item(withTitle: "Export")?.isEnabled == false, "a disabled button in File")
    check(titles(5) == ["Guide"], "the Help menu")
    perform(0, "Custom About")
    perform(5, "Guide")
    perform(0, "Count 0")
    check(fired == ["about", "guide"], "the actions of the buttons")
    check(titles(0).contains("Count 1"), "a view in a group keeps its state")
    let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0, windowNumber: 0,
                                 context: nil, characters: "l", charactersIgnoringModifiers: "l", isARepeat: false, keyCode: 0)!
    check(NSApp.mainMenu!.performKeyEquivalent(with: event) && fired.last == "lock", "the shortcut of a button")
    showsNew?.wrappedValue = true
    check(titles(1) == ["New Window", "New Tool", "-", "Close", "Export"], "a change of the app's state")
    print(failures == 0 ? "PASS: swiftui_gui_command_groups" : "FAILED")
    exit(failures == 0 ? 0 : 1)
}
DispatchQueue.main.asyncAfter(deadline: .now() + 2) { MainActor.assumeIsolated { run() } }
MenuApp.main()
