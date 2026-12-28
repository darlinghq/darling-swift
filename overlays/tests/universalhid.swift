// Copyright (C) 2026 Lubos Dolezel
//
// UniversalHID.framework: the types, protocols and filters that the CoreDevice frameworks of Xcode bind. Build it
// against the overlay module directory and link the installed UniversalHID binary like the other overlay tests; it
// prints one line per check and PASS when all hold. The module map of overlays/UniversalHID/shims has to be given to the
// compiler (-Xcc -fmodule-map-file=...), as it declares HIDEvent.
import Foundation
import os
import UniversalHID
import _UniversalHIDShims

var failures = 0
func check(_ name: String, _ ok: Bool) {
    if ok { print("ok: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

final class NoService: HIDEventServiceProtocol {
    var serviceID: UInt64 { 7 }
    var logDescription: String { "none" }
    func property(forKey key: String) -> Any? { nil }
    func setProperty(_ value: Any?, forKey key: String) -> Bool { false }
    func conforms(toUsagePage usagePage: Int, usage: Int) -> Bool { false }
    func event(matching: [AnyHashable: Any]?) -> HIDEvent? { nil }
}

check("HIDEventFlags.absolute is a flag", HIDEventFlags.absolute.rawValue != 0)
check("HIDGameControllerType.extended exists", HIDGameControllerType.extended == HIDGameControllerType.extended)

// HIDDeviceType is Codable.
let encoded = try? JSONEncoder().encode([HIDDeviceType.keyboard])
check("HIDDeviceType encodes", encoded != nil)
check("HIDDeviceType round trips", (try? JSONDecoder().decode([HIDDeviceType].self, from: encoded ?? Data())) == [.keyboard])

check("HIDReport keeps its data", HIDReport(data: Data([1, 2, 3])).data == Data([1, 2, 3]))

check("EventReportSenderID has the size of macOS", MemoryLayout<EventReportSenderID>.size == 24)
check("EventReportSenderID has metadata", String(reflecting: EventReportSenderID.self) == "UniversalHID.EventReportSenderID")

let reportIDs: [ReportID] = [.keyboard, .consumer, .appleVendorKeyboard, .appleVendorTopCase, .pointer, .scroll, .absolutePointer]
let eventTypes: [HIDEventType] = [.keyboard, .scroll, .digitizer, .pointer, .gameController]
check("HIDEventType values", eventTypes.map { unsafeBitCast($0, to: UInt32.self) } == [3, 6, 11, 17, 35])
check("each event type has its own mask bit", eventTypes.map(\.maskValue) == [0x8, 0x40, 0x800, 0x2_0000, 0x8_0000_0000])
check("ReportID values", reportIDs.map { unsafeBitCast($0, to: UInt8.self) } == [1, 2, 3, 4, 5, 7, 19])

// The filters pass an event through and ask for nothing: no device exists, so there is nothing to report.
let logger = Logger(subsystem: "universalhid-test", category: "filter")
let filters: [EventFilterProtocol] = [
    PointerFilter(logger: logger, service: NoService()),
    KeyboardFilter(logger: logger, service: NoService()),
    GameControllerFilter(service: NoService()),
]
for filter in filters {
    let reports = filter.updateCopyMask(oldValue: [], newValue: HIDEventMask(rawValue: 1))
    check("\(type(of: filter)) updateCopyMask returns no reports", reports.isEmpty)
}

// The conformances can be found through the runtime.
check("a filter is an EventFilterProtocol", (filters[0] as Any) is EventFilterProtocol)
check("NoService is a HIDEventServiceProtocol", (NoService() as Any) is HIDEventServiceProtocol)

if failures == 0 { print("PASS: UniversalHID"); exit(0) }
print("FAIL: \(failures) checks failed")
exit(1)
