# libswiftXCTest overlay

Universal source-built `libswiftXCTest.dylib` for every 64-bit slice in `DARLING_ARCHS`.

Darling does not ship `XCTest.framework` (it comes with Xcode). Modeling `overlays/MLCompute/mlcompute.cmake`, the Clang module map in `shims/module.modulemap` declares minimal `weak_import` Objective-C and C interfaces with no `link framework` directive, and `xctest.cmake` links the 8 external `XCTest.framework` symbols with `-Wl,-U,<sym>` so `libswiftXCTest.dylib` loads without `XCTest.framework` and binds them when a process loads one. Defining `TARGET swiftXCTest` suppresses the x86_64-only prebuilt in `prebuilt_install.cmake`.

## Sources

- `XCTest.swift`, `XCTestAssertions.swift`, `XCTestNumericAssertions.swift`: split from `swiftlang/swift` tag `swift-5.2.2-RELEASE` (`stdlib/public/Darwin/XCTest/XCTest.swift`, Apache License v2.0 with Runtime Library Exception). Replaces `_XCTFailureFormat` with a pure-Swift `_XCTFailureDescription` using failure strings from `swiftlang/swift-corelibs-xctest` tag `swift-5.2.2-RELEASE` (`Sources/XCTest/Public/XCTAssert.swift`, Apache License v2.0 with Runtime Library Exception).
- `XCTestCaseAdditions.mm`: adapted from `swiftlang/swift` tag `swift-5.2.2-RELEASE` (`stdlib/public/Darwin/XCTest/XCTestCaseAdditions.mm`). Removes internal Swift C++ header dependencies (`isAsciiDigit` and literal `"Swift"`), guards `className` and `NSException` fields against `nil`, and detects `_XCTestCaseInterruptionException` via `objc_lookUpClass` instead of referencing `OBJC_EHTYPE_$_`.
- `shims/XCTestOverlayShims.h`: from `swiftlang/swift` tag `swift-5.2.2-RELEASE`, with external `XCTest.framework` declarations marked `weak_import` and `_XCTRunThrowableBlockBridge` kept non-weak.
- `shims/XCTestOverlay.h` and `shims/module.modulemap`: written from Apple public `XCTest` documentation. `XCUIElement.KeyModifierFlags` is an opaque bitmask with no modifier flag constants.

## Tests

- `overlays/tests/xctest_overlay.swift`: smoke tests covering passing assertions, `XCTContext.runActivity`, and controlled failure paths including `NSException` handling in `XCTAssertNoThrow`.
- `overlays/tests/xctest.exports`: demangled export list checked with `overlays/tests/exact_exports.py` (20 public Swift API symbols, `__XCTRunThrowableBlockBridge`, and `__swift_FORCE_LOAD_$_swiftXCTest`).
