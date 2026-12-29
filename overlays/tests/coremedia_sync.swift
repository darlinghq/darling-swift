// Copyright (C) 2026 Lubos Dolezel
//
// CMSyncProtocol over clocks and timebases, and CMTimebase.source.
import CoreMedia
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func time<T: CMSyncProtocol>(of object: T) -> CMTime { return object.time }

do {
    let clock: CMClock = CMClockGetHostTimeClock()
    let timebase = try CMTimebase(sourceClock: clock)
    check(timebase.source as AnyObject === clock, "the source is the clock")
    check(time(of: timebase).seconds == 0, "a new timebase is at time zero")
    check(time(of: clock).seconds > 0, "the host clock runs")

    let child = try CMTimebase(sourceTimebase: timebase)
    check(child.source as AnyObject === timebase, "the source is the timebase")
    child.source = clock
    check(child.source as AnyObject === clock, "the source can be changed to a clock")
    child.source = timebase
    check(child.source as AnyObject === timebase, "and back to a timebase")

    try timebase.setRate(2)
    check(timebase.rate(relativeTo: clock) == 2, "rate relative to the clock")
    let anchor = try timebase.rateAndAnchorTime(relativeTo: clock)
    check(anchor.rate == 2, "rate and anchor")
    let converted = clock.convertTime(clock.time, to: timebase)
    check(converted.isValid, "a clock time converts to the timebase")
    check(!timebase.mightDrift(relativeTo: clock), "a timebase does not drift from its source")
} catch {
    check(false, "no error expected: \(error)")
}
print("CM-SYNC-OVERLAY", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
