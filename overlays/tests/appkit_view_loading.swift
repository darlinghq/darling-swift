// Copyright (C) 2026 Lubos Dolezel
//
// NSViewController.ViewLoading from the AppKit overlay, under Darling.
import AppKit

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

final class Controller: NSViewController {
    var loads = 0
    @ViewLoading var field: NSTextField
    @ViewLoading var count: Int = 7

    override func loadView() {
        loads += 1
        view = NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        field = NSTextField(frame: .zero)
    }
}

let reader = Controller()
check(!reader.isViewLoaded && reader.loads == 0, "nothing loads before an access")
_ = reader.field
check(reader.isViewLoaded && reader.loads == 1, "reading a property loads the view once")

let writer = Controller()
writer.count = 3
check(writer.isViewLoaded && writer.loads == 1, "writing a property loads the view once")
check(writer.count == 3, "the written value is kept")

check(Controller().count == 7, "the initial value is returned")

if failures != 0 { exit(1) }
