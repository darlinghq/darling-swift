// NSMenuItem.sectionHeader(title:) from the AppKit overlay. The members are read with key-value coding, which does not
// depend on whether the AppKit headers declare them as properties or as methods. The expectations hold on macOS 26.7.3
// too (the same file passes there): a section header reports itself as one, has no action and no target, and is not enabled
// once its menu has validated its items (before that, macOS reports it enabled).
import AppKit

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let header = NSMenuItem.sectionHeader(title: "Recents")
check((header.value(forKey: "title") as? String) == "Recents", "title")
check((header.value(forKey: "sectionHeader") as? Bool) == true, "a section header reports itself as one")
check(header.action == nil && header.target == nil, "a section header has no action and no target")
check((NSMenuItem.sectionHeader(title: "").value(forKey: "title") as? String) == "", "an empty title")
let plain = NSMenuItem(title: "plain", action: nil, keyEquivalent: "")
check((plain.value(forKey: "sectionHeader") as? Bool) == false, "an ordinary item is not a section header")

let menu = NSMenu(title: "menu")
menu.addItem(header)
menu.addItem(NSMenuItem(title: "item", action: #selector(NSObject.description), keyEquivalent: ""))
menu.update()
check((header.value(forKey: "enabled") as? Bool) == false, "a section header is not interactive: disabled once the menu has validated its items")

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
