#!/usr/bin/env python3
"""Darling adaptations applied to the staged single-module SwiftUI sources (kept out of Sources/ so the fork stays rebasable).
Each edit asserts its anchor, so a drifted tree fails loudly. usage: adapt-stage.py STAGE_SOURCES_DIR"""
import sys, pathlib
root = pathlib.Path(sys.argv[1])
def edit(rel, pairs):
    p = root / rel; s = p.read_text()
    for a, b in pairs:
        assert a in s, (rel, a)
        s = s.replace(a, b)
    p.write_text(s)
edit('OpenSwiftUICore/View/Image/CGImageConversions.swift', [('            _CGBitmapContextCreate(', '            return _CGBitmapContextCreate(')])
edit('OpenSwiftUICore/View/Text/Localized/Text+Localized.swift', [
    ('attributedStringStorage.str.foundation.morphology != nil', 'attributedStringStorage.str.openSwiftUIHasMorphology'),
])
p = root / 'OpenSwiftUICore/View/Text/Localized/Text+Localized.swift'
p.write_text(p.read_text() + '''
// Darling's Foundation overlay has no morphology attribute (OPENSWIFTUI_NO_MORPHOLOGY).
extension AttributedString {
    fileprivate var openSwiftUIHasMorphology: Bool {
        #if OPENSWIFTUI_NO_MORPHOLOGY
        false
        #else
        foundation.morphology != nil
        #endif
    }
}
''')
edit('OpenSwiftUI/Test/PerformanceTest.swift', [('NSApplication.shared.failedTest(test.name, withFailure: nil)', 'NSApplication.shared.failedTest(test.name, withFailure: Optional<String>.none)')])
edit('OpenSwiftUI/View/Control/ProgressView/AppKitProgressView.swift', [('nsView.font = font.platformFont(in: context.environment)', 'nsView.font = font.platformFont(in: context.environment) as NSFont')])
edit('OpenSwiftUI/View/Toggle/SwitchToggleStyle.swift', [('nsView.font = font.platformFont(in: context.environment)', 'nsView.font = font.platformFont(in: context.environment) as NSFont')])
edit('OpenSwiftUICore/View/Image/CGImageConversions.swift', [('CGBitmapInfo.byteOrder32Little.rawValue', 'UInt32(kCGBitmapByteOrder32Little)')])
for rel in ('OpenSwiftUI/View/Control/ProgressView/AppKitProgressView.swift', 'OpenSwiftUI/View/Toggle/SwitchToggleStyle.swift'):
    edit(rel, [('nsView.font = font.platformFont(in: context.environment) as NSFont', 'nsView.font = font.platformFont(in: context.environment).openSwiftUINSFont')])
p = root / 'OpenSwiftUI/View/Control/ProgressView/AppKitProgressView.swift'
p.write_text(p.read_text() + '''
// CTFont and NSFont are not toll-free bridged in Darling's AppKit, so make the NSFont from the CTFont's name and size.
extension CTFont {
    var openSwiftUINSFont: NSFont? {
        NSFont(name: CTFontCopyPostScriptName(self) as String, size: CTFontGetSize(self))
    }
}
''')

# Apps bind Log.runtimeIssues as an OSLog getter. OPENSWIFTUI_SWIFT_LOG types it as a swift-log Logger, whose getter has a
# different mangled name, so export the OSLog one under the exact name.
(root / 'OpenSwiftUICore/Log/DarlingRuntimeIssuesABI.swift').write_text('''package import os

@_silgen_name("$s7SwiftUI3LogO013runtimeIssuesC0So9OS_os_logCvgZ")
package func _darlingLogRuntimeIssuesOSLog() -> OSLog {
    OSLog(subsystem: "com.apple.SwiftUI", category: "Runtime Issues")
}
''')
# An @_alwaysEmitIntoClient opaque-result function leaves its descriptor undefined in a merged module that also references it
# from other files ("illegal text reloc" at link), so emit it normally.
edit('OpenSwiftUICore/Animation/Transition/TransitionTraitKey.swift', [('    @available(OpenSwiftUI_v5_0, *)\n    @_alwaysEmitIntoClient\n    nonisolated public func transition<T>', '    @available(OpenSwiftUI_v5_0, *)\n    nonisolated public func transition<T>')])
# The AppKit TextField was written for an SDK that imported NSTextField.stringValue as a method pair; Darling's AppKit has the property.
edit('OpenSwiftUI/View/Control/TextField/TextField.swift', [
    ('if view.stringValue() != text {\n            view.setStringValue(text)\n        }', 'if view.stringValue != text {\n            view.stringValue = text\n        }'),
    ('text.wrappedValue = field.stringValue() ?? ""', 'text.wrappedValue = field.stringValue'),
])
# NSView.layer is nonnull in Darling's AppKit (CALayer? on macOS).
edit('OpenSwiftUI/Render/DisplayList/DisplayListViewDrawing.swift', [('        layer?.setNeedsDisplay()\n        needsDisplay = true', '        layer.setNeedsDisplay()\n        needsDisplay = true')])
