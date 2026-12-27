// Copyright (C) 2026 Lubos Dolezel
//
// UniversalHID.framework: the HID event types that the CoreDevice frameworks of Xcode import. No HID device is ever
// attached to Darling's CoreDevice, so nothing here produces events: the filters pass an event through unchanged,
// the event types carry no data, and the HID event service protocol has no conformer in this framework.
//
// ReportID's one-byte frozen layout and values are those macOS's getters return (x86_64 measured, arm64 inferred from the
// type declaration).
//
// Stub: the public shape (the types, protocols and members) follows the names that the importing frameworks bind.
// Their meaning and the cases of the enums are not established; the values below are placeholders.

import Foundation
import os
import _UniversalHIDShims

public struct HIDEventMask: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
}

public struct HIDEventType: Hashable, Sendable {
    public let maskValue: UInt
    public init(maskValue: UInt) { self.maskValue = maskValue }
    public static let keyboard = HIDEventType(maskValue: 1 << 0)
    public static let pointer = HIDEventType(maskValue: 1 << 1)
    public static let gameController = HIDEventType(maskValue: 1 << 2)
}

public struct HIDEventFlags: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let absolute = HIDEventFlags(rawValue: 1 << 0)
}

public struct HIDGameControllerType: Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let extended = HIDGameControllerType(rawValue: 1)
}

public enum HIDDeviceType: Int, Codable, Sendable {
    case keyboard
    case pointer
    case gameController
}

@frozen public struct ReportID {
    let rawValue: UInt8
    public static var keyboard: ReportID { ReportID(rawValue: 1) }
    public static var consumer: ReportID { ReportID(rawValue: 2) }
    public static var appleVendorKeyboard: ReportID { ReportID(rawValue: 3) }
    public static var appleVendorTopCase: ReportID { ReportID(rawValue: 4) }
    public static var pointer: ReportID { ReportID(rawValue: 5) }
    public static var scroll: ReportID { ReportID(rawValue: 7) }
    public static var absolutePointer: ReportID { ReportID(rawValue: 19) }
}

// Its values are not established: Darling has no sender to name.
public struct EventReportSenderID {}

public struct HIDReport: Sendable {
    public let data: Data
    public init(data: Data) { self.data = data }
}

public protocol _HIDEventImpl {
    var _event: HIDEvent { get }
}

public protocol HIDEventProtocol {
}

extension HIDEventProtocol {
    public var __bridgedValue: IOHIDEvent {
        fatalError("UniversalHID: an event of this framework carries no IOHIDEvent")
    }
}

extension IOHIDEvent {
    public var __bridgedValue: HIDEvent {
        return unsafeBitCast(self, to: HIDEvent.self)
    }
}

public struct KeyboardEvent: _HIDEventImpl, HIDEventProtocol {
    public let _event: HIDEvent
    public init(_event: HIDEvent) { self._event = _event }
}

public struct PointerEvent: _HIDEventImpl, HIDEventProtocol {
    public let _event: HIDEvent
    public init(_event: HIDEvent) { self._event = _event }
}

public struct GameControllerEvent: _HIDEventImpl, HIDEventProtocol {
    public let _event: HIDEvent
    public init(_event: HIDEvent) { self._event = _event }
}

public protocol HIDEventServiceProtocol {
    var serviceID: UInt64 { get }
    var logDescription: String { get }
    func property(forKey key: String) -> Any?
    func setProperty(_ value: Any?, forKey key: String) -> Bool
    func conforms(toUsagePage usagePage: Int, usage: Int) -> Bool
    func event(matching: [AnyHashable: Any]?) -> HIDEvent?
}

public protocol EventFilterProtocol: AnyObject {
    func filterEvent(_ event: HIDEventProtocol) -> (event: HIDEventProtocol?, notify: Bool, reports: [HIDReport])
    func updateCopyMask(oldValue: HIDEventMask, newValue: HIDEventMask) -> [HIDReport]
}

open class PointerFilter: EventFilterProtocol {
    public init(logger: Logger, service: HIDEventServiceProtocol) {}

    open func filterEvent(_ event: HIDEventProtocol) -> (event: HIDEventProtocol?, notify: Bool, reports: [HIDReport]) {
        return (event, false, [])
    }

    open func updateCopyMask(oldValue: HIDEventMask, newValue: HIDEventMask) -> [HIDReport] {
        return []
    }
}

open class KeyboardFilter: EventFilterProtocol {
    public init(logger: Logger, service: HIDEventServiceProtocol) {}

    open func filterEvent(_ event: HIDEventProtocol) -> (event: HIDEventProtocol?, notify: Bool, reports: [HIDReport]) {
        return (event, false, [])
    }

    open func updateCopyMask(oldValue: HIDEventMask, newValue: HIDEventMask) -> [HIDReport] {
        return []
    }
}

public class GameControllerFilter: EventFilterProtocol {
    public init(service: HIDEventServiceProtocol) {}

    public func filterEvent(_ event: HIDEventProtocol) -> (event: HIDEventProtocol?, notify: Bool, reports: [HIDReport]) {
        return (event, false, [])
    }

    public func updateCopyMask(oldValue: HIDEventMask, newValue: HIDEventMask) -> [HIDReport] {
        return []
    }
}
