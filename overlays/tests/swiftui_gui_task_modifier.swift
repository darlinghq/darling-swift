// The task modifiers that applications built with the macOS 26.4 SDK construct for View.task(name:...) and View.task(id:name:...)
// (_TaskModifier2, _TaskValueModifier2), hosted in a window: the task starts when the view appears, is cancelled when it goes
// away, and the value modifier restarts it when the id changes. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh (CTest: openswiftui_gui). patch OpenSwiftUI/0018.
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

final class Log: @unchecked Sendable {
    private let lock = NSLock()
    private var lines: [String] = []
    func add(_ line: String) { lock.lock(); lines.append(line); lock.unlock() }
    var all: [String] { lock.lock(); defer { lock.unlock() }; return lines }
}
let log = Log()
var showTask: Binding<Bool>?
var taskId: Binding<Int>?

struct Root: View {
    @State var show = true
    @State var id = 1
    var body: some View {
        showTask = $show
        taskId = $id
        return VStack {
            if show {
                Text("plain")
                    .modifier(_TaskModifier2(name: "plain task", executorPreference: nil, priority: .userInitiated) {
                        log.add("plain start")
                        do { try await Task.sleep(nanoseconds: 120_000_000_000) } catch { log.add("plain cancelled") }
                    })
                Text("valued \(id)")
                    .modifier(_TaskValueModifier2(id: id, name: "valued task", executorPreference: nil, priority: .userInitiated) {
                        log.add("valued start")
                        do { try await Task.sleep(nanoseconds: 120_000_000_000) } catch { log.add("valued cancelled") }
                    })
            }
        }
        .frame(width: 200, height: 100)
    }
}

let app = NSApplication.shared
let hosting = NSHostingView(rootView: Root())
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 140), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.5)

func count(_ line: String) -> Int { log.all.filter { $0 == line }.count }
check(count("plain start") == 1, "the plain task starts once when the view appears (\(log.all))")
check(count("valued start") == 1, "the valued task starts once when the view appears (\(log.all))")

taskId?.wrappedValue = 2
spin(1.5)
check(count("valued cancelled") == 1 && count("valued start") == 2, "a new id cancels the valued task and starts it again (\(log.all))")
check(count("plain start") == 1 && count("plain cancelled") == 0, "the plain task is left alone (\(log.all))")

showTask?.wrappedValue = false
spin(1.5)
check(count("plain cancelled") == 1, "the plain task is cancelled when its view goes away (\(log.all))")
check(count("valued cancelled") == 2, "and so is the valued task (\(log.all))")

print(failures == 0 ? "PASS: swiftui_gui_task_modifier" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
