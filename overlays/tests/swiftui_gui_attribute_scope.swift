// The conversions between AttributedString and NSAttributedString that name no scope find SwiftUI's attributes when
// SwiftUI is loaded. This opens no window; the name is what run_swiftui_gui.sh looks for (CTest: openswiftui_gui).
import Foundation
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "PASS:" : "FAIL:", label)
    if !condition { failures += 1 }
}

typealias Foreground = AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute

var text = AttributedString("red")
text[Foreground.self] = Color.red
let key = NSAttributedString.Key(Foreground.name)

let converted = NSAttributedString(text)
check(converted.string == "red", "the text is converted")
check(converted.attribute(key, at: 0, effectiveRange: nil) as? Color == .red, "SwiftUI's color is kept in NSAttributedString")
check(AttributedString(converted)[Foreground.self] == .red, "SwiftUI's color comes back")

print(failures == 0 ? "PASS: swiftui_gui_attribute_scope" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
