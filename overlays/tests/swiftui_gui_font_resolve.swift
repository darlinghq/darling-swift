// Copyright (C) 2026 Darling contributors
//
// Font.resolve(in:) gives a concrete font with its point size.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
//
// The sizes are those of macOS 26.7.3 (arm64).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)

let context = EnvironmentValues().fontResolutionContext
let fonts: [(String, Font, CGFloat)] = [
    ("the system font", .system(size: 17), 17),
    ("a bold system font", .system(size: 17.5, weight: .bold), 17.5),
    ("a modified font", Font.system(size: 17).bold(), 17),
    ("the system font without a size", .system(size: 0), 12),
    ("the body style", .body, 13),
    ("the large title style", .largeTitle, 26),
    ("the caption style", .caption, 10),
    ("a custom font", .custom("Helvetica", size: 14), 14),
    ("a custom font of a fixed size", .custom("Helvetica", fixedSize: 14), 14),
    ("a font that doesn't exist", .custom("NoSuchFont", size: 14), 14),
]
for (label, font, size) in fonts {
    let resolved = font.resolve(in: context)
    check(resolved.pointSize == size, "\(label) has \(size) points (\(resolved.pointSize))")
}
check(Font.body.resolve(in: context) == Font.body.resolve(in: context), "a font resolves to equal fonts")
check(Font.body.resolve(in: context) != Font.caption.resolve(in: context), "different fonts resolve to different fonts")

print(failures == 0 ? "PASS: swiftui_gui_font_resolve" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
