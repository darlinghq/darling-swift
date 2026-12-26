// Copyright (C) 2026 Lubos Dolezel
//
// An app with scenes and commands: window titles and sizes, openWindow for a Window scene, the main menu built from
// CommandMenu and SidebarCommands, a Settings menu item, SceneStorage and a TabView. Needs a window server
// (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)

var openOther: (() -> Void)?
var ran = 0

struct Main: View {
    @Environment(\.openWindow) private var openWindow
    @SceneStorage("count") private var count = 3
    var body: some View {
        openOther = { openWindow(id: "other") }
        return TabView {
            Text("first \(count)").tabItem { Text("One") }
            Text("second").tabItem { Text("Two") }
        }
        .navigationTitle("Main title")
    }
}

func find<T>(_ type: T.Type, in view: NSView) -> T? {
    (view as? T) ?? view.subviews.lazy.compactMap { find(type, in: $0) }.first
}
func window(_ title: String) -> NSWindow? { NSApp.windows.first { $0.title == title && $0.isVisible } }
func menu(_ title: String) -> NSMenu? { NSApp.mainMenu?.items.first { $0.title == title }?.submenu }

func run() {
    check(window("Main title") != nil, "the window has the navigation title (\(NSApp.windows.map(\.title)))")
    if let main = window("Main title") {
        // A tiling Wayland compositor chooses the size itself.
        if ProcessInfo.processInfo.environment["WAYLAND_DISPLAY"] == nil {
            check(abs(main.contentView!.frame.width - 420) < 1, "defaultSize sets the width (\(main.contentView!.frame.size))")
        }
        check(find(NSTabView.self, in: main.contentView!)?.tabViewItems().count == 2
              || find(NSSegmentedControl.self, in: main.contentView!)?.segmentCount == 2, "a TabView has two tabs")
    }
    let titles = NSApp.mainMenu?.items.map(\.title) ?? []
    check(menu("Tools") != nil, "CommandMenu adds a menu (\(titles))")
    if let tools = menu("Tools") {
        tools.delegate?.menuNeedsUpdate?(tools)
        check(tools.items.map(\.title) == ["Run"], "with its button (\(tools.items.map(\.title)))")
        if tools.numberOfItems > 0 { tools.performActionForItem(at: 0) }
        check(ran == 1, "which runs the action (\(ran))")
    }
    let view = menu("View")
    view.map { $0.delegate?.menuNeedsUpdate?($0) }
    check(view?.items.contains { $0.title.hasSuffix("Sidebar") } == true, "SidebarCommands adds Toggle Sidebar (\(view?.items.map(\.title) ?? []))")
    let appTitles = NSApp.mainMenu?.items.first?.submenu?.items.map(\.title) ?? []
    check(appTitles.contains { $0.hasPrefix("Settings") || $0.hasPrefix("Preferences") }, "Settings adds an app menu item (\(appTitles))")
    check(window("Other") == nil, "a Window scene that is not the first stays closed")
    openOther?()
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
        check(window("Other") != nil, "openWindow opens it (\(NSApp.windows.filter(\.isVisible).map(\.title)))")
        print(failures == 0 ? "PASS: swiftui_gui_scenes" : "FAIL: \(failures) check(s)")
        exit(failures == 0 ? 0 : 1)
    }
}

struct TestApp: App {
    init() { DispatchQueue.main.asyncAfter(deadline: .now() + 4) { run() } }
    var body: some Scene {
        WindowGroup { Main() }
            .defaultSize(width: 420, height: 300)
            .commands {
                CommandMenu("Tools") { Button("Run") { ran += 1 } }
                SidebarCommands()
            }
        Window("Other", id: "other") { Text("other") }
        Settings { Text("settings") }
    }
}

TestApp.main()
