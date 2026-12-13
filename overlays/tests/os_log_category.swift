// Regression test for OSLog.Category in the clean-room os overlay. Xcode's SourceEditor calls the type
// metadata accessor of os.OSLog.Category; libswiftos used to lack it and Darling aborted with
// "a collected missing symbol was called". Fails on a libswiftos without Category, passes with it.
import os
import Darwin

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let handle = dlopen("/usr/lib/swift/libswiftos.dylib", RTLD_NOW)
check(handle != nil, "dlopen libswiftos")
for symbol in [
    "$sSo9OS_os_logC0B0E8CategoryVMa",  // OSLog.Category type metadata accessor
    "$sSo9OS_os_logC0B0E8CategoryV16pointsOfInterestAEvgZ",
    "$sSo9OS_os_logC0B0E8CategoryV8rawValueSSvg",
    "$sSo9OS_os_logC0B0E9subsystem8categoryABSS_AbCE8CategoryVtcfC",
    "$s2os12OSSignposterV8disabledACvgZ",
] {
    check(dlsym(handle, symbol) != nil, "exports \(symbol)")
}

check(OSLog.Category.pointsOfInterest.rawValue == "PointsOfInterest", "pointsOfInterest raw value")
check(OSLog.Category.dynamicTracing.rawValue == "DynamicTracing", "dynamicTracing raw value")
check(OSLog.Category.dynamicStackTracing.rawValue == "DynamicStackTracing", "dynamicStackTracing raw value")
let log = OSLog(subsystem: "org.darlinghq.swift-overlay-test", category: .pointsOfInterest)
check(log.isEnabled(type: .default), "OSLog(subsystem:category: Category) is usable")
check(OSSignposter(subsystem: "org.darlinghq.swift-overlay-test", category: .dynamicTracing).makeSignpostID() != .invalid,
      "OSSignposter(subsystem:category: Category)")
check(!OSSignposter.disabled.isEnabled, "OSSignposter.disabled")

print(failures == 0 ? "all os Category tests passed" : "\(failures) failure(s)")
exit(failures == 0 ? 0 : 1)
