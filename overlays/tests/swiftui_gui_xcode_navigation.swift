// NavigationPath, NavigationLink, navigationTitle and navigationDestination of SwiftUI. Needs a window server (X11 or Wayland);
// run by run_swiftui_gui.sh. The same file compiles and passes with Apple's SwiftUI on a Mac.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

// NavigationPath.
var path = NavigationPath()
check(path.isEmpty && path.count == 0, "a new path is empty")
check(path.codable != nil, "an empty path is serializable")
path.append(1)
path.append("two")
path.append(3.5)
check(path.count == 3 && !path.isEmpty, "append adds values (\(path.count))")
path.removeLast()
check(path.count == 2, "removeLast removes the last value")
path.removeLast(2)
check(path.isEmpty, "removeLast(k) removes k values")

struct Plain: Hashable { var value: Int }
var plain = NavigationPath([Plain(value: 1)])
check(plain.count == 1, "a path of non-Codable values")
check(plain.codable == nil, "a path with a non-Codable value is not serializable")
check(NavigationPath([1, 2]) == NavigationPath([1, 2]), "equal paths are equal")
check(NavigationPath([1, 2]) != NavigationPath([1, 3]) && NavigationPath([1]) != NavigationPath([1, 2]), "different paths differ")
check(NavigationPath([1]) != NavigationPath(["1"]), "the type of a value matters")

var coded = NavigationPath()
coded.append(7)
coded.append("seven")
if let representation = coded.codable {
    let data = try? JSONEncoder().encode(representation)
    check(data != nil, "a serializable path encodes")
    let decoded = data.flatMap { try? JSONDecoder().decode(NavigationPath.CodableRepresentation.self, from: $0) }
    check(decoded != nil, "and decodes")
    if let decoded {
        let restored = NavigationPath(decoded)
        check(restored.count == 2, "the restored path has both values (\(restored.count))")
    }
} else {
    check(false, "a path of Int and String is serializable")
}

// NavigationLink, navigationTitle and navigationDestination build inside a hosted hierarchy.
struct Detail: View { var body: some View { Text("detail") } }
struct Root: View {
    var body: some View {
        VStack {
            NavigationLink("Title", value: 1)
            NavigationLink("Plain title", destination: Detail())
            NavigationLink(value: "value") { Text("Label") }
            NavigationLink(destination: Detail()) { Image(systemName: "star") }
        }
        .navigationTitle("Navigation")
        .navigationTitle(Text("Text title"))
        .navigationDestination(for: Int.self) { Text("\($0)") }
    }
}
let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
let hosting = NSHostingView(rootView: Root())
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(hosting.fittingSize.width > 0 && hosting.fittingSize.height > 0, "a hierarchy with navigation links has a size (\(hosting.fittingSize))")

print(failures == 0 ? "PASS: swiftui_gui_xcode_navigation" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
