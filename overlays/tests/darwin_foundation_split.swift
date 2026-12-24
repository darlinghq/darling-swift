// The split Darwin overlay libraries under Darling: POSIXErrorCode.EOPNOTSUPP is the discrete UNIX03 value 102
// (<sys/errno.h>), not ENOTSUP; each split library exports its __swift_FORCE_LOAD_$_<library> symbol; and
// libswiftsys_time re-exports libswift_DarwinFoundation2's Time symbols. Marker: SWIFTOVL-DARWINSPLIT-4b1d.
import Darwin

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

check(POSIXErrorCode.EOPNOTSUPP.rawValue == 102, "EOPNOTSUPP is 102")
check(POSIXErrorCode.EOPNOTSUPP != .ENOTSUP, "EOPNOTSUPP differs from ENOTSUP")
check(POSIXErrorCode(rawValue: 102) == .EOPNOTSUPP, "rawValue 102 is EOPNOTSUPP")
check(POSIXErrorCode.ENOTSUP.rawValue == 45 && POSIXErrorCode.ENOPOLICY.rawValue == 103, "neighbouring codes unchanged")

for lib in ["swift_DarwinFoundation1", "swift_DarwinFoundation2", "swift_DarwinFoundation3", "swiftsys_time",
            "swift_math", "swift_stdio", "swift_time", "swift_signal", "swiftunistd"] {
    let handle = dlopen("/usr/lib/swift/lib\(lib).dylib", RTLD_NOW)
    check(handle != nil, "dlopen lib\(lib)")
    check(handle.flatMap { dlsym($0, "_swift_FORCE_LOAD_$_\(lib)") } != nil, "lib\(lib) exports its force-load symbol")
}
let sysTime = dlopen("/usr/lib/swift/libswiftsys_time.dylib", RTLD_NOW)
// Duration.init(_: timespec), defined by libswift_DarwinFoundation2 and reached through libswiftsys_time.
check(sysTime.flatMap { dlsym($0, "$ss8DurationV6DarwinEyABSo8timespecVcfC") } != nil,
      "libswiftsys_time re-exports libswift_DarwinFoundation2")

print("SWIFTOVL-DARWINSPLIT-4b1d", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
