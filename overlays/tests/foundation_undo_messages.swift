// UndoManager's notification messages, IndexSet(integersIn: RangeSet), the road and workout usages,
// NSItemProvider loading of bridged values and LocalizationOptions._localization.
// Build against the Foundation overlay and run under Darling. Against Apple's SDK add -DAPPLE_SDK.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

@MainActor func messages() {
    let manager = UndoManager(), target = NSObject(), center = NotificationCenter.default
    manager.groupsByEvent = false
    var seen: [String] = []
    let tokens = [
        center.addObserver(of: manager, for: UndoManager.DidOpenUndoGroupMessage.self) { _ in seen.append("open") },
        center.addObserver(of: manager, for: UndoManager.WillCloseUndoGroupMessage.self) { _ in seen.append("will") },
        center.addObserver(of: manager, for: UndoManager.DidCloseUndoGroupMessage.self) { _ in seen.append("close") },
        center.addObserver(of: manager, for: UndoManager.DidUndoChangeMessage.self) { _ in seen.append("undo") },
        center.addObserver(of: manager, for: UndoManager.DidRedoChangeMessage.self) { _ in seen.append("redo") },
    ]
    manager.beginUndoGrouping()
    manager.registerUndo(withTarget: target) { target in manager.registerUndo(withTarget: target) { _ in } }
    manager.endUndoGrouping()
    check(seen == ["open", "will", "close"], "grouping messages \(seen)")
    seen = []
    manager.undo()
    check(seen.last == "undo", "undo message \(seen)")
    seen = []
    manager.redo()
    check(seen.last == "redo", "redo message \(seen)")
    for token in tokens { center.removeObserver(token) }
}
MainActor.assumeIsolated { messages() }

check(IndexSet(integersIn: RangeSet([2..<5, 8..<9])) == IndexSet([2, 3, 4, 8]), "IndexSet from a RangeSet")
check(IndexSet(integersIn: RangeSet<Int>()) == IndexSet(), "IndexSet from an empty RangeSet")
check(IndexSet(integersIn: RangeSet([-3..<2])) == nil, "negative integers give nil")

check(MeasurementFormatUnitUsage<UnitLength>.road != .general, "road is a usage of its own")
check(MeasurementFormatUnitUsage<UnitEnergy>.workout != .asProvided, "workout is a usage of its own")

let provider = NSItemProvider(object: "text" as NSString)
check(provider.canLoadObject(ofClass: String.self), "canLoadObject(ofClass: String.self)")
let done = DispatchSemaphore(value: 0)
nonisolated(unsafe) var loaded: String?
_ = provider.loadObject(ofClass: String.self) { value, _ in
    loaded = value
    done.signal()
}
check(done.wait(timeout: .now() + 10) == .success && loaded == "text", "loadObject(ofClass: String.self)")

#if !APPLE_SDK
var options = String.LocalizationOptions()
options._localization = "fr"
check(options._localization == "fr", "_localization keeps its value")
#endif

print(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")
if failures != 0 { exit(1) }
