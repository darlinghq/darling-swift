// Copyright (C) 2026 Darling contributors
//
// Scene.defaultAppStorage(_:): @AppStorage in the views of the scene reads and writes the given defaults, follows changes made to
// them, and neither the standard defaults nor an explicit store of a property is affected. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)

let key = "sceneAppStorageValue"
let suites = ["sceneAppStorageScene", "sceneAppStorageView", "sceneAppStorageExplicit"]
func removeAll() {
    suites.forEach { UserDefaults.standard.removePersistentDomain(forName: $0) }
    UserDefaults.standard.removeObject(forKey: key)
}
removeAll()
let sceneStore = UserDefaults(suiteName: suites[0])!
let viewStore = UserDefaults(suiteName: suites[1])!
let explicitStore = UserDefaults(suiteName: suites[2])!
UserDefaults.standard.set("standard", forKey: key)
sceneStore.set("scene", forKey: key)
viewStore.set("view", forKey: key)
explicitStore.set("explicit", forKey: key)

var seen: [String: String] = [:]
var write: ((String) -> Void)?

struct Reader: View {
    let name: String
    @AppStorage(key) private var value = "unset"
    @AppStorage(key, store: explicitStore) private var explicit = "unset"
    var body: some View {
        seen[name] = value
        seen["explicit"] = explicit
        if name == "scene" { write = { value = $0 } }
        return Color.red.frame(width: 20, height: 20)
    }
}

struct TestApp: App {
    init() { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { run() } }
    var body: some Scene {
        WindowGroup {
            VStack {
                Reader(name: "scene")
                Reader(name: "view").defaultAppStorage(viewStore)
            }
        }
        .defaultAppStorage(sceneStore)
    }
}

func run() {
    check(seen["scene"] == "scene", "the store of the scene is used in its views (\(seen["scene"] ?? "nil"))")
    check(seen["view"] == "view", "the store of a view inside it wins (\(seen["view"] ?? "nil"))")
    check(seen["explicit"] == "explicit", "and so does the store of a property (\(seen["explicit"] ?? "nil"))")
    write?("written")
    check(sceneStore.string(forKey: key) == "written", "a write goes to the store of the scene (\(sceneStore.string(forKey: key) ?? "nil"))")
    check(UserDefaults.standard.string(forKey: key) == "standard", "and not to the standard one (\(UserDefaults.standard.string(forKey: key) ?? "nil"))")
    sceneStore.set("changed", forKey: key)
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
        check(seen["scene"] == "changed", "a change to the store updates the view (\(seen["scene"] ?? "nil"))")
        removeAll()
        print(failures == 0 ? "PASS: swiftui_gui_scene_app_storage" : "FAIL: \(failures) check(s)")
        exit(failures == 0 ? 0 : 1)
    }
}

TestApp.main()
