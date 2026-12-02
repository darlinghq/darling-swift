// NSMenuItem.sectionHeader(title:) from the AppKit overlay, under Darling. The members are read with key-value coding,
// which does not depend on whether the AppKit headers declare them as properties or as methods.
import AppKit

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let header = NSMenuItem.sectionHeader(title: "Recents")
check((header.value(forKey: "title") as? String) == "Recents", "title")
check((header.value(forKey: "enabled") as? Bool) == false, "a section header is not interactive")
check((NSMenuItem.sectionHeader(title: "").value(forKey: "title") as? String) == "", "an empty title")

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
