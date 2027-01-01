// SwiftUI.framework built from OpenSwiftUI, hosted in a window: a view inside an `if` follows the State it reads, and a Toggle's
// switch writes its binding. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
//
// patches OpenAttributeGraph/0007 (a rule attribute is evaluated by its first read) and OpenSwiftUI/0015 (the switch's action).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func spin(_ seconds: Double) {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
}

func findViews(of type: NSView.Type, in view: NSView) -> [NSView] {
    var found: [NSView] = view.isKind(of: type) ? [view] : []
    for sub in view.subviews { found += findViews(of: type, in: sub) }
    return found
}

// What the views inside the `if` saw.
var probeValues: [Int] = []
var counter: Binding<Int>?
var switchState: Binding<Bool>?

struct Probe: View {
    var value: Int
    var body: some View {
        probeValues.append(value)
        return Text("value \(value)")
    }
}

struct Root: View {
    @State var count = 0
    @State var on = false
    @State var show = true
    var body: some View {
        counter = $count
        switchState = $on
        return VStack {
            if show {
                Probe(value: count)
            }
            // A toggle with no style is a checkbox on macOS
            Toggle("switch", isOn: $on).toggleStyle(.switch)
        }
        .frame(width: 200, height: 100)
    }
}

// SwiftUI asks a hosted AppKit control for its size with -[NSView measureMin:max:ideal:] (darling-cocotron #1191). A Darling
// whose AppKit does not have it yet gets a stand-in here, so that the test does not depend on that change: the control's own
// intrinsic size (38 x 22 for a switch) is its minimum, ideal and maximum.
if !NSView.instancesRespond(to: NSSelectorFromString("measureMin:max:ideal:")) {
    let block: @convention(block) (NSView, UnsafeMutablePointer<NSSize>?, UnsafeMutablePointer<NSSize>?, UnsafeMutablePointer<NSSize>?) -> Void = { view, min, max, ideal in
        var size = view.intrinsicContentSize
        if size.width < 0 || size.height < 0 { size = view is NSSwitch ? NSSize(width: 38, height: 22) : view.fittingSize }
        min?.pointee = size; max?.pointee = size; ideal?.pointee = size
    }
    class_addMethod(NSView.self, NSSelectorFromString("measureMin:max:ideal:"), imp_implementationWithBlock(block), "v@:^{CGSize=dd}^{CGSize=dd}^{CGSize=dd}")
}

let app = NSApplication.shared
let hosting = NSHostingView(rootView: Root())
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 140), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)

check(probeValues.first == 0, "the view inside the if is built with the first State value (\(probeValues))")
check(counter != nil && switchState != nil, "the State bindings were captured")

// A State change reaches the view inside the `if`.
counter?.wrappedValue = 5
spin(1.0)
check(probeValues.last == 5, "the view inside the if sees the changed State (values seen: \(probeValues))")
counter?.wrappedValue = 9
spin(1.0)
check(probeValues.last == 9, "and a second change (values seen: \(probeValues))")

// The switch of the Toggle writes its binding.
let switches = findViews(of: NSSwitch.self, in: hosting)
check(switches.count == 1, "the Toggle hosts one NSSwitch (\(switches.count))")
if let sw = switches.first as? NSSwitch {
    check(switchState?.wrappedValue == false, "the binding starts off")
    sw.state = .on
    _ = sw.sendAction(sw.action, to: sw.target)
    spin(0.5)
    check(sw.action != nil, "the switch has an action")
    check(switchState?.wrappedValue == true, "the switch's action writes the binding (\(String(describing: switchState?.wrappedValue)))")
}

print(failures == 0 ? "PASS: swiftui_gui_conditional_toggle" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
