// CMTimebase(sourceClock:), (sourceTimebase:) and the deprecated master spellings, through the
// _CMTimebaseInitTrampoline protocol, under Darling. A new timebase has rate zero and time zero, as documented for
// CMTimebaseCreateWithSourceClock. Marker: CM-TIMEBASE-OVERLAY.
import CoreMedia
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

do {
    let clock: CMClock = CMClockGetHostTimeClock()
    let timebase = try CMTimebase(sourceClock: clock)
    check(CMTimebaseGetRate(timebase) == 0, "sourceClock: new timebase has rate zero")
    check(CMTimebaseGetTime(timebase).seconds == 0, "sourceClock: new timebase is at time zero")
    check(CMTimebaseGetMasterClock(timebase) != nil, "sourceClock: the clock is the master")

    let child = try CMTimebase(sourceTimebase: timebase)
    check(CMTimebaseGetRate(child) == 0 && CMTimebaseGetMasterTimebase(child) != nil, "sourceTimebase: child of a timebase")

    let legacyClock = try CMTimebase(masterClock: clock)
    let legacyChild = try CMTimebase(masterTimebase: legacyClock)
    check(CMTimebaseGetRate(legacyChild) == 0, "masterClock:/masterTimebase: spellings")

    let existential: Any = timebase
    check(existential is any _CMTimebaseInitTrampoline, "CMTimebase conforms to _CMTimebaseInitTrampoline")
} catch {
    check(false, "no error expected: \(error)")
}
print("CM-TIMEBASE-OVERLAY", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
